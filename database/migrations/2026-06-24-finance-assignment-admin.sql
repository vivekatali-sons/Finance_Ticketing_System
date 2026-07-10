-- ============================================================================
-- Admin config for the REAL (BU-based) assignment model, one matrix:
--   * AP/AR: per-BU taxonomy nodes  -> edit a node override (TaxonomyId).
--   * BRS/FA: BU-agnostic items assigned per-(Section,BU) -> edit the BU owner.
--   usp_Finance_AssignmentMatrix_List unions both; each row carries EditScope
--   ('node' | 'bu') + the keys the UI posts back with. Source = node|bu|none.
--   usp_Finance_TaxonomyOverride_Set: upsert/clear a node assignee+backup.
--   usp_Finance_SectionBuAssignee_Set: upsert/clear a (Section,BU) owner+backup.
-- SP-only. Idempotent. SectionId 1=AP 2=AR 3=BRS 4=FA.
-- ============================================================================

CREATE OR ALTER PROCEDURE dbo.usp_Finance_AssignmentMatrix_List
    @SectionId      INT           = NULL,
    @BusinessUnitId BIGINT        = NULL,
    @Search         NVARCHAR(200) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    ;WITH matrix AS (
        -- Per-BU taxonomy nodes (AP, AR): override -> that BU's default.
        SELECT
            CAST(N'node' AS NVARCHAR(10)) AS EditScope,
            t.TaxonomyId,
            t.SectionId, t.BusinessUnitId,
            t.MainCatName, t.SubCatName, t.ItemName,
            CAST(COALESCE(o.AssigneeUserId, sba.PrimaryUserId) AS INT) AS PrimaryUserId,
            CAST(COALESCE(o.BackupUserId,  sba.BackupUserId)  AS INT) AS BackupUserId,
            CASE WHEN o.AssigneeUserId IS NOT NULL THEN N'node'
                 WHEN sba.PrimaryUserId IS NOT NULL THEN N'bu' ELSE N'none' END AS Source
        FROM dbo.Finance_Taxonomy t
        LEFT JOIN dbo.Finance_TaxonomyOverrideAssignee o ON o.TaxonomyId = t.TaxonomyId AND o.IsActive = 1
        LEFT JOIN dbo.Finance_SectionBuAssignee sba ON sba.SectionId = t.SectionId AND sba.BusinessUnitId = t.BusinessUnitId AND sba.IsActive = 1
        WHERE t.IsActive = 1 AND t.BusinessUnitId IS NOT NULL

        UNION ALL

        -- BU-agnostic sections (BRS, FA): one row per (Section, BU) owner.
        SELECT
            CAST(N'bu' AS NVARCHAR(10)) AS EditScope,
            CAST(NULL AS BIGINT) AS TaxonomyId,
            sec.SectionId, b2.BusinessUnitId,
            N'All items' AS MainCatName, CAST(NULL AS NVARCHAR(200)) AS SubCatName, CAST(NULL AS NVARCHAR(200)) AS ItemName,
            CAST(sba.PrimaryUserId AS INT) AS PrimaryUserId,
            CAST(sba.BackupUserId  AS INT) AS BackupUserId,
            CASE WHEN sba.PrimaryUserId IS NOT NULL THEN N'bu' ELSE N'none' END AS Source
        FROM (VALUES (3), (4)) sec(SectionId)
        CROSS JOIN dbo.BusinessUnitDefinition b2
        LEFT JOIN dbo.Finance_SectionBuAssignee sba ON sba.SectionId = sec.SectionId AND sba.BusinessUnitId = b2.BusinessUnitId AND sba.IsActive = 1
        WHERE b2.IsActive = 1
          AND EXISTS (SELECT 1 FROM dbo.Finance_Taxonomy t WHERE t.SectionId = sec.SectionId AND t.IsActive = 1)
    )
    SELECT
        m.EditScope, m.TaxonomyId, m.SectionId,
        CASE m.SectionId WHEN 1 THEN N'AP' WHEN 2 THEN N'AR' WHEN 3 THEN N'BRS' WHEN 4 THEN N'FA'
             ELSE CAST(m.SectionId AS NVARCHAR(10)) END AS SectionCode,
        m.BusinessUnitId, b.BUCode, b.BusinessUnitName,
        m.MainCatName, m.SubCatName, m.ItemName,
        m.PrimaryUserId, up.FullName AS PrimaryName,
        m.BackupUserId,  ub.FullName AS BackupName,
        m.Source
    FROM matrix m
    LEFT JOIN dbo.BusinessUnitDefinition b ON b.BusinessUnitId = m.BusinessUnitId
    LEFT JOIN dbo.Users up ON up.UserId = m.PrimaryUserId
    LEFT JOIN dbo.Users ub ON ub.UserId = m.BackupUserId
    WHERE (@SectionId IS NULL OR m.SectionId = @SectionId)
      AND (@BusinessUnitId IS NULL OR m.BusinessUnitId = @BusinessUnitId)
      AND (@Search IS NULL OR @Search = N'' OR
           m.MainCatName LIKE N'%' + @Search + N'%' OR
           m.SubCatName  LIKE N'%' + @Search + N'%' OR
           m.ItemName    LIKE N'%' + @Search + N'%' OR
           b.BUCode      LIKE N'%' + @Search + N'%' OR
           up.FullName   LIKE N'%' + @Search + N'%')
    ORDER BY m.SectionId, b.BUCode, m.MainCatName, m.SubCatName, m.ItemName;
