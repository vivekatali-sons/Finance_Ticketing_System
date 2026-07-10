-- ============================================================================
-- Approver configuration: Section default + per-node (category/item) override.
--   * Finance_TaxonomyApprover (new): per-node approver override.
--   * Finance_SectionApprover (existing): section default.
--   * Resolution (in usp_FinanceTask_Complete, patched separately): node -> section -> fallback.
-- SP-only. Idempotent. SectionId 1=AP 2=AR 3=BRS 4=FA.
-- ============================================================================

IF OBJECT_ID('dbo.Finance_TaxonomyApprover', 'U') IS NULL
    CREATE TABLE dbo.Finance_TaxonomyApprover (
        TaxonomyId     BIGINT NOT NULL CONSTRAINT PK_Finance_TaxonomyApprover PRIMARY KEY,
        ApproverUserId INT    NOT NULL,
        IsActive       BIT    NOT NULL CONSTRAINT DF_FinTaxApprover_Active DEFAULT (1)
    );
GO

-- Section defaults: always returns the 4 finance sections (left-joined to current config).
CREATE OR ALTER PROCEDURE dbo.usp_Finance_SectionApprover_List
AS
BEGIN
    SET NOCOUNT ON;
    SELECT s.SectionId, s.SectionCode, sa.ApproverUserId, u.FullName AS ApproverName, u.Email
    FROM (VALUES (1, N'AP'), (2, N'AR'), (3, N'BRS'), (4, N'FA')) s(SectionId, SectionCode)
    LEFT JOIN dbo.Finance_SectionApprover sa ON sa.SectionId = s.SectionId AND sa.IsActive = 1
    LEFT JOIN dbo.Users u ON u.UserId = sa.ApproverUserId
    ORDER BY s.SectionId;
END
GO

CREATE OR ALTER PROCEDURE dbo.usp_Finance_SectionApprover_Set
    @SectionId INT, @ApproverUserId INT = NULL
AS
BEGIN
    SET NOCOUNT ON;
    IF @ApproverUserId IS NULL
    BEGIN
        UPDATE dbo.Finance_SectionApprover SET IsActive = 0 WHERE SectionId = @SectionId;
        RETURN;
    END
    IF EXISTS (SELECT 1 FROM dbo.Finance_SectionApprover WHERE SectionId = @SectionId)
        UPDATE dbo.Finance_SectionApprover SET ApproverUserId = @ApproverUserId, IsActive = 1 WHERE SectionId = @SectionId;
    ELSE
        INSERT INTO dbo.Finance_SectionApprover (SectionId, ApproverUserId, IsActive) VALUES (@SectionId, @ApproverUserId, 1);
END
GO

-- Per-node approver override. @ApproverUserId NULL => clear (falls back to section default).
CREATE OR ALTER PROCEDURE dbo.usp_Finance_TaxonomyApprover_Set
    @TaxonomyId BIGINT, @ApproverUserId INT = NULL
AS
BEGIN
    SET NOCOUNT ON;
    IF @ApproverUserId IS NULL
    BEGIN
        UPDATE dbo.Finance_TaxonomyApprover SET IsActive = 0 WHERE TaxonomyId = @TaxonomyId;
        RETURN;
    END
    IF EXISTS (SELECT 1 FROM dbo.Finance_TaxonomyApprover WHERE TaxonomyId = @TaxonomyId)
        UPDATE dbo.Finance_TaxonomyApprover SET ApproverUserId = @ApproverUserId, IsActive = 1 WHERE TaxonomyId = @TaxonomyId;
    ELSE
        INSERT INTO dbo.Finance_TaxonomyApprover (TaxonomyId, ApproverUserId, IsActive) VALUES (@TaxonomyId, @ApproverUserId, 1);
END
GO

-- Per-node resolved approver (node override -> section default) + Source.
CREATE OR ALTER PROCEDURE dbo.usp_Finance_ApproverMatrix_List
    @SectionId      INT           = NULL,
    @BusinessUnitId BIGINT        = NULL,
    @Search         NVARCHAR(200) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SELECT
        t.TaxonomyId,
        t.SectionId,
        CASE t.SectionId WHEN 1 THEN N'AP' WHEN 2 THEN N'AR' WHEN 3 THEN N'BRS' WHEN 4 THEN N'FA'
             ELSE CAST(t.SectionId AS NVARCHAR(10)) END AS SectionCode,
        t.BusinessUnitId,
        b.BUCode,
        b.BusinessUnitName,
        t.MainCatName,
        t.SubCatName,
        t.ItemName,
        CAST(COALESCE(ta.ApproverUserId, sa.ApproverUserId) AS INT) AS ApproverUserId,
        ua.FullName AS ApproverName,
        CASE WHEN ta.ApproverUserId IS NOT NULL THEN N'node'
             WHEN sa.ApproverUserId IS NOT NULL THEN N'section' ELSE N'none' END AS Source,
        CAST(CASE WHEN ta.ApproverUserId IS NOT NULL THEN 1 ELSE 0 END AS BIT) AS HasNodeOverride
    FROM dbo.Finance_Taxonomy t
    LEFT JOIN dbo.BusinessUnitDefinition b   ON b.BusinessUnitId = t.BusinessUnitId
    LEFT JOIN dbo.Finance_TaxonomyApprover ta ON ta.TaxonomyId = t.TaxonomyId AND ta.IsActive = 1
    LEFT JOIN dbo.Finance_SectionApprover sa ON sa.SectionId = t.SectionId AND sa.IsActive = 1
    LEFT JOIN dbo.Users ua ON ua.UserId = COALESCE(ta.ApproverUserId, sa.ApproverUserId)
    WHERE t.IsActive = 1
      AND (@SectionId IS NULL OR t.SectionId = @SectionId)
      AND (@BusinessUnitId IS NULL OR t.BusinessUnitId = @BusinessUnitId)
      AND (@Search IS NULL OR @Search = N'' OR
           t.MainCatName LIKE N'%' + @Search + N'%' OR
           t.SubCatName  LIKE N'%' + @Search + N'%' OR
           t.ItemName    LIKE N'%' + @Search + N'%' OR
           b.BUCode      LIKE N'%' + @Search + N'%')
    ORDER BY t.SectionId, b.BUCode, t.MainCatName, t.SubCatName, t.ItemName;
END
GO
