-- =============================================================================
-- 2026-09-08 | Restore the per-BU assignee pools of the 4 AP tasks flattened by cascades
--
-- Context: Settings > Assignment > Task Assignment (2026-09-04) and the Taxonomy Edit-Task
-- modal (2026-07-14) both cascaded an assignee edit across EVERY BU node of an item.
-- Jeanar's 41 edits on 2026-09-07 (plus Ahmad's August modal saves and a Sep-4 test) left
-- these tasks with one identical pool in all 19 AP business units.
--
-- Source of truth for the restore: the June 2026 seed rows in Finance_PredefinedTaskAssignee
-- (Id < 402), which hold the original per-BU design from the "Process design - Final" sheet
-- (BU-specific accountants per node). Every row with Id >= 402 for these tasks was produced
-- by a cascade, never by a per-BU decision, so it is switched off. Nothing is deleted; the
-- rows stay for audit and can be re-enabled per BU with the fixed editor.
--
-- Scope: AP section, tasks "Vendor Reconciliation", "Internal Memo Invoice Booking",
-- "Booking of Insurance Refund AP invoice", "Regular Supplier Invoice Booking".
-- "Marketing Invoice Booking" is deliberately EXCLUDED: it had no pool before 2026-09-07,
-- so Jeanar's pool (Manoj | Diane on its 3 BUs) is kept.
-- Users who are no longer active are not re-enabled (reported by the apply script).
-- =============================================================================
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
GO

DECLARE @ap INT = (SELECT SectionId FROM dbo.Finance_Section WHERE Code = 'AP');

;WITH tgt AS (
    SELECT a.Id, a.IsActive, a.AssigneeUserId
    FROM dbo.Finance_PredefinedTaskAssignee a
    JOIN dbo.Finance_PredefinedTask pt ON pt.PredefinedTaskId = a.PredefinedTaskId
    JOIN dbo.Finance_Taxonomy t ON t.TaxonomyId = pt.TaxonomyId
    WHERE t.SectionId = @ap AND pt.IsActive = 1 AND t.IsActive = 1
      AND pt.TaskName IN (N'Vendor Reconciliation', N'Internal Memo Invoice Booking',
                          N'Booking of Insurance Refund AP invoice', N'Regular Supplier Invoice Booking')
)
UPDATE tgt SET IsActive = CASE
        WHEN Id < 402 AND EXISTS (SELECT 1 FROM dbo.Users u WHERE u.UserId = tgt.AssigneeUserId AND u.IsActive = 1) THEN 1
        ELSE 0 END;

-- Round-robin pointers for these tasks are reset so the first spawn starts at SeqNo 1.
DELETE tr FROM dbo.Finance_PredefinedTaskTracker tr
JOIN dbo.Finance_PredefinedTask pt ON pt.PredefinedTaskId = tr.PredefinedTaskId
JOIN dbo.Finance_Taxonomy t ON t.TaxonomyId = pt.TaxonomyId
WHERE t.SectionId = @ap AND pt.TaskName IN (N'Vendor Reconciliation', N'Internal Memo Invoice Booking',
                                            N'Booking of Insurance Refund AP invoice', N'Regular Supplier Invoice Booking');

EXEC dbo.usp_Finance_ConfigAudit_Log @EntityType = N'TaskAssignee', @EntityId = NULL, @Action = N'Restore',
     @Detail = N'AP task pools restored to the June per-BU design for Vendor Reconciliation, Internal Memo Invoice Booking, Booking of Insurance Refund AP invoice, Regular Supplier Invoice Booking (cascade damage 2026-08 to 2026-09-07)',
     @ChangedByUserId = NULL;
GO
