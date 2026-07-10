-- ============================================================================
-- AP keeps its round-robin POOL model (Finance_TaxonomyAssignee). The assignment
-- matrix now surfaces the pool members for pool-based nodes (AP) so they show +
-- can be edited as chips, while AR (override) and BRS/FA (BU owner) stay owner+backup.
--   * usp_Finance_AssignmentMatrix_List: adds EditScope='pool' + PoolMembers
--     ("uid:name|uid:name" ordered by SeqNo) for nodes with no override/owner.
--   * usp_Finance_TaxonomyAssignee_Add/Remove: add/remove a pool member (maps the
--     user -> technician by email so ticket round-robin keeps working).
-- SP-only. Idempotent.
-- ============================================================================

CREATE OR ALTER PROCEDURE dbo.usp_Finance_AssignmentMatrix_List
    @SectionId      INT           = NULL,
    @BusinessUnitId BIGINT        = NULL,
    @Search         NVARCHAR(200) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    ;WITH pool AS (
        SELECT ta.TaxonomyId,
               STRING_AGG(CAST(ta.AssigneeUserId AS NVARCHAR(20)) + N':' + ISNULL(ta.AssigneeName, N''), N'|')
                   WITHIN GROUP (ORDER BY ta.SeqNo) AS PoolMembers
        FROM dbo.Finance_TaxonomyAssignee ta
        WHERE ta.IsActive = 1 AND ta.AssigneeUserId IS NOT NULL
        GROUP BY ta.TaxonomyId
    ),
    matrix AS (
        -- Per-item nodes (AP/AR). AR uses an override; AP falls back to its pool.
        SELECT
            CASE WHEN o.AssigneeUserId IS NULL AND sba.PrimaryUserId IS NULL AND p.PoolMembers IS NOT NULL
                 THEN CAST(N'pool' AS NVARCHAR(10)) ELSE CAST(N'node' AS NVARCHAR(10)) END AS EditScope,
            t.TaxonomyId, t.SectionId, t.BusinessUnitId,
            t.MainCatName, t.SubCatName, t.ItemName,
            CAST(COALESCE(o.AssigneeUserId, sba.PrimaryUserId) AS INT) AS PrimaryUserId,
            CAST(COALESCE(o.BackupUserId,  sba.BackupUserId)  AS INT) AS BackupUserId,
            CASE WHEN o.AssigneeUserId IS NOT NULL THEN N'node'
                 WHEN sba.PrimaryUserId IS NOT NULL THEN N'bu'
                 WHEN p.PoolMembers IS NOT NULL THEN N'pool' ELSE N'none' END AS Source,
            p.PoolMembers
        FROM dbo.Finance_Taxonomy t
        LEFT JOIN dbo.Finance_TaxonomyOverrideAssignee o ON o.TaxonomyId = t.TaxonomyId AND o.IsActive = 1
        LEFT JOIN dbo.Finance_SectionBuAssignee sba ON sba.SectionId = t.SectionId AND sba.BusinessUnitId = t.BusinessUnitId AND sba.IsActive = 1
        LEFT JOIN pool p ON p.TaxonomyId = t.TaxonomyId
        WHERE t.IsActive = 1 AND t.BusinessUnitId IS NOT NULL

        UNION ALL

        -- BU-agnostic sections (BRS, FA): one row per (Section, BU) owner.
        SELECT
            CAST(N'bu' AS NVARCHAR(10)) AS EditScope,
            CAST(NULL AS BIGINT) AS TaxonomyId, sec.SectionId, b2.BusinessUnitId,
            N'All items' AS MainCatName, CAST(NULL AS NVARCHAR(200)) AS SubCatName, CAST(NULL AS NVARCHAR(200)) AS ItemName,
            CAST(sba.PrimaryUserId AS INT) AS PrimaryUserId, CAST(sba.BackupUserId AS INT) AS BackupUserId,
            CASE WHEN sba.PrimaryUserId IS NOT NULL THEN N'bu' ELSE N'none' END AS Source,
            CAST(NULL AS NVARCHAR(MAX)) AS PoolMembers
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
        m.Source, m.PoolMembers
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
           up.FullName   LIKE N'%' + @Search + N'%' OR
           m.PoolMembers LIKE N'%' + @Search + N'%')
    ORDER BY m.SectionId, b.BUCode, m.MainCatName, m.SubCatName, m.ItemName;
END
GO

-- Add a user to a node's round-robin pool (maps user -> technician by email).
CREATE OR ALTER PROCEDURE dbo.usp_Finance_TaxonomyAssignee_Add
    @TaxonomyId BIGINT, @UserId INT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Name NVARCHAR(200) = (SELECT FullName FROM dbo.Users WHERE UserId = @UserId);
    DECLARE @Email NVARCHAR(200) = (SELECT Email FROM dbo.Users WHERE UserId = @UserId);
    DECLARE @TechId BIGINT = (SELECT TOP 1 TECHNICIANID FROM dbo.Technicians
                              WHERE LOWER(Emp_EmailID) = LOWER(@Email) AND ISNULL(ISDELETED, 0) = 0);
    -- AP routing sets WorkOrder.TECHNICIANID from the pool, so the member must have a
    -- technician profile. Create a minimal one if they don't have it yet.
    IF @TechId IS NULL AND @Email IS NOT NULL AND LEN(@Email) > 3
    BEGIN
        INSERT INTO dbo.Technicians (Emp_EmailID, TECHNICIAN_NAME, user_type, ISDELETED, Add_user)
        VALUES (@Email, ISNULL(@Name, @Email), N'Support', 0, N'finance-config');
        SET @TechId = SCOPE_IDENTITY();
    END
    IF EXISTS (SELECT 1 FROM dbo.Finance_TaxonomyAssignee WHERE TaxonomyId = @TaxonomyId AND AssigneeUserId = @UserId)
        UPDATE dbo.Finance_TaxonomyAssignee
           SET IsActive = 1, AssigneeName = ISNULL(@Name, AssigneeName), TechnicianId = ISNULL(@TechId, TechnicianId)
         WHERE TaxonomyId = @TaxonomyId AND AssigneeUserId = @UserId;
    ELSE
    BEGIN
        DECLARE @Seq INT = ISNULL((SELECT MAX(SeqNo) FROM dbo.Finance_TaxonomyAssignee WHERE TaxonomyId = @TaxonomyId), 0) + 1;
        INSERT INTO dbo.Finance_TaxonomyAssignee (TaxonomyId, AssigneeName, SeqNo, TechnicianId, IsActive, AssigneeUserId)
        VALUES (@TaxonomyId, ISNULL(@Name, N''), @Seq, @TechId, 1, @UserId);
    END
END
GO

CREATE OR ALTER PROCEDURE dbo.usp_Finance_TaxonomyAssignee_Remove
    @TaxonomyId BIGINT, @UserId INT
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE dbo.Finance_TaxonomyAssignee SET IsActive = 0 WHERE TaxonomyId = @TaxonomyId AND AssigneeUserId = @UserId;
END
GO
