-- ============================================================================
-- 2026-06-04  ·  Swap Finance technician set
-- ============================================================================
-- The default Technicians list is inherited from the legal template (Vivek,
-- Noha, Sohail). For the Finance Ticketing System the actual consultants
-- need to be the Finance sub-team staff. This migration:
--   1. Adds 10 Finance technicians (AP / AR / BRS / FA cross-section).
--   2. Wires them into the auto-assignment matrix in place of Vivek across
--      all AP / AR / BRS / FA items.
--   3. Reassigns the 3 open tickets currently held by Vivek to the right
--      Finance staff for those items.
--   4. Marks Vivek's Technician record inactive so he stops appearing in
--      dropdowns and on the consultant workload dashboard.
--
-- Vivek's User account stays untouched (he keeps Admin login).
-- Noha and Sohail are left as-is (this migration only addresses Vivek per
-- the explicit ask; can be done in a follow-up).
-- Idempotent on the inserts via NOT EXISTS guards.
-- ============================================================================

SET NOCOUNT ON;
GO


-- ─── 1. Insert Finance technicians ────────────────────────────────────────
INSERT INTO dbo.Technicians (TECHNICIAN_NAME, Emp_EmailID, ISDELETED)
SELECT v.name, v.email, 0
FROM (VALUES
    (N'Ahmad Basil Salah Babaa',  N'ahmad.basil@ali-sons.com'),
    (N'Jeanar Malabanan Galicia', N'jeanar.malabanan@ali-sons.com'),
    (N'Rehan Shahid',             N'rehan.shahid@ali-sons.com'),
    (N'Salman Farsi',             N'salman.farsi@ali-sons.com'),
    (N'Walid Ahmed',              N'walid.ahmed@ali-sons.com'),
    (N'Noor Mohamed',             N'noor.mohamed@ali-sons.com'),
    (N'Abdelrahman Deyab',        N'abdelrahman.deyab@ali-sons.com'),
    (N'Omar Al Saoudi',           N'omar.alsaoudi@ali-sons.com'),
    (N'Najibudheen Tharakath',    N'najibudheen.t@ali-sons.com'),
    (N'Muhammad Farhan',          N'muhammad.farhan@ali-sons.com')
) AS v(name, email)
WHERE NOT EXISTS (SELECT 1 FROM dbo.Technicians t WHERE t.Emp_EmailID = v.email);
GO


-- ─── 2. Wire Finance technicians into the auto-assignment matrix ──────────
DECLARE @AhmadId        BIGINT = (SELECT TOP 1 TECHNICIANID FROM dbo.Technicians WHERE Emp_EmailID = N'ahmad.basil@ali-sons.com');
DECLARE @JeanarId       BIGINT = (SELECT TOP 1 TECHNICIANID FROM dbo.Technicians WHERE Emp_EmailID = N'jeanar.malabanan@ali-sons.com');
DECLARE @RehanId        BIGINT = (SELECT TOP 1 TECHNICIANID FROM dbo.Technicians WHERE Emp_EmailID = N'rehan.shahid@ali-sons.com');
DECLARE @SalmanId       BIGINT = (SELECT TOP 1 TECHNICIANID FROM dbo.Technicians WHERE Emp_EmailID = N'salman.farsi@ali-sons.com');
DECLARE @WalidId        BIGINT = (SELECT TOP 1 TECHNICIANID FROM dbo.Technicians WHERE Emp_EmailID = N'walid.ahmed@ali-sons.com');
DECLARE @NoorId         BIGINT = (SELECT TOP 1 TECHNICIANID FROM dbo.Technicians WHERE Emp_EmailID = N'noor.mohamed@ali-sons.com');
DECLARE @AbdelrahmanId  BIGINT = (SELECT TOP 1 TECHNICIANID FROM dbo.Technicians WHERE Emp_EmailID = N'abdelrahman.deyab@ali-sons.com');
DECLARE @OmarId         BIGINT = (SELECT TOP 1 TECHNICIANID FROM dbo.Technicians WHERE Emp_EmailID = N'omar.alsaoudi@ali-sons.com');
DECLARE @NajibudheenId  BIGINT = (SELECT TOP 1 TECHNICIANID FROM dbo.Technicians WHERE Emp_EmailID = N'najibudheen.t@ali-sons.com');
DECLARE @FarhanId       BIGINT = (SELECT TOP 1 TECHNICIANID FROM dbo.Technicians WHERE Emp_EmailID = N'muhammad.farhan@ali-sons.com');

