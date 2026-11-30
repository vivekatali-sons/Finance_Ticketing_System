# Ali & Sons - Ticketing System v2

A full-stack enterprise ticketing and service desk platform for **Ali & Sons** Legal Department. Manages work orders, SLA tracking, multi-level approvals, change requests, email integration, and role-based access control.

> **Key difference from LegalDesk**: In this system, tickets start in an **Unassigned** state on creation. Consultants are assigned manually by admins/managers, not auto-assigned via round-robin.

---

## Tech Stack

| Layer | Technology | Version |
|-------|-----------|---------|
| **Backend** | ASP.NET Core Web API | .NET 10 |
| **ORM** | Dapper (micro-ORM) | 2.1.72 |
| **Database** | Microsoft SQL Server | 2022 |
| **Auth** | JWT Bearer (HS256) | - |
| **Password Hashing** | BCrypt.Net-Next | 4.1.0 |
| **Email** | MailKit (SMTP) | 4.15.1 |
| **API Docs** | Swashbuckle (Swagger) | 10.1.5 |
| **Frontend** | React + TypeScript + Tailwind CSS v4 | React 19, Vite 8 |
| **UI** | Custom components (shadcn-style) | - |
| **Routing** | React Router | 7.x |

---

## Project Structure

```
TicketingSystem/
├── backend/                        # ASP.NET Core Web API
│   ├── Controllers/                # API endpoints (9 controllers)
│   ├── Services/                   # Business logic layer
│   │   └── Interfaces/             # Service contracts
│   ├── Repositories/               # Data access layer (Dapper + SPs)
│   │   └── Interfaces/
│   ├── Models/
│   │   ├── Entities/               # Database-mapped objects
│   │   └── DTOs/                   # API request/response contracts
│   ├── Middleware/                  # Exception handling, permissions
│   ├── Configuration/              # Settings classes (JWT, DB, SMTP)
│   ├── Program.cs                  # App entry point & DI setup
│   └── appsettings.*.json          # Environment configs
├── frontend/                       # React SPA (v2 - Tailwind + shadcn)
│   ├── src/
│   │   ├── pages/                  # Page components (9 pages)
│   │   ├── components/             # UI components + layout
│   │   ├── services/               # API client layer
│   │   ├── context/                # AuthContext
│   │   ├── hooks/                  # useDarkMode, etc.
│   │   ├── lib/                    # Utilities
│   │   └── types/                  # TypeScript interfaces
│   └── vite.config.ts
├── database/
│   ├── schema.sql                  # Full DB schema (tables, SPs, views, functions)
│   ├── seed.sql                    # Reference data + dummy tickets
│   ├── schema_and_seed.sql         # Combined (legacy, kept for reference)
│   └── migrations/                 # Incremental migration scripts
├── start.sh                        # One-click startup script
└── LegalDesk Ticketing System.sln
```

---

## Database Objects Summary

| Type | Count | Details |
|------|-------|---------|
| **Tables** | 117 | Core + lookup + legacy + backup tables |
| **Views** | 3 | Requester, V_EMPLOYEE_list, v_Qlk_WorkOrderDetail |
| **Stored Procedures** | 134 | 73 used by v2 backend + legacy SPs |
| **Functions** | 12 | Date calculation, HTML stripping, etc. |

---

## Database Schema

### SQL Files

| File | Purpose | When to use |
|------|---------|-------------|
| `schema.sql` | All CREATE TABLE, CREATE PROCEDURE, CREATE VIEW, CREATE FUNCTION statements | Fresh DB setup (run first) |
| `seed.sql` | INSERT statements for reference data, test users, technicians, dummy tickets | Run after schema.sql |
| `migrations/*.sql` | Incremental changes for existing databases | Apply in order on existing DB |

### Core Tables

#### Work Order Domain
| Table | Description |
|-------|------------|
| `WorkOrder` | Primary ticket table (~60 columns) |
| `WO_Conversation` | Email thread entries |
| `WO_Conversation_Attachment` | Conversation file attachments |
| `WO_Attachments` / `SDeskAttachment` | Ticket file attachments |
| `WO_update_history` / `WorkOrder_UpdateHistory` | Field-level change audit trail |
| `WO_onhold_history` / `WorkOrder_OnHoldHistory` | On-hold periods with reasons |
| `Wo_reopen_history` / `WorkOrder_ReopenHistory` | Reopen tracking |
| `WO_approvals` | Multi-stage approval records |
| `TaskDetails` | Sub-tasks for a work order |

