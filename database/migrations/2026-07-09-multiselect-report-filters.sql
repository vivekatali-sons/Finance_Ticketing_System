/* =============================================================================
   2026-07-09  Multi-select filters (All Tickets + Reports) + due-date filter
   -----------------------------------------------------------------------------
   Applied LIVE to PROD (FSS_ServiceDesk_V2). SP changes are DB-only; the paired
   C#/frontend changes ship in the 2026-07-09 deploy bundle.

   usp_WorkOrder_List (All Tickets):
     + @SubCategoryIds NVARCHAR(400)  -> w.SUBCATEGORYID IN (STRING_SPLIT)
     + @CreatedByIds   NVARCHAR(800)  -> w.CREATEDBYID   IN (STRING_SPLIT)
     + @RequesterIds   NVARCHAR(800)  -> CONVERT(NVARCHAR(50), w.REQUESTERID) IN (STRING_SPLIT)
     (each AND-ed into all 3 query blocks: data SELECT, @TotalCount, KPI)
     + SELECT now returns SubCategoryId + RequesterId (so the UI can build id-mapped
       filter options). @DueDateFrom/@DueDateTo already existed -> now surfaced in the UI
       as a Due-date window ("Due Today" = tickets due today, ~194 at apply time).
     Existing multi params (StatusIds/PriorityIds/CategoryIds/TechnicianIds/
     BusinessUnitIds/SectionIds) were already present.

   usp_ContractTracking_List (Reports > Tickets):
     @ContractStatus widened 100 -> 400 and now CSV: s.STATUSNAME IN (STRING_SPLIT)
     so multiple statuses filter at once.

   usp_FinanceTask_Report (Reports > Tasks):
     @StatusFilter widened 60 -> 200 and now CSV: t.Status IN (STRING_SPLIT).

   VERIFIED (TotalCount): StatusIds '1,2' = 1148 = 662+486 (exact union);
   contract-tracking 'In Progress,Onhold' = 1139 (> 652 single); task-report
   'In Progress,Completed' = 315 (> 255); @SubCategoryIds/@CreatedByIds/@RequesterIds
   and the due-date window all execute cleanly.

   All new params default NULL -> zero behaviour change until the UI sends them.

   -----------------------------------------------------------------------------
   FOLLOW-UP APPLIED (same day): Reports Category + Sub-Category filters (name-based).
   usp_ContractTracking_List: + @CategoryNames + @SubCategoryNames (NVARCHAR(MAX), CSV);
     category/taxonomy joins added to the COUNT block (it only had status before) so the
     total matches the filtered list. @ContractStatus widened 50 -> 400.
   usp_FinanceTask_Report: + @CategoryNames + @SubCategoryNames (CSV); SubCategoryDefinition
     join added to the COUNT block; @StatusFilter widened 30 -> 200 (earlier widen had
     missed it — it was 30, not 60 — so long multi-status was being truncated).
   Verified: contract-tracking 124363 -> 89034 for 'Account Payable'; task-report 361 -> 359
   for 'PAYMENTS'; 5-status CSV no longer truncates.
   Paired C# (deploy): WorkOrder + Task report controllers/services/repos thread
   categoryNames/subCategoryNames; frontend ReportsPage got Category + Sub-Category
   multi-selects (options derived from the loaded rows, filtered server-side by name).
   ============================================================================= */