END
GO

-- Node-level assignee + backup (AP/AR). @AssigneeUserId NULL => clear (falls back to BU default).
CREATE OR ALTER PROCEDURE dbo.usp_Finance_TaxonomyOverride_Set
    @TaxonomyId     BIGINT,
    @AssigneeUserId BIGINT = NULL,
    @BackupUserId   BIGINT = NULL
AS
BEGIN
    SET NOCOUNT ON;
    IF @AssigneeUserId IS NULL
    BEGIN
        UPDATE dbo.Finance_TaxonomyOverrideAssignee SET IsActive = 0 WHERE TaxonomyId = @TaxonomyId;
        RETURN;
    END
    IF EXISTS (SELECT 1 FROM dbo.Finance_TaxonomyOverrideAssignee WHERE TaxonomyId = @TaxonomyId)
        UPDATE dbo.Finance_TaxonomyOverrideAssignee
           SET AssigneeUserId = @AssigneeUserId, BackupUserId = @BackupUserId, IsActive = 1
         WHERE TaxonomyId = @TaxonomyId;
    ELSE
        INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId, AssigneeUserId, BackupUserId, IsActive)
        VALUES (@TaxonomyId, @AssigneeUserId, @BackupUserId, 1);
END
GO

-- BU owner + backup (BRS/FA, per Section+BU). @PrimaryUserId NULL => clear.
CREATE OR ALTER PROCEDURE dbo.usp_Finance_SectionBuAssignee_Set
    @SectionId      INT,
    @BusinessUnitId BIGINT,
    @PrimaryUserId  BIGINT = NULL,
    @BackupUserId   BIGINT = NULL
AS
BEGIN
    SET NOCOUNT ON;
    IF @PrimaryUserId IS NULL
    BEGIN
        UPDATE dbo.Finance_SectionBuAssignee SET IsActive = 0 WHERE SectionId = @SectionId AND BusinessUnitId = @BusinessUnitId;
        RETURN;
    END
    IF EXISTS (SELECT 1 FROM dbo.Finance_SectionBuAssignee WHERE SectionId = @SectionId AND BusinessUnitId = @BusinessUnitId)
        UPDATE dbo.Finance_SectionBuAssignee
           SET PrimaryUserId = @PrimaryUserId, BackupUserId = @BackupUserId, IsActive = 1
         WHERE SectionId = @SectionId AND BusinessUnitId = @BusinessUnitId;
    ELSE
        INSERT INTO dbo.Finance_SectionBuAssignee (SectionId, BusinessUnitId, PrimaryUserId, BackupUserId, IsActive)
        VALUES (@SectionId, @BusinessUnitId, @PrimaryUserId, @BackupUserId, 1);
END
GO
