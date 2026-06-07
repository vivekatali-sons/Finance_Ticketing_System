# Ticketing System v2 — Walkthrough

Quick reference for the 2:00 PM demo. Frontend on http://localhost:4003, backend on http://localhost:5002.

---

## 1. What this app is

A full-stack work-order / contract-request system for Ali & Sons Legal. Replaces (and is a v2 of) LegalDesk. Built with ASP.NET Core 10 + Dapper on the backend and React 19 + Vite + Tailwind v4 on the frontend.

The single biggest behaviour change vs LegalDesk: **new tickets are NOT auto-assigned**. Every ticket lands in an **Unassigned** queue and an Admin/Manager assigns a consultant manually.

---

## 2. Database connection (what we're hitting right now)

Localhost dev is wired straight to the **production database**.

| Item | Value |
|------|-------|
| Server | `ASETIDEV02` |
| Database | `TicketingSystem` |
| User | `tk_user` |
| Connection used by | Localhost dev (`appsettings.Development.json`) **and** the deployed app (`deployment/backend/appsettings.json`) |
| Secondary DB | `ASETIDEV02/Intranet_live` via `EDPConnection` — used by `sp_token_redirect` for EDP SSO |

There is **no separate local SQL Server**. Any ticket created on localhost is a real prod ticket.

The deployed frontend lives at `https://ticketing-test.ali-sons.com`.

On startup the backend logs confirm the connection and run a health check:
- `Database connection successful: ASETIDEV02/TicketingSystem`
- `All 19 critical tables verified.`
- `All 30 critical stored procedures verified.`

---

## 3. Logging in

- Frontend: http://localhost:4003
- Auth is EDP SSO (JWT, 8-hour token).
- Pre-created admin accounts: `vivek.k@ali-sons.com`, `sohail.iqbal@ali-sons.com` (the backend auto-creates these on startup if missing).
- Role determines what you see:
  - **Admin / Manager** — every ticket, every action
  - **Consultant** — only tickets assigned to them
  - **User** — only tickets they raised

---

## 4. How to create a ticket (demo path)

1. Click **New Ticket** in the sidebar → `/tickets/new`.
2. Fill the form (only the fields marked **required** must be filled):
   - **Title** *(required)* — short contract description
   - **Description** — long form
   - **Category** *(required)* — picking a category triggers an SLA lookup (`GET /api/sla/category/{id}`) and shows the resolution target inline (e.g. "SLA: Standard — 3d 0h")
   - **Entity** — office/site
   - **Signatory Email (Counter Party)** *(required)* — must be a valid email
   - **Commercial Summary** *(required)*
   - **Attachments** — optional, 25 MB max each, common doc/image/archive types only
3. Submit. Frontend calls `POST /api/workorders`, which:
   - Resolves the requester ID from the logged-in user's email
   - Calls SP `usp_WorkOrder_Create`, which inserts the row, calculates the due date from `SLADefinition` + `WorkingHours` + `Holidays`, and **does not** set a technician
   - Returns the new work-order ID; UI redirects to `/tickets/{id}`
4. If files were attached, a follow-up `POST /api/workorders/{id}/attachments` uploads them.

Permission gate: the endpoint is decorated with `[RequirePermission("tickets.create")]`. Users without that permission see "You don't have access to create tickets" on the create page.

---

## 5. Ticket lifecycle

```
                +----------+
       +------->| On Hold  |<---- Clock STOPS (reason required)
       |        | (ID: 2)  |
       |        +----+-----+
       |             | Resume
       |             v
+-----------+   +-----------+   +-----------+
| Unassigned|-->| In        |-->| Resolved  |---- Clock STOPS
| (ID: 301) |   | Progress  |   | (ID: 4)   |    (resolution required)
+-----+-----+   | (ID: 1)   |   +-----+-----+
      |         +-----+-----+         |
      |               |               v
      |               |         +-----------+
      |               +-------->| Completed |
      |                         | (ID: 3)   |
      |                         +-----------+
      |
      |         +-----------+
      +-------->| Cancelled |---- (reason required)
                | (ID: 602) |
                +-----------+
```