#### Classification / Lookup
| Table | Description |
|-------|------------|
| `StatusDefinition` | Statuses: In Progress (1), Onhold (2), Completed (3), Resolved (4), Assigned (301), Cancelled (602) |
| `StatusReasonDefinition` | Reasons per status (On Hold reasons, Cancel reasons) |
| `PriorityDefinition` | 1. High, 2. Medium, 3. Normal, 4. Low |
| `CategoryDefinition` | 38 legal contract categories |
| `SubCategoryDefinition` | Subcategories under categories |
| `Issue_category` | Issue types: New Contract, Contract Review, Document Review |
| `RequestTypeDefinition` | Request types |
| `ModeDefinition` | Communication modes |
| `SiteDefinition` | Office locations |

#### SLA & Scheduling
| Table | Description |
|-------|------------|
| `SLADefinition` | SLA rules (days + hours by category) |
| `SLA_EscalationMatrix` | Escalation chain |
| `SLA_EscalationLevels` | Escalation timing |
| `Holidays` | Holiday calendar |
| `WorkingHours` | Business hours + working days config |

#### People & Access
| Table | Description |
|-------|------------|
| `Users` | System users with credentials (BCrypt hashed passwords) |
| `RoleDefinition` | Roles: Admin, User, Manager, Consultant, BPO |
| `Permission` | 14 permission definitions |
| `RolePermission` | Role-to-permission mapping + ticket scope |
| `Technicians` | Support team / consultants (separate from Users for legacy compatibility) |
| `TechnicianGroupDefinition` | Support groups |
| `CategoryConsultantMapping` | Consultants assigned to categories |
| `CategoryAssignmentTracker` | Round-robin assignment state |
| `EMPLOYEE_LIST` | Local employee data (replaces Intranet cross-DB reference) |
| `Ext_Requester` | External requesters |

#### Communication
| Table | Description |
|-------|------------|
| `Email_formats` | Email templates with placeholders |
| `SD_email_message` | Outgoing email queue + audit |
| `SD_controlfile` | System config (SMTP, OAuth, URLs) |

### Views

| View | Description |
|------|------------|
| `Requester` | Maps `Users` table to RequesterId/Full_Name/Email_Address interface expected by SPs |
| `V_EMPLOYEE_list` | Alias view over `EMPLOYEE_LIST` table (replaces Intranet_live cross-DB ref) |
| `v_Qlk_WorkOrderDetail` | Quick lookup view for work order details |

### Stored Procedures (73 used by v2 backend)

#### Work Order Operations
| Procedure | Description |
|-----------|------------|
| `usp_WorkOrder_List` | Paginated ticket list with filtering (status, priority, category, technician, dates, search, SLA breached, overdue, unassigned, pending) |
| `usp_WorkOrder_GetById` | Full ticket detail with all joined dimensions |
| `usp_WorkOrder_Create` | Creates ticket. Does NOT auto-assign (tickets start unassigned). Calculates SLA due date. |
| `usp_WorkOrder_Update` | Updates ticket fields |
| `usp_WorkOrder_UpdateStatus` | Changes status with resolution/reason. Records history. |
| `usp_WorkOrder_AssignConsultant` | Manually assigns a technician to a ticket |
| `usp_WorkOrder_GetNextConsultantByCategory` | Round-robin lookup (available but not used on creation) |
| `usp_WorkOrder_GetRequesterEmail` | Gets requester email for notifications |
| `usp_WorkOrder_GetUpdateHistory` | Field-level change history |
| `usp_WorkOrder_GetOnHoldHistory` | On-hold period history |
| `usp_ContractTracking_List` | Contract tracking report |

#### Dashboard
| Procedure | Description |
|-----------|------------|
| `usp_Dashboard_Summary` | Returns 6 result sets: Summary counts, Priority breakdown, Category breakdown, Technician workload, Monthly trend, SLA compliance by category |

