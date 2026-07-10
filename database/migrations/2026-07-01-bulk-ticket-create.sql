/* =============================================================================
   2026-07-01  Bulk ticket create — row resolver + flat allowed-values reference
   -----------------------------------------------------------------------------
   usp_Finance_BulkTicket_Resolve : validates one CSV row (names) and resolves it
     to BusinessUnitId + SectionId + FinanceTaxonomyId + RequesterId, or returns a
     precise Reason string for the error.csv. NULL Reason => row is valid.
   usp_Finance_Taxonomy_Flat      : every active (BU, Section, Category, SubCat,
     Item) combination — powers the downloadable "allowed values" reference.
   ============================================================================= */
CREATE OR ALTER PROCEDURE dbo.usp_Finance_BulkTicket_Resolve
    @BUCode         NVARCHAR(50),
    @SectionCode    NVARCHAR(50),
    @MainCat        NVARCHAR(200),
    @SubCat         NVARCHAR(200),
    @Item           NVARCHAR(200),
    @RequesterEmail NVARCHAR(200) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET @BUCode = LTRIM(RTRIM(@BUCode));  SET @SectionCode = LTRIM(RTRIM(@SectionCode));
    SET @MainCat = LTRIM(RTRIM(@MainCat)); SET @SubCat = LTRIM(RTRIM(@SubCat)); SET @Item = LTRIM(RTRIM(@Item));
    SET @RequesterEmail = NULLIF(LTRIM(RTRIM(@RequesterEmail)), '');

    DECLARE @BUId BIGINT, @SectionId INT, @TaxId BIGINT, @ReqId BIGINT, @Reason NVARCHAR(400) = NULL;

    SELECT @BUId = BusinessUnitId FROM dbo.BusinessUnitDefinition WHERE BUCode = @BUCode AND IsActive = 1;
    SELECT @SectionId = SectionId FROM dbo.Finance_Section WHERE Code = @SectionCode;

    IF @BUId IS NULL
        SET @Reason = 'Unknown Business Unit: ''' + ISNULL(@BUCode, '') + '''';
    ELSE IF @SectionId IS NULL
        SET @Reason = 'Unknown Section (use AP / AR / BRS / FA): ''' + ISNULL(@SectionCode, '') + '''';
    ELSE
    BEGIN
        SELECT TOP 1 @TaxId = TaxonomyId
        FROM dbo.Finance_Taxonomy
        WHERE SectionId = @SectionId
          AND (BusinessUnitId = @BUId OR BusinessUnitId IS NULL)
          AND MainCatName = @MainCat AND SubCatName = @SubCat AND ItemName = @Item AND IsActive = 1
        ORDER BY CASE WHEN BusinessUnitId = @BUId THEN 0 ELSE 1 END;

        IF @TaxId IS NULL
            SET @Reason = 'No matching Category/Sub-Category/Item for ' + @SectionCode + ' + ' + @BUCode
                          + ' (Category=''' + ISNULL(@MainCat,'') + ''', Sub-Category=''' + ISNULL(@SubCat,'') + ''', Item=''' + ISNULL(@Item,'') + ''')';
    END

    -- Requester: only when a value is supplied (blank => caller uses the uploader as requester)
    IF @Reason IS NULL AND @RequesterEmail IS NOT NULL
    BEGIN
        SELECT TOP 1 @ReqId = RequesterId FROM dbo.Requester WHERE Email_Address = @RequesterEmail ORDER BY RequesterId;
        IF @ReqId IS NULL
            SET @Reason = 'Requester email not found: ''' + @RequesterEmail + '''';
    END

    SELECT @BUId AS BusinessUnitId, @SectionId AS SectionId, @TaxId AS FinanceTaxonomyId, @ReqId AS RequesterId, @Reason AS Reason;
END
GO

-- Default requester for the uploading user (used for CSV rows with no RequesterEmail).
-- Mirrors single-create: their Requester row (by email) if any, else their UserId.
CREATE OR ALTER PROCEDURE dbo.usp_Finance_DefaultRequesterForUser @UserId BIGINT AS
BEGIN
    SET NOCOUNT ON;
    SELECT COALESCE(
        (SELECT TOP 1 r.RequesterId FROM dbo.Requester r JOIN dbo.Users u ON u.Email = r.Email_Address WHERE u.UserId = @UserId ORDER BY r.RequesterId),
        @UserId) AS RequesterId;
END
GO

CREATE OR ALTER PROCEDURE dbo.usp_Finance_Taxonomy_Flat AS
BEGIN
    SET NOCOUNT ON;
    SELECT
        ISNULL(bu.BUCode, '(any BU)') AS BusinessUnit,
        s.Code       AS Section,
        t.MainCatName AS Category,
        t.SubCatName  AS SubCategory,
        t.ItemName    AS Item
    FROM dbo.Finance_Taxonomy t
    JOIN dbo.Finance_Section s ON s.SectionId = t.SectionId
    LEFT JOIN dbo.BusinessUnitDefinition bu ON bu.BusinessUnitId = t.BusinessUnitId
    WHERE t.IsActive = 1
    ORDER BY s.SectionId, ISNULL(bu.BUCode, 'zzz'), t.MainCatName, t.SubCatName, t.ItemName;
END
GO