-- ItemId × TechnicianId eligibility — mirrors how the Finance sub-team
-- leads route work according to the AP / AR / FA / BRS spreadsheets.
INSERT INTO dbo.Finance_AutoAssignment (ItemId, TechnicianId, IsActive)
SELECT v.itemId, v.techId, 1
FROM (VALUES
    -- ── AP Invoice Booking (Salman + Jeanar lead) ──
    (100111, @SalmanId), (100111, @JeanarId),
    (100112, @SalmanId),
    (100113, @SalmanId),
    (100114, @SalmanId),
    (100121, @SalmanId),
    (100131, @SalmanId),
    (100141, @SalmanId),
    (100151, @JeanarId),
    (100161, @SalmanId),
    -- ── AP Reconciliation ──
    (100211, @JeanarId),
    -- ── AP Payments (Walid + Ahmad) ──
    (100311, @WalidId), (100311, @AhmadId),
    (100321, @WalidId),
    (100331, @WalidId),
    (100341, @WalidId),
    (100342, @WalidId),
    (100351, @WalidId),
    (100361, @WalidId),
    (100371, @WalidId),
    (100381, @WalidId),
    (100391, @AhmadId),
    (100401, @WalidId),
    (100411, @WalidId),
    -- ── AP Petty Cash (Noor) ──
    (100421, @NoorId),
    (100431, @NoorId),
    -- ── AP Reports / Others (Jeanar) ──
    (100511, @JeanarId),
    (100521, @JeanarId),
    (100611, @JeanarId),
    (100621, @JeanarId),
    (100631, @JeanarId),
    -- ── AP Vendor Mgmt (Jeanar) ──
    (100711, @JeanarId),
    -- ── AR (Abdelrahman, Omar, Najibudheen, Farhan) ──
    (110111, @AbdelrahmanId), (110111, @OmarId),
    (110112, @AbdelrahmanId), (110112, @OmarId),
    (110113, @NajibudheenId), (110113, @OmarId),
    (110114, @OmarId),
    (110115, @AbdelrahmanId),
    (110116, @OmarId),
    (110117, @AbdelrahmanId),
    (110118, @AbdelrahmanId),
    (110119, @AbdelrahmanId),
    (110120, @AbdelrahmanId),
    (110121, @AbdelrahmanId),
    (110122, @NajibudheenId),
    (110123, @AbdelrahmanId),
    (110124, @NajibudheenId), (110124, @FarhanId),
    (110125, @NajibudheenId),
    (110126, @NajibudheenId),
    (110127, @AbdelrahmanId),
    (110128, @NajibudheenId),
    (110129, @NajibudheenId),
    (110130, @FarhanId),
    -- ── BRS (Rehan) ──
    (120111, @RehanId),
    (120121, @RehanId),
    (120131, @RehanId),
    (120211, @RehanId),
    (120221, @RehanId),
    (120231, @RehanId),
    (120241, @RehanId),
    (120251, @RehanId),
    (120261, @RehanId),
    (120271, @RehanId),
    (120281, @RehanId),
    (120311, @RehanId),
    (120321, @RehanId),
    -- ── FA (Rehan) ──
    (130111, @RehanId),
    (130211, @RehanId),
    (130311, @RehanId),
    (130321, @RehanId),
    (130331, @RehanId),
    (130341, @RehanId),
    (130411, @RehanId),
    (130511, @RehanId),
    (130611, @RehanId),
    (130621, @RehanId),
    (130711, @RehanId),
    (130721, @RehanId),
    (130731, @RehanId),
    (130741, @RehanId),
    (130751, @RehanId),
    (130811, @RehanId),
    (130821, @RehanId),
    (130831, @RehanId),
    (130841, @RehanId)
) AS v(itemId, techId)
WHERE NOT EXISTS (
    SELECT 1 FROM dbo.Finance_AutoAssignment fa
    WHERE fa.ItemId = v.itemId AND fa.TechnicianId = v.techId
);


-- ─── 3. Remove Vivek's rows from the auto-assignment matrix ───────────────
DELETE FROM dbo.Finance_AutoAssignment WHERE TechnicianId = 68;


-- ─── 4. Reassign Vivek's currently-held open tickets ──────────────────────
-- Item 100341 Final Settlement → Walid (AP Payments)
UPDATE dbo.WorkOrder
SET TECHNICIANID = @WalidId, MODIFIEDTIME = GETDATE()
WHERE TECHNICIANID = 68 AND ItemId = 100341;

-- Item 110113 Customer Refunds → Najibudheen (AR)
UPDATE dbo.WorkOrder
SET TECHNICIANID = @NajibudheenId, MODIFIEDTIME = GETDATE()
WHERE TECHNICIANID = 68 AND ItemId = 110113;

-- Item 130111 Asset Capitalisation → Rehan (FA)
UPDATE dbo.WorkOrder
SET TECHNICIANID = @RehanId, MODIFIEDTIME = GETDATE()
WHERE TECHNICIANID = 68 AND ItemId = 130111;

-- Catch-all: any other ticket still on Vivek goes to the lowest-loaded
-- Finance staff for that item (or Jeanar as a safe default).
UPDATE wo
SET TECHNICIANID = ISNULL((
    SELECT TOP 1 fa.TechnicianId
    FROM dbo.Finance_AutoAssignment fa
    LEFT JOIN dbo.WorkOrder wo2
        ON wo2.TECHNICIANID = fa.TechnicianId AND wo2.STATUSID NOT IN (3, 4, 602)
    WHERE fa.ItemId = wo.ItemId AND fa.IsActive = 1
    GROUP BY fa.TechnicianId
    ORDER BY COUNT(wo2.WORKORDERID) ASC, fa.TechnicianId ASC
), @JeanarId),
    MODIFIEDTIME = GETDATE()
FROM dbo.WorkOrder wo
WHERE wo.TECHNICIANID = 68;


-- ─── 5. Mark Vivek inactive in Technicians ────────────────────────────────
UPDATE dbo.Technicians SET ISDELETED = 1 WHERE TECHNICIANID = 68;


-- ─── 6. Sanity checks ────────────────────────────────────────────────────
SELECT COUNT(*) AS ActiveTechnicians FROM dbo.Technicians WHERE (ISDELETED IS NULL OR ISDELETED = 0);
SELECT COUNT(*) AS FinanceAssignmentRules FROM dbo.Finance_AutoAssignment;
SELECT COUNT(*) AS TicketsStillOnVivek FROM dbo.WorkOrder WHERE TECHNICIANID = 68;

SELECT TECHNICIANID, TECHNICIAN_NAME, Emp_EmailID, ISDELETED
FROM dbo.Technicians
WHERE TECHNICIANID = 68 OR Emp_EmailID LIKE '%@ali-sons.com' AND TECHNICIAN_NAME NOT IN ('Noha Nassar', 'Sohail Iqbal', 'Vivek K')
ORDER BY TECHNICIANID;
GO