#### Lookup / Reference Data
| Procedure | Description |
|-----------|------------|
| `usp_Status_List` | All statuses (with optional active filter) |
| `usp_StatusReason_ListByStatus` | Reasons for a given status |
| `usp_Priority_List` | All priorities |
| `usp_Category_List` | All categories |
| `usp_SubCategory_ListByCategory` | Subcategories for a category |
| `usp_Technician_List` | All technicians |
| `usp_Technician_ListByCategory` | Technicians mapped to a category |
| `usp_TechnicianGroup_List` | All technician groups |
| `usp_Requester_Search` | Search requesters by term |
| `usp_Requester_List` | All requesters |
| `usp_Requester_GetById` | Requester by ID |
| `usp_Requester_GetByEmail` | Requester by email |
| `usp_Site_List` | All sites |
| `usp_RequestType_List` | All request types |
| `usp_Mode_List` | All communication modes |

#### SLA Management
| Procedure | Description |
|-----------|------------|
| `usp_SLA_List` | All SLA rules |
| `usp_SLA_GetById` | SLA by ID |
| `usp_SLA_GetByCategory` | SLA by category + optional subcategory |
| `usp_SLA_Create` | Create SLA rule |
| `usp_SLA_Update` | Update SLA rule |
| `usp_SLA_Delete` | Soft-delete SLA |

#### User Management
| Procedure | Description |
|-----------|------------|
| `usp_User_GetByUsername` | User lookup by username |
| `usp_User_GetById` | User by ID |
| `usp_User_ValidateLogin` | Validate login credentials |
| `usp_User_List` | Paginated user list |
| `usp_User_Create` | Create user |
| `usp_User_Update` | Update user |
| `usp_User_ResetPassword` | Reset password |
| `usp_User_ToggleActive` | Enable/disable user |
| `usp_User_GetPermissions` | Get user permissions + ticket scope (2 result sets) |

#### Role & Permission Management
| Procedure | Description |
|-----------|------------|
| `usp_Role_List` | All roles |
| `usp_Role_GetActiveList` | Active roles (for dropdowns) |
| `usp_Role_GetById` | Role by ID |
| `usp_Role_Create` | Create role |
| `usp_Role_Update` | Update role |
| `usp_Role_Delete` | Delete role |
| `usp_Permission_GetAll` | All permissions |
| `usp_RolePermission_GetByRoleId` | Permissions for a role |
| `usp_RolePermission_Save` | Save role permissions |

#### Approval Workflow
| Procedure | Description |
|-----------|------------|
| `usp_Approval_Create` | Create approval record |
| `usp_Approval_GetByWorkOrderId` | Get approvals for a ticket |
| `usp_Approval_UpdateStatus` | Approve/reject |
| `usp_EmailFormat_GetByType` | Email template by type |
| `usp_EmailFormat_GetAll` | All email templates |

#### Conversation / Attachments
| Procedure | Description |
|-----------|------------|
| `usp_Conversation_ListByWorkOrderId` | Conversations for a ticket |
| `usp_Conversation_GetById` | Conversation detail |
| `usp_Conversation_Create` | Create conversation/reply |
| `Sp_get_attchment_list` | List attachments (legacy naming) |
| `usp_Attachment_Insert` | Insert attachment record |
| `usp_ConversationAttachment_Insert` | Insert conversation attachment |

#### Email Queue
| Procedure | Description |
|-----------|------------|
| `usp_EmailConfig_Get` | Get email config |
| `usp_EmailMessage_Insert` | Queue email |
| `usp_EmailMessage_UpdateStatus` | Update email send status |
| `usp_EmailMessage_GetPending` | Get pending emails |

#### Holiday & Working Hours
| Procedure | Description |
|-----------|------------|
| `usp_Holiday_List` | All holidays |
| `usp_Holiday_GetByDateRange` | Holidays in date range |
| `usp_Holiday_Create` | Add holiday |
| `usp_Holiday_Delete` | Remove holiday |
| `usp_WorkingHours_Get` | Get working hours config |
| `usp_WorkingHours_Update` | Update working hours |

#### Auth
| Procedure | Description |
|-----------|------------|
| `sp_token_redirect` | Token validation (stub for standalone; in prod reads from Intranet) |

### Functions (12)