### Stage-by-stage

| Stage | Status ID | What triggers it | Who does it | Notes |
|-------|-----------|------------------|-------------|-------|
| **Unassigned** | 301 | `POST /api/workorders` (Create) | Requester | `TechnicianId = NULL`. Appears on the Unassigned queue and dashboard KPI. |
| **In Progress** | 1 | `POST /api/workorders/{id}/assign` → `usp_WorkOrder_AssignConsultant` | Admin / Manager | Assigning a consultant moves it from Unassigned → In Progress. |
| **On Hold** | 2 | `POST /api/workorders/{id}/status` with `OnHoldReason` | Consultant | SLA clock pauses; reason is mandatory and logged in `WO_onhold_history`. |
| **Resolved** | 4 | Status change with `Resolution` text | Consultant | SLA clock stops. Requester can reopen → reopen is tracked in `Wo_reopen_history`. |
| **Completed** | 3 | Status change | Consultant / Manager | Terminal state. |
| **Cancelled** | 602 | Status change with reason | Admin / Manager | Terminal state; reason required. |

Every status change runs through SP `usp_WorkOrder_UpdateStatus`, which writes the field-level diff into `WorkOrder_UpdateHistory` and any on-hold span into `WorkOrder_OnHoldHistory`.

---

## 6. Where things live

| What | Where |
|------|-------|
| Create-ticket UI | `frontend/src/pages/TicketCreatePage.tsx` |
| Ticket list / Unassigned view | `frontend/src/pages/TicketListPage.tsx` |
| Ticket detail (assign, status change, conversation) | `frontend/src/pages/TicketDetailPage.tsx` |
| Dashboard KPIs + charts | `frontend/src/pages/DashboardPage.tsx` |
| Create endpoint | `backend/Controllers/WorkOrderController.cs` `Create` (line 71) |
| Create service logic | `backend/Services/WorkOrderService.cs` `CreateAsync` (line 164) |
| Create SP call | `backend/Repositories/WorkOrderRepository.cs` `CreateAsync` (line 62) → `usp_WorkOrder_Create` |
| Assign endpoint | `WorkOrderController.cs` `AssignConsultant` (line 95) → `usp_WorkOrder_AssignConsultant` |
| Status endpoint | `WorkOrderController.cs` `UpdateStatus` (line 105) → `usp_WorkOrder_UpdateStatus` |
| SLA lookup by category | `GET /api/sla/category/{id}` → `usp_SLA_GetByCategory` |

---

## 7. Roles & permissions cheat-sheet

| Role | Scope | Typical actions |
|------|-------|-----------------|
| Admin (1) | all | Everything — create, assign, status, manage users/SLA |
| Manager (3) | all | Triage Unassigned queue, assign, status |
| Consultant (4) | assigned | Work on assigned tickets, On Hold / Resolve / Complete |
| User (2) | own | Create tickets, view their own |
| BPO (5) | — | Business stakeholder view |

Permission gates are enforced server-side via the `[RequirePermission("…")]` attribute on each controller action. The 14 permissions live in the `Permission` table and are mapped via `RolePermission`.

---

## 8. Demo script (5-minute version)

1. **Show login** at http://localhost:4003 — log in as Admin (vivek.k or sohail.iqbal).
2. **Dashboard** — point out the Unassigned KPI and SLA compliance chart.
3. **Create a ticket** — pick a category, watch the SLA hint appear, submit, land on the detail page.
4. **Show Unassigned queue** — the new ticket sits there with no consultant.
5. **Assign a consultant** — ticket flips to In Progress.
6. **Change status to On Hold** — pick a reason; show the SLA clock pause.
7. **Resume → Resolved** — enter resolution text; show the audit trail in the history tab.
8. **Optional: show DB** — open `WorkOrder` in `ASETIDEV02/TicketingSystem` to prove it landed in the real prod table.
