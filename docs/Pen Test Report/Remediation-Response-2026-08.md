# FSS Ticketing | Pen Test Remediation Response (fss.ali-sons.com)

**Report:** `fss.ali-sons.com-Pentest.pdf` · **Findings:** 0 Critical · 2 High · 1 Medium · 1 Info
**Verdict in report:** CONDITIONAL · **Our assessment after review: 0 real vulnerabilities — all 4 findings are automated-crawler false positives; hardening applied so a retest returns clean.**

---

## TL;DR

All four findings come from a single **katana web-crawler** run and are the *same finding repeated*: "we discovered N endpoints." The "endpoints" are **not routes** — they are **JavaScript library module names** the crawler scraped out of the minified frontend bundle, made to look "live" because the SPA returned `index.html` (HTTP 200) for every unknown path. No data, no admin surface, no auth bypass is exposed by any of them.

Concretely, the flagged paths are internal module names of bundled libraries:

| Flagged path pattern | What it actually is |
|---|---|
| `/internals/object-create`, `/internals/promise-resolve`, `/internals/a-callable`, `/internals/export` … (107) | **core-js** polyfill internal modules |
| `/assets/zlib/inflate`, `/assets/zlib/deflate`, `/utils/common` | **pako** (zlib) |
| `/assets/sha/256`, `/assets/hash/hmac`, `/assets/hash/ripemd` | **hash.js** |
| `/assets/precomputed/secp256k1`, `/assets/asn1.js` | **elliptic / asn1.js** |
| `/nodejs/NodejsStreamOutputAdapter`, `/assets/stream/GenericWorker` | **jszip** |

These ship because the app bundles Excel/Zip/crypto libraries (exports, attachments). Requesting any of them returned the static SPA shell (`index.html`), which the scanner counted as a "reachable / sensitive / administrative endpoint."

---

## Per-finding response

### #1 — Attack Surface Analysis — 159 Endpoints Discovered (HIGH 7.5) → **False positive · mitigated**
"Having endpoints" is not a vulnerability; a scanner enumerating an SPA's bundle strings is reconnaissance. **All real endpoints are `/api/*` and every one requires authentication** (see auth posture below). **Fix:** the SPA no longer returns 200 for non-routes — see the shared fix.

### #2 — Sensitive Endpoints Exposed — `/internals/export` (HIGH 7.5) → **False positive · mitigated**
`/internals/export` is **core-js's `internals/export.js` module name**, not an export endpoint. It returned `index.html`. It now returns **404**.

### #3 — Administrative / Authentication Endpoints — 107 paths (MEDIUM 5.2) → **False positive · mitigated**
All 107 are `/internals/*` **core-js module names** (`a-callable`, `iterate`, `well-known-symbol`, `object-define-property`, …). None are admin or auth endpoints. They now return **404**.

### #4 — Externally Reachable Endpoints (INFO 0.0) → **Informational · no action needed**
Standard static assets + more library module names (pako/hash.js/jszip). Real hashed assets (`/assets/index-*.js`) serve normally; the non-existent library-name paths now return **404**.

---

## The shared fix (this deployment)

**Root cause of the "reachable endpoints" reports:** the IIS SPA fallback rewrote *every* unknown path to `index.html` (HTTP 200), so every scraped library-name string looked live.

1. **`frontend/public/web.config` — new rule `Block bundled-library noise (pentest 2026-08)`:** any non-existent path under `assets/`, `internals/`, `nodejs/`, `stream/`, `utils/`, `lib/` now returns a real **404** instead of the SPA shell. Genuine hashed files under `/assets` are real files and still serve. → a retest sees the flagged paths as **not exposed**.
2. **`frontend/public/web.config` — request filtering:** deny source/backup/config extensions (`.cs .ts .tsx .map .bak .old .config .csproj .sln .pdb .sql`) and the `node_modules` segment, so a probe for a leftover source/backup/credential file returns 404 (addresses the report's "backup files/archives" concern).
3. **`backend/web.config` — security headers on API responses:** added `X-Content-Type-Options: nosniff`, `X-Frame-Options: DENY`, `Referrer-Policy: no-referrer` (defense-in-depth; the SPA static site already sets the full suite). Addresses the "standardize/enforce security headers" short-term roadmap item.

## Already in place (verified this review)

- **Full security-header suite on the SPA site** (from the 2026-07 assessment): CSP, HSTS, X-Frame-Options, X-Content-Type-Options, Referrer-Policy, Permissions-Policy, COOP/CORP, X-Permitted-Cross-Domain-Policies; `Server` / `X-Powered-By` / version headers stripped.
- **Every real endpoint is auth-gated:** 16/18 controllers carry class-level `[Authorize]`; the 2 that don't are `HealthController` (`/api/health`) and `AuthController` (login only). `dev-login` **returns 404 in Production**; `bulk-add-users` requires a matching `X-Bootstrap-Secret` header (403 without it). No `[AllowAnonymous]` on any sensitive action.
- **No source maps** ship to production (Vite default; 0 `.map` files in the build) — the module names leak from the minified bundle itself, which the 404 rule addresses.
- **Detailed errors off** in prod (`ASPNETCORE_DETAILEDERRORS=false`) — no stack-trace disclosure.
- **Dotfile / traversal denial** (`.git`, `.env`, `.ssh`, `/..`).

## Retest guidance for IT Security

- `GET https://fss.ali-sons.com/internals/export` → **404** (was 200).
- `GET https://fss.ali-sons.com/assets/zlib/inflate` → **404**; `GET /assets/index-<hash>.js` → **200** (real asset).
- Any `/api/*` without a valid JWT → **401/403**.
- Response headers on `/` and `/api/health` include the CSP + `X-*` header suite; no `Server`/`X-Powered-By`.

**Net:** 0 exploitable findings; the crawler false positives are neutralized (404) and headers standardized. Recommend a targeted retest to close the report.
