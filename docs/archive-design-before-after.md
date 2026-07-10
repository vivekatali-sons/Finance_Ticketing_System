# WorkOrder archive — before / after (V2)

One-time move of **Closed (STATUSID=3)** tickets into per-year archive tables, by **created year**.
Live table drops 122,502 → ~3,687. Closed tickets stay fully openable via a union view.

## Before

```mermaid
flowchart TD
    subgraph reads_writes[All SPs - reads and writes]
      L[usp_WorkOrder_List - All Tickets]
      G[usp_WorkOrder_GetById]
      D[usp_Dashboard_Summary / Reports]
      W[Create / Update / UpdateStatus]
    end
    WO[(dbo.WorkOrder<br/>122,502 rows<br/>all statuses)]
    L --> WO
    G --> WO
    D --> WO
    W --> WO
    WO -. WOID .-> DEP[(Dependent tables<br/>Conversation / History / Attachments)]
```

## After

```mermaid
flowchart TD
    L[usp_WorkOrder_List / ListUnassigned]
    W[Create / Update / Status / Assign / Triage]
    G[usp_WorkOrder_GetById]
    D[Dashboard_Summary / FinanceApproval_History<br/>ContractTracking_List / FinanceTask_Report]

    LIVE[(dbo.WorkOrder - LIVE<br/>~3,687 rows<br/>Completed + active + unassigned)]
    V{{vw_WorkOrder_All - VIEW<br/>UNION ALL}}
    A2023[(WorkOrder_2023 - 20,818)]
    A2024[(WorkOrder_2024 - 36,231)]
    A2025[(WorkOrder_2025 - 39,441)]
    A2026[(WorkOrder_2026 - 22,325)]
    DEP[(Dependent tables<br/>Conversation / History / Attachments<br/>keyed by WOID - unchanged)]

    L --> LIVE
    W --> LIVE
    G --> V
    D --> V
    V --- LIVE
    V --- A2023
    V --- A2024
    V --- A2025
    V --- A2026
    LIVE -. WOID .-> DEP
    A2023 -. WOID .-> DEP
    A2024 -. WOID .-> DEP
    A2025 -. WOID .-> DEP
    A2026 -. WOID .-> DEP
```

## Counts

| Bucket | Rows |
|---|--:|
| WorkOrder_2023 (Closed, created 2023) | 20,818 |
| WorkOrder_2024 | 36,231 |
| WorkOrder_2025 | 39,441 |
| WorkOrder_2026 | 22,325 |
| **Archived total** | **118,815** |
| Live WorkOrder after (Completed 1,881 + active 1,588 + unassigned 142 + cancelled 11 + null 65) | **3,687** |