| Function | Description |
|----------|------------|
| `fn_IsWorkingDay` | Checks if a date is a working day |
| `FunCalculateDueDate` | Calculates due date excluding non-working hours and holidays |
| `Fun_CalcDueDate` | Alternative due date calculator |
| `CalcDueDate` | Simplified due date calc |
| `fun_StripHTML` | Strips HTML tags from text |
| `udf_StripHTML` | Alternative HTML stripper |
| `usr_html_tag_removal` | HTML tag removal |
| `Fun_getWO_approval_status` | Returns approval status for a work order |
| `Fun_get_email_liststring` | Builds email list string |
| `Find_requestid_from_subject` | Extracts request ID from email subject |
| `CalculateWorkingHoldMinutes` | Calculates on-hold duration in business minutes |
| `remove_head_and_imgs` | Removes head/img tags from HTML |

---

## Key Flow Difference: Ticketing System vs LegalDesk

### LegalDesk (Production)
```
Ticket Created --> Auto-assigned to consultant (round-robin by category) --> In Progress
```

### Ticketing System v2 (This System)
```
Ticket Created --> Unassigned state (no technician) --> Admin/Manager manually assigns --> Assigned/In Progress
```

This means:
- `usp_WorkOrder_Create` does NOT call auto-assignment logic
- The **Unassigned** view (`/tickets/unassigned`) is a primary workflow page
- Dashboard shows an **Unassigned** KPI card
- `usp_WorkOrder_AssignConsultant` is used for manual assignment

---

## Work Order Lifecycle

```
                    +----------+
          +-------->| On Hold  |<---- Clock STOPS
          |         | (ID: 2)  |      (requires reason)
          |         +----+-----+
          |              | Resume
          |              v
+---------+--+    +-----------+    +-----------+
| Unassigned |    |In Progress|    | Resolved  |---- Clock STOPS
| (ID: 301)  +--->|  (ID: 1)  +--->|  (ID: 4)  |    (requires resolution)
+-------------+    +-----+-----+    +-----+-----+
       |                 |                |
       |                 |                v
       |                 |          +-----------+
       |                 +--------->| Completed |
       |                            |  (ID: 3)  |
       |                            +-----------+
       |
       |            +-----------+
       +----------->| Cancelled |---- (requires reason)
                    | (ID: 602) |
                    +-----------+
```

### Ticket Creation Flow
1. User submits ticket with title, description, category, priority
2. Ticket created in **Unassigned** state (StatusID = 301, TechnicianId = NULL)
3. System looks up SLA by category/subcategory
4. Due date calculated using business hours (excluding holidays)
5. Ticket appears in Unassigned queue for admin/manager to assign

### Assignment Flow
1. Admin/Manager views Unassigned tickets list
2. Selects a consultant to assign
3. `usp_WorkOrder_AssignConsultant` updates TechnicianId
4. Ticket status changes to In Progress

---

## Role & Permission System

### Roles
| ID | Role | Scope | Description |
|----|------|-------|-------------|
| 1 | Admin | all | Full system access |
| 2 | User | own | Standard user (sees own tickets) |
| 3 | Manager | all | Department manager |
| 4 | Consultant | assigned | Legal consultant (sees assigned tickets) |
| 5 | BPO | - | Business Process Owner |

### Ticket Scope
| Scope | Visibility |
|-------|-----------|
| `all` | See all tickets in the system |
| `own` | See only tickets where user is requester |
| `assigned` | See only tickets assigned to the user |

### Permissions
| Module | Permissions |
|--------|------------|
| Tickets | `tickets.create`, `tickets.edit`, `tickets.change_status`, `tickets.add_resolution`, `tickets.send_approval` |
| Users | `users.view`, `users.manage`, `users.reset_password` |
| Roles | `roles.view`, `roles.manage` |
| SLA | `sla.view`, `sla.manage` |
| Holidays | `holidays.view`, `holidays.manage` |

---

## Cross-Database References (Resolved)

The original LegalDesk system references external databases (`Intranet_live`, `TimeAttendance`). In this standalone system, these are replaced with local tables:

| Original Reference | Local Replacement | Purpose |
|-------------------|-------------------|---------|
| `Intranet_live..EMPLOYEE_LIST` | `dbo.EMPLOYEE_LIST` | Employee data for requester/technician info |
| `Intranet_live..tbl_employee_contact_detail` | `dbo.tbl_employee_contact_detail` | Employee contact numbers |
| `Intranet_live.dbo.V_EMPLOYEE_list` | `dbo.V_EMPLOYEE_list` (view) | Employee list view |
| `Intranet_live.dbo.sp_token_redirect` | `dbo.sp_token_redirect` | Token auth (stub) |
| `dbo.Requester` (was cross-DB) | `dbo.Requester` (view over Users) | Maps Users to requester interface |

