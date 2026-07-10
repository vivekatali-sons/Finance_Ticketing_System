# Finance.GraphPoller

A standalone .NET 10 Windows Service that connects the Finance Ticketing System to email via **Microsoft Graph** (app-only / client-credentials). It replaces SMTP. Two decoupled paths, plus a small ops API:

- **Inbound (thread-only):** every `Poller.IntervalSeconds` it delta-queries the finance mailbox inbox, and threads each reply onto its existing ticket's **Conversations** (`WO_Conversation`). Correlation: the `[FIN-{ticketId}]` subject token first, then the Graph `conversationId`. It **never creates a ticket** — unmatched mail is logged and dropped. Marks ingested messages read.
- **Outbound:** drains `Finance_EmailOutbox` (filled by the backend's `EmailService`) and sends via Graph `sendMail` with `In-Reply-To`/`References` threading headers.
- **Reconcile:** a daily all-folders safety-net sweep that recovers any replies missed by the live inbox poll (idempotent — deduped on Graph `messageId`).
- **Ops API** (Kestrel): `/api/v2/health`, `/api/v2/poller/status`, `/api/v2/diagnostics`, and admin-only `POST /api/v2/poller/run` + `POST /api/v2/poller/reconcile`.

All DB access is via stored procedures (`sp_financepoller.sql`, auto-installed at boot).

## Folder layout
```
Finance.GraphPoller/
├── Program.cs                  # DI wiring, options, boot checks, run modes
├── appsettings.json            # Committed config (NO secrets)
├── appsettings.Development.json# LOCAL secrets — gitignored
├── Configuration/              # GraphOptions, PollerOptions, OutboxOptions, ReconcileOptions
├── Graph/GraphClientFactory.cs # ClientSecretCredential -> GraphServiceClient
├── Infrastructure/             # SqlConnectionFactory
├── Persistence/                # Dapper + SP repositories (state, outbox, ingest, audit)
├── Workers/                    # GraphPollerWorker, OutboxWorker, ScheduledReconcileWorker
├── Controllers/                # Health, Poller, Diagnostics
├── Models/                     # EmailPayload, OutboxRow, IngestOutcome
├── deploy/install-service.ps1  # Windows Service install + recovery
└── database/sp_financepoller.sql  # tables + SPs (idempotent; auto-installed at boot)
```

## Prerequisites (one-time, Azure + Exchange)

Azure AD app registration **`db405f41-eb01-4080-8d74-4f5e4fa4298f`** (tenant `bb3bcb8b-6acb-4a83-bfb6-d484f67ba0b2`) needs these **Application** permissions, **admin-consented** (green in Entra → API permissions):

| Permission | Used for | Status (2026-06-11) |
|---|---|---|
| `Mail.Send` | outbound sendMail | ✅ consented (verified) |
| `Mail.Read` | poll the inbox | ❌ **NOT consented — inbound blocked until granted** |
| `Mail.ReadWrite` | mark messages read after ingest | ❌ not consented |

The mailbox `Finance.test@ali-sons.com` must be an **Exchange Online (M365)** mailbox. If the tenant uses an Exchange **ApplicationAccessPolicy** to scope the app, that mailbox must be in the allowed group.

> Until `Mail.Read` is granted, `GET /users/{mailbox}/messages` returns `403 ErrorAccessDenied` and inbound capture cannot run. Outbound is unaffected.

## Config

Everything is in `appsettings.json`; any value can be overridden by an env var using the dotted path with `__`. **Keep the secret out of committed files** — supply it via env var on the server:

```
Graph__ClientSecret      = <the app-reg client secret>
ConnectionStrings__FinanceDb = <if it differs from appsettings.json>
```

`Graph:Mailbox` (`Finance.test@ali-sons.com`), `TenantId`, `ClientId`, the DB connection string, and the Kestrel port (`5005`) are already in `appsettings.json`. For local dev, `appsettings.Development.json` (gitignored) holds the secret + mailbox.

> Align `Api:JwtSecret` with the Finance backend's JWT secret so admin tokens issued by the backend authorize `/poller/run` and `/poller/reconcile`.

## Build & publish
```bash
dotnet publish Finance.GraphPoller.csproj -c Release -o ./publish
# or use deploy/publish.sh
```
`database/sp_financepoller.sql` is copied into the publish folder and auto-installs at boot.

## Run modes
```
Finance.GraphPoller.exe                 # normal: web host + workers
Finance.GraphPoller.exe --delta-test 24 # READ-ONLY Graph delta smoke test (last 24h)
Finance.GraphPoller.exe --reconcile 2   # one-shot all-folders backfill of missed replies (last 2 days)
Finance.GraphPoller.exe --reconcile-test# print schedule + run one isolated sweep
```

## Install as a Windows Service (UAT)
```powershell
# From an elevated PowerShell, set the secret for the service account, then:
setx Graph__ClientSecret "<client-secret>" /M
./deploy/install-service.ps1 -BinPath "E:\Services\FinanceGraphPoller\Finance.GraphPoller.exe"
```
See `deploy/install-service.ps1` for the `sc create` + Recovery (auto-restart) commands.

## Verify
```
GET http://localhost:5005/api/v2/health        -> {"status":"ok","db":"connected"}
GET http://localhost:5005/api/v2/diagnostics   -> poll-loop liveness + outbox/ingestion counts
```
Send a test: enqueue happens automatically whenever the backend emails a requester (status change, conversation reply). Reply to a `[FIN-{id}]`-tagged email and confirm it appears in the ticket's conversation as an incoming message.

## Notes
- Inbound is **thread-only** by design — Finance tickets need a Section/taxonomy an email can't supply, so unmatched mail is dropped (logged as `skipped_no_match`), never turned into a ticket.
- Outbound **attachments** are not yet forwarded via Graph (body only) — follow-up.
- The pinned `Microsoft.Graph 5.72.0` carries a transitive `Microsoft.Kiota.Abstractions` advisory (build warning) — matches the proven ServiceDesk poller; bump only after testing delta stability.
