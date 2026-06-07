-- ============================================================================
-- 2026-04-29  ·  Seed dbo.SiteDefinition (Entity dropdown on Create Ticket)
-- ============================================================================
-- The Entity dropdown on /tickets/create reads from /api/lookup/sites which
-- calls usp_Site_List against dbo.SiteDefinition. The table existed but was
-- empty in the dev DB, so the dropdown rendered no options.
--
-- Rows below mirror the master entity list from the LegalDesk production DB
-- (ASETIDB01.LegalDesk.dbo.SiteDefinition) so the two apps share the same
-- entity universe — same SITEIDs, same names, same ORDER_BY ordering.
-- IDENTITY_INSERT is toggled so the IDs match prod 1:1, which keeps tickets
-- portable between systems if/when records are ever moved.
-- ============================================================================

SET QUOTED_IDENTIFIER ON;
GO

SET IDENTITY_INSERT dbo.SiteDefinition ON;
GO

-- Idempotent: only insert IDs that aren't already present.
INSERT INTO dbo.SiteDefinition (SITEID, SITENAME, ORDER_BY, ISDELETED)
SELECT v.SITEID, v.SITENAME, v.ORDER_BY, 0
FROM (VALUES
    (1,  'ABKI',                          1),
    (2,  'Amwaj',                         2),
    (3,  'ASMEF',                         3),
    (4,  'ASRE',                          4),
    (6,  'Audi',                          6),
    (7,  'Corporate',                     8),
    (8,  'Eurostar',                      9),
    (9,  'FoodCo',                        10),
    (10, 'Interiors',                     11),
    (11, 'Maxrock Spectrum',              12),
    (12, 'MG',                            13),
    (13, 'Porsche',                       14),
    (14, 'Skoda',                         15),
    (15, 'Spectrum Light Block Factory',  16),
    (16, 'Volkswagen',                    17),
    (17, 'Contracting',                   7),
    (18, 'ASOS',                          18),
    (19, 'Motors',                        19),
    (20, 'Emarat Aloula',                 20),
    (21, 'ASOEM',                         21),
    (22, 'La Suite Hotel',                22)
) AS v(SITEID, SITENAME, ORDER_BY)
WHERE NOT EXISTS (SELECT 1 FROM dbo.SiteDefinition s WHERE s.SITEID = v.SITEID);
GO

SET IDENTITY_INSERT dbo.SiteDefinition OFF;
GO

-- Sanity check: verify the seed populated and usp_Site_List returns the rows
-- the API endpoint will serve to the Entity dropdown.
SELECT COUNT(*) AS SiteCount FROM dbo.SiteDefinition WHERE ISDELETED = 0 OR ISDELETED IS NULL;
EXEC dbo.usp_Site_List;
GO