---

## Local Development Setup

### Prerequisites
- .NET 10 SDK
- Node.js 20+
- Network access to the production SQL Server `ASETIDEV02`

> **Important**: `appsettings.Development.json` is pre-wired to connect to the live database `ASETIDEV02/TicketingSystem` using the `tk_user` account (same DB the deployed app uses). Local backend changes affect real prod data. No local SQL Server is required.

### Server IPs (for environments where the hostname doesn't resolve)

| Hostname | IP | Role |
|----------|----|------|
| `ASETIDEV02` | `10.171.1.31` | SQL Server (TicketingSystem DB, EDP Intranet_live DB for SSO) |
| (secondary) | `10.171.1.2` | Secondary infra host — present on the same VLAN; rejects `tk_user` |

Use the IP in place of the hostname in the connection string when DNS resolution is unavailable (e.g. running tools from outside the corporate network):

```
Server=10.171.1.31;Database=TicketingSystem;Uid=tk_user;Password=TK$032!Ash;TrustServerCertificate=True;
```

For ASP.NET Core processes, override `Database:Server` via the env var `Database__Server=10.171.1.31` without editing `appsettings.Development.json`.

### 1. Start Backend
```bash
cd backend
ASPNETCORE_ENVIRONMENT=Development ASPNETCORE_URLS="http://localhost:5002" dotnet run --no-launch-profile
```
On startup the backend runs a health check, verifies all 19 critical tables and 30 stored procedures, and ensures the `vivek.k@ali-sons.com` and `sohail.iqbal@ali-sons.com` admin users exist.

### 2. Start Frontend
```bash
cd frontend
npm install
npm run dev
```

### 3. Login
Open http://localhost:4003 and sign in with your EDP/Intranet account (SSO). Admin accounts: `vivek.k@ali-sons.com`, `sohail.iqbal@ali-sons.com`.

---

## Environment Configuration

### Backend (`appsettings.Development.json`) — connects to PROD DB
| Section | Key | Value |
|---------|-----|-------|
| ConnectionStrings | EDPConnection | `ASETIDEV02 / Intranet_live` (for SSO via `sp_token_redirect`) |
| Database | Server | `ASETIDEV02` |
| Database | Database | `TicketingSystem` |
| Database | UserId | `tk_user` |
| Database | Password | `TK$032!Ash` |
| Jwt | Secret | 32+ char dev secret |
| Jwt | ExpiryMinutes | `480` (8 hours) |
| Cors | AllowedOrigins | `http://localhost:4002`, `http://localhost:4003`, `http://localhost:4004` |

### Frontend (`vite.config.ts`)
- Dev server: port `4003`
- API proxy: `/api` → `http://localhost:5002`
- Runtime API base (prod build): `frontend/public/config.json` → `apiBaseUrl`

### Deployed environment
- Frontend URL: `https://ticketing-test.ali-sons.com`
- Deployed backend `appsettings.json` (in `deployment/backend/`) points to the same DB: `ASETIDEV02/TicketingSystem` with `tk_user`.

---

## Seed Data

| Entity | Count |
|--------|-------|
| Users | 18 |
| Technicians (Consultants) | 3 (Noha Nassar, Sohail Iqbal, Vivek K) |
| Categories | 38 |
| Priorities | 4 |
| Statuses | 6 |
| Status Reasons | 12 (6 On Hold + 6 Cancel) |
| Issue Categories | 3 |
| Roles | 5 |
| Permissions | 14 |
| Dummy Work Orders | 15 (mixed statuses, priorities, assigned/unassigned) |

---

## Known Issues & Deployment Notes

1. **SMTP** - Not configured for dev. Set SMTP creds in `appsettings.Production.json` for emails to work
2. **Legacy SPs** - Some legacy SPs reference `Intranet_live` DB. All `usp_*` SPs used by v2 are fixed
3. **Schema warnings** - `TimeAttendance` view errors during schema.sql run are non-critical
4. **Password policy** - Min 8 chars, uppercase, lowercase, digit, special character
5. **Browser cache** - After first deployment, do Ctrl+Shift+R to clear stale cache
6. **Auto-admin** - Backend auto-creates vivek.k and sohail.iqbal as Admin on startup if missing

_Last updated: 30 November 2026_
