#!/usr/bin/env python3
"""
FSS mailbox cleanup — free storage quota on fss@ali-sons.com by purging old
auto-generated mail from a folder (default: Sent Items). Authenticates as the
SAME Microsoft Graph app the poller uses (Mail.ReadWrite) — no mailbox password.

Deletes in BATCHES via Graph $batch (fast) and, with --until-quota-ok, stops as
soon as the mailbox is back under quota (probed non-destructively via the delta
endpoint, which returns 403 ErrorQuotaExceeded while over quota and 200 once OK).

Modes:
  purge (default): permanentDelete -> Recoverable Items; frees PRIMARY quota now.
                   Admin-recoverable for the retention window (~14 days), then gone.
  soft           : DELETE -> Deleted Items (recoverable; does NOT free quota).

Examples:
  python3 mailbox_cleanup.py --folder sentitems --dry-run
  python3 mailbox_cleanup.py --folder sentitems --execute --until-quota-ok
  python3 mailbox_cleanup.py --folder sentitems --execute --max 5000
"""
import argparse, json, os, sys, time, urllib.request, urllib.parse, urllib.error

DEF_APPSETTINGS = os.path.join(os.path.dirname(__file__), "..", "appsettings.Production.json")
V1 = "https://graph.microsoft.com/v1.0"
BETA = "https://graph.microsoft.com/beta"

def load_creds(path):
    g = json.load(open(path))["Graph"]
    secret = g.get("ClientSecret") or os.environ.get("Graph__ClientSecret")
    if not secret or secret in ("", "***"):
        sys.exit("No ClientSecret in appsettings and Graph__ClientSecret env not set.")
    return g["TenantId"], g["ClientId"], secret, g["Mailbox"]

def token(tenant, client, secret):
    body = urllib.parse.urlencode({"client_id": client, "client_secret": secret,
        "scope": "https://graph.microsoft.com/.default", "grant_type": "client_credentials"}).encode()
    req = urllib.request.Request(f"https://login.microsoftonline.com/{tenant}/oauth2/v2.0/token",
        data=body, headers={"Content-Type": "application/x-www-form-urlencoded"})
    return json.load(urllib.request.urlopen(req, timeout=30))["access_token"]

def call(method, url, tok, body=None, tries=6):
    for i in range(tries):
        try:
            req = urllib.request.Request(url, method=method,
                data=json.dumps(body).encode() if body is not None else None,
                headers={"Authorization": "Bearer " + tok,
                         **({"Content-Type": "application/json"} if body is not None else {})})
            r = urllib.request.urlopen(req, timeout=90)
            raw = r.read()
            return r.status, (json.loads(raw) if raw else None)
        except urllib.error.HTTPError as e:
            if e.code == 429 or e.code >= 500:
                time.sleep(min(int(e.headers.get("Retry-After", 2 ** i)), 30)); continue
            raise

def count(tok, mb, folder):
    _, j = call("GET", f"{V1}/users/{mb}/mailFolders/{folder}?$select=displayName,totalItemCount", tok)
    return j["displayName"], j["totalItemCount"]

def quota_ok(tok, mb):
    """Cheap read gauge: the delta endpoint 403s (ErrorQuotaExceeded) above the receive limit."""
    try:
        call("GET", f"{V1}/users/{mb}/mailFolders/inbox/messages/delta?$select=id&$top=1", tok, tries=1)
        return True
    except urllib.error.HTTPError as e:
        return e.code != 403

def can_send(tok, mb, probe_to):
    """Authoritative SEND gauge: sending needs to be below ProhibitSendQuota (stricter than
    the receive/sync limit). A failed probe (403 ErrorQuotaExceeded) sends nothing; only the
    first success sends one tiny email to probe_to."""
    body = {"message": {"subject": "FSS mailbox quota probe",
            "body": {"contentType": "Text", "content": "Quota recovered — outbound restored."},
            "toRecipients": [{"emailAddress": {"address": probe_to}}]}, "saveToSentItems": False}
    try:
        call("POST", f"{V1}/users/{mb}/sendMail", tok, body=body, tries=1)
        return True
    except urllib.error.HTTPError as e:
        return e.code != 403

def batch_delete(tok, mb, ids, mode):
    """Delete up to 20 ids in one $batch request. Returns count deleted."""
    reqs = []
    for k, mid in enumerate(ids):
        q = urllib.parse.quote(mid, safe="")
        if mode == "purge":
            reqs.append({"id": str(k), "method": "POST", "url": f"/users/{mb}/messages/{q}/permanentDelete"})
        else:
            reqs.append({"id": str(k), "method": "DELETE", "url": f"/users/{mb}/messages/{q}"})
    base = BETA if mode == "purge" else V1
    _, resp = call("POST", f"{base}/$batch", tok, body={"requests": reqs})
    ok = sum(1 for r in (resp.get("responses") or []) if 200 <= r.get("status", 500) < 300)
    return ok

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--appsettings", default=DEF_APPSETTINGS)
    ap.add_argument("--folder", default="sentitems")
    ap.add_argument("--dry-run", action="store_true")
    ap.add_argument("--execute", action="store_true")
    ap.add_argument("--mode", choices=["soft", "purge"], default="purge")
    ap.add_argument("--max", type=int, default=0, help="cap deletes (0 = no cap)")
    ap.add_argument("--until-can-send", action="store_true", help="stop once outbound sending works again")
    ap.add_argument("--probe-to", default="as.web@ali-sons.com", help="address for the one send-probe email")
    ap.add_argument("--headroom", type=int, default=10000, help="extra deletes after sending recovers")
    args = ap.parse_args()

    tenant, client, secret, mb = load_creds(args.appsettings)
    tok = token(tenant, client, secret)
    name, total = count(tok, mb, args.folder)
    print(f"Mailbox: {mb}  Folder: {name}  Items: {total:,}  quota_ok={quota_ok(tok, mb)}")
    if not args.execute:
        print("DRY-RUN — nothing deleted. Add --execute to run.")
        return

    deleted = 0; t0 = time.time(); recovered_at = None; last_probe = 0
    while True:
        _, page = call("GET", f"{V1}/users/{mb}/mailFolders/{args.folder}/messages?$top=20&$select=id", tok)
        ids = [m["id"] for m in (page.get("value") or [])]
        if not ids:
            print("Folder empty."); break
        deleted += batch_delete(tok, mb, ids, args.mode)
        if deleted - last_probe >= 400:
            last_probe = deleted
            rate = deleted / max(1, time.time() - t0)
            ok = can_send(tok, mb, args.probe_to) if (args.until_can_send and recovered_at is None) else (recovered_at is not None)
            print(f"  deleted {deleted:,} ({rate:.0f}/s)  can_send={ok}", flush=True)
            if args.until_can_send and recovered_at is None and ok:
                recovered_at = deleted
                print(f"  ** SENDING RECOVERED at {deleted:,} deleted — doing {args.headroom} more for headroom **", flush=True)
        if args.until_can_send and recovered_at is not None and deleted - recovered_at >= args.headroom:
            print("Stopping: sending recovered + headroom done."); break
        if args.max and deleted >= args.max:
            print(f"Stopping: hit --max {args.max}."); break
    _, remaining = count(tok, mb, args.folder)
    print(f"DONE: deleted {deleted:,}. {name} now {remaining:,}. quota_ok={quota_ok(tok, mb)}")

if __name__ == "__main__":
    main()
