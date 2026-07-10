-- ============================================================================
-- Fix: the 2026-06-25 task re-seed (from "Process design - Final") set every
-- predefined task IsMandatory = 1, which hid the OPTIONAL one-click suggestions
-- (usp_Finance_PredefinedTask_OptionsForTicket returns only IsMandatory = 0 tasks).
-- The sheet has no mandatory column; the correct mapping is IsMandatory = AutoCreate
-- (auto-created tasks are required; non-auto tasks are optional suggestions).
-- Auto-spawn on ticket create is driven by AutoCreate, so this does not change which
-- tasks spawn — it only restores the optional suggestions. Idempotent.
-- ============================================================================
UPDATE dbo.Finance_PredefinedTask
   SET IsMandatory = AutoCreate
 WHERE IsActive = 1
   AND IsMandatory <> AutoCreate;
GO
