# Finance Ticketing System

Forked from `c:/AliandSons/TicketingSystem` to give the Finance team their own codebase to evolve independently from HR.

Today this is a byte-for-byte copy of the parent. Diverge from here as Finance-specific requirements come in.

## Ports

| Layer    | Port | URL |
|----------|------|-----|
| Frontend | 4005 | http://localhost:4005 |
| Backend  | 5004 | http://localhost:5004 |

Runs side-by-side with HR (:4004 / :5003) and the legacy unified app (:4003 / :5002).

## Run locally

```bash
# Backend
cd c:/AliandSons/FinanceTicketingSystem/backend
ASPNETCORE_ENVIRONMENT=Development ASPNETCORE_URLS=http://localhost:5004 dotnet run --no-launch-profile

# Frontend
cd c:/AliandSons/FinanceTicketingSystem/frontend
npm install
npm run dev
```

`node_modules`, `bin/`, `obj/` were not copied from the parent. They regenerate on first install/build.

## Database

Shares the parent's database (`ASETIDEV02 / TicketingSystem`) for now. When Finance splits to its own DB, change `Database` in `backend/appsettings.Development.json`.

## ChatHub embed

`frontend/index.html` already has:
```html
<script src="http://localhost:5005/embed.js" data-tenant="finance-ticketing"></script>
```
ChatHub's `finance-ticketing` tenant config (`c:/AliandSons/ChatHub/backend/config.py`) points its `frontend_origin` at `:4005` and uses the live DB adapter.

## What to change next

- Brand the UI (logos / colour / "Finance Ticketing" everywhere it still says "Ticketing System")
- Strip categories down to Finance-relevant ones in the DB seed
- Finance-specific KB cards in the ChatHub console under the `finance-ticketing` tenant
