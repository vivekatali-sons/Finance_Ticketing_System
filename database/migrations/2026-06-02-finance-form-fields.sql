-- ============================================================================
-- 2026-06-02  ·  Finance taxonomy + form-driving lookups
-- ============================================================================
-- Wires the new Create-Ticket form (BU → Category → Sub-Category → Item) for
-- the Finance Ticketing System. The form was inherited from the legal/contract
-- template; this migration adds the structures the new form needs without
-- touching the existing legal seed (which will be retired post-go-live).
--
-- Changes:
--   1. CategoryDefinition + AttachmentsRequired  — drives whether the form
--      requires attachments for that category (configurable per Finance's ask).
--   2. ItemDefinition + SLA columns (SlaText, ResolutionDays, ResolutionHours)
--      so the SLA is denormalised onto the Item leaf — single lookup roundtrip
--      from the cascading form once the user picks an item.
--   3. New BusinessUnitDefinition table (BU + BU group from AP spreadsheet).
--   4. usp_Category_List rewrite to return AttachmentsRequired alongside the
--      existing columns (DRY: the controller flows it through unchanged).
--   5. New SPs: usp_BusinessUnit_List, usp_Item_ListBySubCategory, usp_Item_GetById.
--   6. Seed of the Finance taxonomy at IDs ≥ 1000 so it doesn't collide with
--      the legacy legal seed currently in CategoryDefinition (IDs 1–38).
--
-- Idempotent: re-running is safe (NOT EXISTS guards, sys.columns checks,
-- DROP-IF-EXISTS before CREATE PROCEDURE).
-- ============================================================================

SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
GO


-- ─── 1. CategoryDefinition + AttachmentsRequired ────────────────────────────
IF NOT EXISTS (
    SELECT 1 FROM sys.columns
    WHERE object_id = OBJECT_ID(N'dbo.CategoryDefinition')
      AND name = N'AttachmentsRequired'
)
BEGIN
    ALTER TABLE dbo.CategoryDefinition
        ADD AttachmentsRequired BIT NOT NULL CONSTRAINT DF_CategoryDefinition_AttachmentsRequired DEFAULT (0);
END
GO


-- ─── 2. ItemDefinition + SLA columns ────────────────────────────────────────
-- SLA text is stored verbatim (Finance writes "3Days", "1Day", "After Period
-- Close", etc.) so reports stay faithful to source data; the numeric columns
-- are populated where the text resolves cleanly, used by the due-date engine.
IF NOT EXISTS (
    SELECT 1 FROM sys.columns
    WHERE object_id = OBJECT_ID(N'dbo.ItemDefinition') AND name = N'SlaText'
)
BEGIN
    ALTER TABLE dbo.ItemDefinition ADD SlaText NVARCHAR(50) NULL;
END
GO

IF NOT EXISTS (
    SELECT 1 FROM sys.columns
    WHERE object_id = OBJECT_ID(N'dbo.ItemDefinition') AND name = N'ResolutionDays'
)
BEGIN
    ALTER TABLE dbo.ItemDefinition ADD ResolutionDays INT NULL;
END
GO

IF NOT EXISTS (
    SELECT 1 FROM sys.columns
    WHERE object_id = OBJECT_ID(N'dbo.ItemDefinition') AND name = N'ResolutionHours'
)
BEGIN
    ALTER TABLE dbo.ItemDefinition ADD ResolutionHours INT NULL;
END
GO


-- ─── 3. BusinessUnitDefinition ──────────────────────────────────────────────
-- BUGroup carries the A/B/C/D grouping from the AP spreadsheet — used by the
-- assignment matrix once the Finance Thursday dataset is loaded.
IF OBJECT_ID(N'dbo.BusinessUnitDefinition', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.BusinessUnitDefinition (
        BusinessUnitId    BIGINT       NOT NULL CONSTRAINT PK_BusinessUnitDefinition PRIMARY KEY,
        BusinessUnitName  NVARCHAR(100) NOT NULL,
        BUGroup           NVARCHAR(20)  NULL,
        IsActive          BIT           NOT NULL CONSTRAINT DF_BusinessUnitDefinition_IsActive DEFAULT (1),
        CONSTRAINT UQ_BusinessUnitDefinition_Name UNIQUE (BusinessUnitName)
    );
END
GO


-- ─── 4. usp_Category_List (rewrite to include AttachmentsRequired) ─────────
IF OBJECT_ID(N'dbo.usp_Category_List', N'P') IS NOT NULL
    DROP PROCEDURE dbo.usp_Category_List;
GO

CREATE PROCEDURE dbo.usp_Category_List
AS
BEGIN
    SET NOCOUNT ON;
    SELECT
        CATEGORYID            AS CategoryId,
        CATEGORYNAME          AS CategoryName,
        CATEGORYDESCRIPTION   AS Description,
        1                     AS IsActive,
        AttachmentsRequired   AS AttachmentsRequired
    FROM dbo.CategoryDefinition
    WHERE ISDELETED = 0 OR ISDELETED IS NULL
    ORDER BY CATEGORYNAME;
END
GO


-- ─── 5. usp_BusinessUnit_List ──────────────────────────────────────────────
IF OBJECT_ID(N'dbo.usp_BusinessUnit_List', N'P') IS NOT NULL
    DROP PROCEDURE dbo.usp_BusinessUnit_List;
GO

CREATE PROCEDURE dbo.usp_BusinessUnit_List
AS
BEGIN
    SET NOCOUNT ON;
    SELECT
        BusinessUnitId,
        BusinessUnitName,
        BUGroup,
        IsActive
    FROM dbo.BusinessUnitDefinition
    WHERE IsActive = 1
    ORDER BY BusinessUnitName;
END
GO


-- ─── 6. usp_Item_ListBySubCategory ─────────────────────────────────────────
IF OBJECT_ID(N'dbo.usp_Item_ListBySubCategory', N'P') IS NOT NULL
    DROP PROCEDURE dbo.usp_Item_ListBySubCategory;
GO

CREATE PROCEDURE dbo.usp_Item_ListBySubCategory
    @SubCategoryId BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT
        ITEMID            AS ItemId,
        SUBCATEGORYID     AS SubCategoryId,
        NAME              AS ItemName,
        SlaText,
        ResolutionDays,
        ResolutionHours,
        CASE WHEN (ISDELETED = 0 OR ISDELETED IS NULL) THEN 1 ELSE 0 END AS IsActive
    FROM dbo.ItemDefinition
    WHERE SUBCATEGORYID = @SubCategoryId
      AND (ISDELETED = 0 OR ISDELETED IS NULL)
    ORDER BY NAME;
END
GO


-- ─── 7. usp_Item_GetById ───────────────────────────────────────────────────
IF OBJECT_ID(N'dbo.usp_Item_GetById', N'P') IS NOT NULL
    DROP PROCEDURE dbo.usp_Item_GetById;
GO

CREATE PROCEDURE dbo.usp_Item_GetById
    @ItemId BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT TOP 1
        ITEMID            AS ItemId,
        SUBCATEGORYID     AS SubCategoryId,
        NAME              AS ItemName,
        SlaText,
        ResolutionDays,
        ResolutionHours,
        CASE WHEN (ISDELETED = 0 OR ISDELETED IS NULL) THEN 1 ELSE 0 END AS IsActive
    FROM dbo.ItemDefinition
    WHERE ITEMID = @ItemId;
END
GO


-- ─── 8. Seed: BusinessUnitDefinition ───────────────────────────────────────
-- Drawn from AP Categories.xlsx (BU-Task-Staff sheet) — covers the ~25 BUs
-- finance actively routes against. BU groups A–D match the spreadsheet.
INSERT INTO dbo.BusinessUnitDefinition (BusinessUnitId, BusinessUnitName, BUGroup, IsActive)
SELECT v.BusinessUnitId, v.BusinessUnitName, v.BUGroup, 1
FROM (VALUES
    (1001, N'Al Maha',                       N'B'),
    (1002, N'AMWAJ',                         N'A'),
    (1003, N'ASCC',                          N'B'),
    (1004, N'ASCI',                          N'B'),
    (1005, N'ASH',                           N'A'),
    (1006, N'ASMD',                          N'C'),
    (1007, N'ASMEF',                         N'D'),
    (1008, N'ASOEM',                         N'D'),
    (1009, N'ASOS',                          N'D'),
    (1010, N'EAC AUH',                       N'B'),
    (1011, N'EAI',                           N'B'),
    (1012, N'ERAC',                          N'A'),
    (1013, N'GSMD',                          N'C'),
    (1014, N'IEMM',                          N'C'),
    (1015, N'ABKI',                          NULL),
    (1016, N'Audi',                          NULL),
    (1017, N'Corporate',                     NULL),
    (1018, N'Eurostar',                      NULL),
    (1019, N'FoodCo',                        NULL),
    (1020, N'Interiors',                     NULL),
    (1021, N'MG',                            NULL),
    (1022, N'Porsche',                       NULL),
    (1023, N'Skoda',                         NULL),
    (1024, N'Volkswagen',                    NULL),
    (1025, N'La Suite Hotel',                NULL)
) AS v(BusinessUnitId, BusinessUnitName, BUGroup)
WHERE NOT EXISTS (
    SELECT 1 FROM dbo.BusinessUnitDefinition b WHERE b.BusinessUnitId = v.BusinessUnitId
);
GO


-- ─── 9. Seed: CategoryDefinition (Finance, IDs ≥ 1000) ─────────────────────
-- Categories are seeded with the AttachmentsRequired flag pre-set per the
-- spreadsheet hints. Finance can flip these in the admin UI as needed.
INSERT INTO dbo.CategoryDefinition (CATEGORYID, CATEGORYNAME, CATEGORYDESCRIPTION, ISDELETED, AttachmentsRequired)
SELECT v.CategoryId, v.CategoryName, v.Description, 0, v.AttachmentsRequired
FROM (VALUES
    -- Accounts Payable
    (1001, N'AP - Invoice Booking',    N'Accounts Payable: invoice booking workflows',     CAST(1 AS BIT)),
    (1002, N'AP - Reconciliation',     N'Accounts Payable: supplier reconciliations',      CAST(0 AS BIT)),
    (1003, N'AP - Payments',           N'Accounts Payable: vendor/supplier payments',      CAST(1 AS BIT)),
    (1004, N'AP - Petty Cash',         N'Accounts Payable: petty cash booking + reimburse',CAST(1 AS BIT)),
    (1005, N'AP - Reports',            N'Accounts Payable: monthly + ad-hoc reports',      CAST(0 AS BIT)),
    (1006, N'AP - Others',             N'Accounts Payable: queries, follow-ups, misc',     CAST(0 AS BIT)),
    (1007, N'AP - Vendor Management',  N'Accounts Payable: vendor creation + admin',       CAST(1 AS BIT)),
    -- Accounts Receivable (flat — no sub-cats in source data)
    (1101, N'AR - Accounts Receivable',N'Accounts Receivable: all AR task types',          CAST(0 AS BIT)),
    -- Bank Reconciliation
    (1201, N'BRS - Bank Reconciliation', N'Bank reconciliation + ageing',                  CAST(0 AS BIT)),
    (1202, N'BRS - Postings',          N'Automotive division postings (charges, transfers)',CAST(1 AS BIT)),
    (1203, N'BRS - Others',            N'BRS: queries + misc',                             CAST(0 AS BIT)),
    -- Fixed Assets
    (1301, N'FA - Asset Capitalisation', N'Asset capitalisation requests',                 CAST(1 AS BIT)),
    (1302, N'FA - Asset Creation',     N'Asset creation requests',                         CAST(1 AS BIT)),
    (1303, N'FA - Asset Disposal',     N'Asset disposal/scrap/write-off',                  CAST(1 AS BIT)),
    (1304, N'FA - Budget Confirmation',N'Budget confirmation requests',                    CAST(0 AS BIT)),
    (1305, N'FA - GL Postings',        N'Fixed Asset GL postings',                         CAST(1 AS BIT)),
    (1306, N'FA - NBV',                N'Net book value lookups',                          CAST(0 AS BIT)),
    (1307, N'FA - Reports',            N'FAR, TB vs FAR, BDP, insurance reports',          CAST(0 AS BIT)),
    (1308, N'FA - Others',             N'FA: rectifications, audits, tagging, misc',       CAST(0 AS BIT))
) AS v(CategoryId, CategoryName, Description, AttachmentsRequired)
WHERE NOT EXISTS (
    SELECT 1 FROM dbo.CategoryDefinition c WHERE c.CATEGORYID = v.CategoryId
);
GO


-- ─── 10. Seed: SubCategoryDefinition (AP fully, others stub) ────────────────
-- IDs follow 10nnn for AP, 11nnn for AR, 12nnn for BRS, 13nnn for FA so a
-- glance at the ID tells you the team. AR uses one stub sub-cat ("AR Tasks")
-- so the form still cascades — the actual variation lives at Item level
-- (matches the user's reconciliation rule: pad missing levels with parent name).
INSERT INTO dbo.SubCategoryDefinition (SUBCATEGORYID, CATEGORYID, NAME, DESCRIPTION, ISDELETED)
SELECT v.SubCategoryId, v.CategoryId, v.Name, v.Description, 0
FROM (VALUES
    -- AP - Invoice Booking (CategoryId 1001)
    (10011, 1001, N'Regular Supplier Invoice', N''),
    (10012, 1001, N'Utilities',                N''),
    (10013, 1001, N'Internal Memo',            N''),
    (10014, 1001, N'Insurance',                N''),
    (10015, 1001, N'Intercompany',             N''),
    (10016, 1001, N'Others',                   N''),
    -- AP - Reconciliation (CategoryId 1002)
    (10021, 1002, N'Supplier Reconciliation',  N''),
    -- AP - Payments (CategoryId 1003)
    (10031, 1003, N'Vendor Payments',          N''),
    (10032, 1003, N'Supplier Advances',        N''),
    (10033, 1003, N'Subcontractor',            N''),
    (10034, 1003, N'Employees Payments',       N''),
    (10035, 1003, N'Internal Memo',            N''),
    (10036, 1003, N'Refund',                   N''),
    (10037, 1003, N'Related Party',            N''),
    (10038, 1003, N'Utility Payment',          N''),
    (10039, 1003, N'Salary Funds (exceptional)', N''),
    (10040, 1003, N'Zero Payment / AP-AR Netting', N''),
    (10041, 1003, N'Others',                   N''),
    -- AP - Petty Cash (CategoryId 1004)
    (10042, 1004, N'ER Booking',               N''),
    (10043, 1004, N'Reimbursement',            N''),
    -- AP - Reports (CategoryId 1005)
    (10051, 1005, N'Monthly Reports',          N''),
    (10052, 1005, N'Others',                   N''),
    -- AP - Others (CategoryId 1006)
    (10061, 1006, N'Queries',                  N''),
    (10062, 1006, N'Follow ups',               N''),
    (10063, 1006, N'Others',                   N''),
    -- AP - Vendor Management (CategoryId 1007)
    (10071, 1007, N'Vendor Creation (Employees)', N''),
    -- AR stub (CategoryId 1101) — variation is at Item level
    (11011, 1101, N'AR Tasks',                 N'Padded sub-cat — actual variation at Item level'),
    -- BRS - Bank Reconciliation (CategoryId 1201)
    (12011, 1201, N'Bank Reconciliation',                    N''),
    (12012, 1201, N'BRS Control Sheet (Automotive Division)',N''),
    (12013, 1201, N'BRS Ageing (Automotive Division)',       N''),
    -- BRS - Postings (CategoryId 1202)
    (12021, 1202, N'Bank Charges',             N''),
    (12022, 1202, N'LC / LG Charges',          N''),
    (12023, 1202, N'Auto Debit - Credit Cards',N''),
    (12024, 1202, N'Auto Debit - Utilities',   N''),
    (12025, 1202, N'Intercompany Transfer',    N''),
    (12026, 1202, N'Bank Transfers',           N''),
    (12027, 1202, N'Interest',                 N''),
    (12028, 1202, N'Others',                   N''),
    -- BRS - Others (CategoryId 1203)
    (12031, 1203, N'Queries',                  N''),
    (12032, 1203, N'Others',                   N''),
    -- FA — single sub-cat per category (padded; variation at Item level)
    (13011, 1301, N'Asset Capitalisation',     N''),
    (13021, 1302, N'Asset Creation',           N''),
    (13031, 1303, N'Disposal / Retirement',    N''),
    (13032, 1303, N'Scrap / Customer Sale',    N''),
    (13033, 1303, N'Disposal towards Inventory', N''),
    (13034, 1303, N'Write off',                N''),
    (13041, 1304, N'Budget Confirmation',      N''),
    (13051, 1305, N'FA GL Postings',           N''),
    (13061, 1306, N'NBV for few Vehicle',      N''),
    (13062, 1306, N'NBV for Bulk Vehicle',     N''),
    (13071, 1307, N'FAR / Fixed Asset Register', N''),
    (13072, 1307, N'TB vs FAR Recon',          N''),
    (13073, 1307, N'Fixed Asset Schedule',     N''),
    (13074, 1307, N'BDP Report',               N''),
    (13075, 1307, N'FA Insurance Data Report', N''),
    (13081, 1308, N'Rectification / Correction', N''),
    (13082, 1308, N'Internal / External / QHSE Audit', N''),
    (13083, 1308, N'Asset Tagging / Counting', N''),
    (13084, 1308, N'Others',                   N'')
) AS v(SubCategoryId, CategoryId, Name, Description)
WHERE NOT EXISTS (
    SELECT 1 FROM dbo.SubCategoryDefinition s WHERE s.SUBCATEGORYID = v.SubCategoryId
);
GO


-- ─── 11. Seed: ItemDefinition (leaves with SLA) ─────────────────────────────
-- Item IDs follow 1nnnnn so they're sub-cat-prefixed and easy to read in
-- queries. For sub-cats with no real item variation (most of the source data),
-- we pad with one item that mirrors the sub-cat name — keeps the cascade
-- working and gives Finance one row per leaf to tune SLA / assignment against.
-- AR items are the actual flat task list from the AR spreadsheet.
INSERT INTO dbo.ItemDefinition (ITEMID, SUBCATEGORYID, NAME, DESCRIPTION, ISDELETED, SlaText, ResolutionDays, ResolutionHours)
SELECT v.ItemId, v.SubCategoryId, v.Name, NULL, 0, v.SlaText, v.Days, v.Hours
FROM (VALUES
    -- AP - Invoice Booking items (real variation from BU-Task-Staff)
    (100111, 10011, N'PO Based',                N'3Days', 3, 0),
    (100112, 10011, N'Contract',                N'3Days', 3, 0),
    (100113, 10011, N'Non-PO Based - Regular',  N'3Days', 3, 0),
    (100114, 10011, N'Special Documents / Cases', N'3Days', 3, 0),
    (100121, 10012, N'Utilities Invoice',       N'3Days', 3, 0),
    (100131, 10013, N'Internal Memo',           N'3Days', 3, 0),
    (100141, 10014, N'Insurance Invoice',       N'3Days', 3, 0),
    (100151, 10015, N'Intercompany Invoice',    N'3Days', 3, 0),
    (100161, 10016, N'Other Invoice',           N'3Days', 3, 0),
    -- AP - Reconciliation
    (100211, 10021, N'Supplier Reconciliation', N'3Days', 3, 0),
    -- AP - Payments items
    (100311, 10031, N'Vendor Payments',         N'3Days', 3, 0),
    (100321, 10032, N'Supplier Advances',       N'3Days', 3, 0),
    (100331, 10033, N'Subcontractor Payment',   N'3Days', 3, 0),
    (100341, 10034, N'Final Settlement',        N'1Day',  1, 0),
    (100342, 10034, N'Salary Run',              N'1Day',  1, 0),
    (100351, 10035, N'Internal Memo Payment',   N'3Days', 3, 0),
    (100361, 10036, N'Refund',                  N'3Days', 3, 0),
    (100371, 10037, N'Related Party Payment',   N'3Days', 3, 0),
    (100381, 10038, N'Utility Payment',         N'3Days', 3, 0),
    (100391, 10039, N'Salary Funds Exceptional',N'3Days', 3, 0),
    (100401, 10040, N'AP-AR Netting',           N'3Days', 3, 0),
    (100411, 10041, N'Other Payment',           N'3Days', 3, 0),
    -- AP - Petty Cash
    (100421, 10042, N'ER Booking',              N'3Days', 3, 0),
    (100431, 10043, N'Reimbursement',           N'3Days', 3, 0),
    -- AP - Reports
    (100511, 10051, N'Monthly Reports',         N'3Days', 3, 0),
    (100521, 10052, N'Other Reports',           N'3Days', 3, 0),
    -- AP - Others
    (100611, 10061, N'Queries',                 N'3Days', 3, 0),
    (100621, 10062, N'Follow ups',              N'3Days', 3, 0),
    (100631, 10063, N'Others',                  N'3Days', 3, 0),
    -- AP - Vendor Management
    (100711, 10071, N'Vendor Creation (Employees)', N'1Day', 1, 0),
    -- AR items (from AR Tickets.xlsx; no SLA in source — left null)
    (110111, 11011, N'Allocating and Clearing', NULL, NULL, NULL),
    (110112, 11011, N'Collection',              NULL, NULL, NULL),
    (110113, 11011, N'Customer Refunds',        NULL, NULL, NULL),
    (110114, 11011, N'Finance Confirmation',    NULL, NULL, NULL),
    (110115, 11011, N'Issuing Credit Notes',    NULL, NULL, NULL),
    (110116, 11011, N'Mortgage Upload / Release', NULL, NULL, NULL),
    (110117, 11011, N'Payment Calculation',     NULL, NULL, NULL),
    (110118, 11011, N'Reconciling',             NULL, NULL, NULL),
    (110119, 11011, N'Reporting',               NULL, NULL, NULL),
    (110120, 11011, N'Statement of Account (SOA)', NULL, NULL, NULL),
    (110121, 11011, N'Transferring Customer Balance / JV', NULL, NULL, NULL),
    (110122, 11011, N'Invoicing',               NULL, NULL, NULL),
    (110123, 11011, N'Closing AR Period',       NULL, NULL, NULL),
    (110124, 11011, N'Customer Creation',       NULL, NULL, NULL),
    (110125, 11011, N'Back Charging',           NULL, NULL, NULL),
    (110126, 11011, N'NOQODI top up',           NULL, NULL, NULL),
    (110127, 11011, N'Reviewing / Approving / Confirming', NULL, NULL, NULL),
    (110128, 11011, N'Tenancy Termination',     NULL, NULL, NULL),
    (110129, 11011, N'Staff Recovery',          NULL, NULL, NULL),
    (110130, 11011, N'Queries and Clarifications', NULL, NULL, NULL),
    -- BRS - Bank Reconciliation (SLA "After Period Close" — left as text, days null)
    (120111, 12011, N'Bank Reconciliation',     N'After Period Close', NULL, NULL),
    (120121, 12012, N'BRS Control Sheet',       N'After Period Close', NULL, NULL),
    (120131, 12013, N'BRS Ageing',              N'After Period Close', NULL, NULL),
    -- BRS - Postings
    (120211, 12021, N'Bank Charges Posting',    N'3Days', 3, 0),
    (120221, 12022, N'LC / LG Charges Posting', N'3Days', 3, 0),
    (120231, 12023, N'Auto Debit Credit Cards', N'3Days', 3, 0),
    (120241, 12024, N'Auto Debit Utilities',    N'3Days', 3, 0),
    (120251, 12025, N'Intercompany Transfer',   N'3Days', 3, 0),
    (120261, 12026, N'Bank Transfer Posting',   N'3Days', 3, 0),
    (120271, 12027, N'Interest Posting',        N'3Days', 3, 0),
    (120281, 12028, N'Other Posting',           N'3Days', 3, 0),
    -- BRS - Others
    (120311, 12031, N'Queries',                 N'2Days', 2, 0),
    (120321, 12032, N'Others',                  N'2Days', 2, 0),
    -- FA items (one per sub-cat for cascade demo)
    (130111, 13011, N'Asset Capitalisation',    N'2Days', 2, 0),
    (130211, 13021, N'Asset Creation',          N'2Days', 2, 0),
    (130311, 13031, N'Disposal / Retirement',   N'3Days', 3, 0),
    (130321, 13032, N'Scrap / Customer Sale',   N'3Days', 3, 0),
    (130331, 13033, N'Disposal towards Inventory', N'3Days', 3, 0),
    (130341, 13034, N'Write off',               N'3Days', 3, 0),
    (130411, 13041, N'Budget Confirmation',     N'3Days', 3, 0),
    (130511, 13051, N'FA GL Postings',          N'3Days', 3, 0),
    (130611, 13061, N'NBV for few Vehicle',     N'1Day',  1, 0),
    (130621, 13062, N'NBV for Bulk Vehicle',    N'3Days', 3, 0),
    (130711, 13071, N'FAR / Fixed Asset Register', N'3Days', 3, 0),
    (130721, 13072, N'TB vs FAR Recon',         N'3Days', 3, 0),
    (130731, 13073, N'Fixed Asset Schedule',    N'3Days', 3, 0),
    (130741, 13074, N'BDP Report',              N'3Days', 3, 0),
    (130751, 13075, N'FA Insurance Data Report',N'3Days', 3, 0),
    (130811, 13081, N'Rectification / Correction', N'3Days', 3, 0),
    (130821, 13082, N'Audit Requirement',       N'3Days', 3, 0),
    (130831, 13083, N'Asset Tagging / Counting',N'3Days', 3, 0),
    (130841, 13084, N'Others',                  N'3Days', 3, 0)
) AS v(ItemId, SubCategoryId, Name, SlaText, Days, Hours)
WHERE NOT EXISTS (
    SELECT 1 FROM dbo.ItemDefinition i WHERE i.ITEMID = v.ItemId
);
GO


-- ─── 12. Sanity checks ──────────────────────────────────────────────────────
SELECT COUNT(*) AS BusinessUnitCount        FROM dbo.BusinessUnitDefinition WHERE IsActive = 1;
SELECT COUNT(*) AS FinanceCategoryCount     FROM dbo.CategoryDefinition     WHERE CATEGORYID >= 1000 AND (ISDELETED = 0 OR ISDELETED IS NULL);
SELECT COUNT(*) AS FinanceSubCategoryCount  FROM dbo.SubCategoryDefinition  WHERE SUBCATEGORYID >= 10000 AND (ISDELETED = 0 OR ISDELETED IS NULL);
SELECT COUNT(*) AS FinanceItemCount         FROM dbo.ItemDefinition         WHERE ITEMID >= 100000 AND (ISDELETED = 0 OR ISDELETED IS NULL);

-- Live invocation of the new endpoints' SPs:
EXEC dbo.usp_BusinessUnit_List;
EXEC dbo.usp_Item_ListBySubCategory @SubCategoryId = 10011;  -- AP - Invoice Booking → Regular Supplier Invoice
EXEC dbo.usp_Item_GetById            @ItemId = 100111;        -- PO Based
GO
