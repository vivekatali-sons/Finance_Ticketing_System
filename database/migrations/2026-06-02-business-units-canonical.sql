-- ============================================================================
-- 2026-06-02  ·  Replace BU seed with the canonical 15-BU list
-- ============================================================================
-- The first migration (2026-06-02-finance-form-fields.sql) seeded 25 BUs taken
-- from the spreadsheet abbreviations (Al Maha, AMWAJ, ASCC, …). The canonical
-- list shown on the IT dashboard's "By Business Unit" view uses 15 full legal
-- names instead. We drop the old seed and replace it with the canonical list.
--
-- Safe to run any time: no WorkOrder rows reference these BU IDs yet (the
-- create-pipeline DB plumbing for BusinessUnitId is still ahead). If that
-- changes later, switch from DELETE to UPDATE BusinessUnitName by ID.
-- ============================================================================

SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
GO

-- Wipe the previous BU seed. Idempotent — re-running just clears + reseeds.
DELETE FROM dbo.BusinessUnitDefinition WHERE BusinessUnitId BETWEEN 1001 AND 1099;
GO

-- Canonical 15 from the dashboard's "By Business Unit" panel.
-- BUGroup left NULL — the A/B/C/D grouping from the AP spreadsheet is keyed
-- by the abbreviations, not these full names; Finance can fill the grouping
-- in the consolidated Thursday dataset.
INSERT INTO dbo.BusinessUnitDefinition (BusinessUnitId, BusinessUnitName, BUGroup, IsActive)
SELECT v.BusinessUnitId, v.BusinessUnitName, NULL, 1
FROM (VALUES
    (1001, N'Ali and Sons Holding LLC'),
    (1002, N'Ali and Sons Motors'),
    (1003, N'Ali and Sons Contracting'),
    (1004, N'Emarat Aloula Company'),
    (1005, N'Inter Emirates Motors'),
    (1006, N'Ali and Sons Marine Engineering Factory'),
    (1007, N'Ali and Sons Oil-Field Supplies and Services Company'),
    (1008, N'Eurostar Rent A Car'),
    (1009, N'Emarat Aloula Industries'),
    (1010, N'Ali and Sons Real Estate'),
    (1011, N'Ali and Sons Interiors'),
    (1012, N'ABK Investments LLC'),
    (1013, N'Gulf Star Motors'),
    (1014, N'Amwaj Jewellers'),
    (1015, N'Ali and Sons Capital Management')
) AS v(BusinessUnitId, BusinessUnitName)
WHERE NOT EXISTS (
    SELECT 1 FROM dbo.BusinessUnitDefinition b WHERE b.BusinessUnitId = v.BusinessUnitId
);
GO

-- Sanity check
SELECT COUNT(*) AS BusinessUnitCount FROM dbo.BusinessUnitDefinition WHERE IsActive = 1;
EXEC dbo.usp_BusinessUnit_List;
GO
