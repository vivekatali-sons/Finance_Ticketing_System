/*  2026-07-17 | DB-driven attachment file-type allow-list
    -----------------------------------------------------------------------------
    The accepted upload file types are now OWNED by the process team via data, not
    hardcoded in the API. Add / block / re-enable any extension on the fly with one
    stored-proc call | no redeploy. The API reads the active list (cached ~60s) and
    every upload surface (create ticket, add resolution, task completion, task
    approval, conversation reply) validates against this one list, so they stay
    consistent by construction.

    Control on the fly (examples):
        -- add a new type
        EXEC dbo.usp_Finance_AttachmentType_Set @Extension='dwg', @IsActive=1, @Category='CAD', @UpdatedBy='Ahmad';
        -- block an existing type
        EXEC dbo.usp_Finance_AttachmentType_Set @Extension='rar', @IsActive=0, @UpdatedBy='Ahmad';
        -- re-enable it
        EXEC dbo.usp_Finance_AttachmentType_Set @Extension='rar', @IsActive=1, @UpdatedBy='Ahmad';
        -- see everything (active + blocked)
        EXEC dbo.usp_Finance_AttachmentType_ListAll;
*/

------------------------------------------------------------------------------
-- 1. Table
------------------------------------------------------------------------------
IF OBJECT_ID('dbo.Finance_AttachmentType','U') IS NULL
BEGIN
    CREATE TABLE dbo.Finance_AttachmentType (
        Extension  NVARCHAR(20)  NOT NULL CONSTRAINT PK_Finance_AttachmentType PRIMARY KEY,  -- lowercase, no leading dot (e.g. 'pdf')
        IsActive   BIT           NOT NULL CONSTRAINT DF_FinAttType_IsActive DEFAULT(1),
        Category   NVARCHAR(40)  NULL,
        Note       NVARCHAR(200) NULL,
        SortOrder  INT           NOT NULL CONSTRAINT DF_FinAttType_Sort    DEFAULT(100),
        UpdatedOn  DATETIME2(0)  NOT NULL CONSTRAINT DF_FinAttType_Upd     DEFAULT(SYSUTCDATETIME()),
        UpdatedBy  NVARCHAR(120) NULL
    );
END
GO

------------------------------------------------------------------------------
-- 2. Seed: exactly the process-owner list, PLUS the image/office/archive types
--    the system already accepted, all active. INSERT-only so re-runs never undo a
--    later block/toggle. (svg + executables deliberately NOT seeded | add on the fly
--    if ever wanted.)
------------------------------------------------------------------------------
MERGE dbo.Finance_AttachmentType AS t
USING (VALUES
    -- Excel / spreadsheets
    ('xls','Spreadsheet',10), ('xlsx','Spreadsheet',10), ('csv','Spreadsheet',10), ('ods','Spreadsheet',10),
    -- Word / documents
    ('doc','Document',20), ('docx','Document',20), ('odt','Document',20), ('rtf','Document',20), ('txt','Document',20),
    -- PowerPoint
    ('ppt','Presentation',30), ('pptx','Presentation',30),
    -- PDF
    ('pdf','PDF',40),
    -- Images (existing extras kept active; jpg/jpeg/png explicitly requested)
    ('jpg','Image',50), ('jpeg','Image',50), ('png','Image',50), ('gif','Image',50), ('bmp','Image',50),
    ('webp','Image',50), ('tif','Image',50), ('tiff','Image',50), ('heic','Image',50), ('heif','Image',50),
    -- Archives
    ('zip','Archive',60), ('rar','Archive',60), ('7z','Archive',60),
    -- Email
    ('eml','Email',70), ('msg','Email',70)
) AS s(Extension, Category, SortOrder)
   ON t.Extension = s.Extension
WHEN NOT MATCHED THEN
    INSERT (Extension, IsActive, Category, SortOrder, UpdatedBy)
    VALUES (s.Extension, 1, s.Category, s.SortOrder, 'seed 2026-07-17');
GO

------------------------------------------------------------------------------
-- 3. SPs
------------------------------------------------------------------------------
-- Active list the API reads to build its allow-set.
CREATE OR ALTER PROCEDURE dbo.usp_Finance_AttachmentType_List
AS
BEGIN
    SET NOCOUNT ON;
    SELECT Extension
    FROM dbo.Finance_AttachmentType
    WHERE IsActive = 1
    ORDER BY SortOrder, Extension;
END
GO

-- Full list (active + blocked) for admin / audit visibility.
CREATE OR ALTER PROCEDURE dbo.usp_Finance_AttachmentType_ListAll
AS
BEGIN
    SET NOCOUNT ON;
    SELECT Extension, IsActive, Category, Note, SortOrder, UpdatedOn, UpdatedBy
    FROM dbo.Finance_AttachmentType
    ORDER BY SortOrder, Extension;
END
GO

-- Add / block / re-enable one type. Normalizes the extension (lowercase, strips a
-- leading dot). Returns the resulting active-or-blocked full list.
CREATE OR ALTER PROCEDURE dbo.usp_Finance_AttachmentType_Set
    @Extension NVARCHAR(20),
    @IsActive  BIT,
    @Category  NVARCHAR(40)  = NULL,
    @Note      NVARCHAR(200) = NULL,
    @UpdatedBy NVARCHAR(120) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET @Extension = LOWER(LTRIM(RTRIM(@Extension)));
    IF LEFT(@Extension, 1) = '.' SET @Extension = SUBSTRING(@Extension, 2, LEN(@Extension));
    IF @Extension IS NULL OR @Extension = ''
    BEGIN
        RAISERROR('Extension is required.', 16, 1);
        RETURN;
    END

    MERGE dbo.Finance_AttachmentType AS t
    USING (SELECT @Extension AS Extension) AS s
       ON t.Extension = s.Extension
    WHEN MATCHED THEN UPDATE SET
        IsActive  = @IsActive,
        Category  = COALESCE(@Category, t.Category),
        Note      = COALESCE(@Note, t.Note),
        UpdatedOn = SYSUTCDATETIME(),
        UpdatedBy = @UpdatedBy
    WHEN NOT MATCHED THEN
        INSERT (Extension, IsActive, Category, Note, SortOrder, UpdatedBy)
        VALUES (@Extension, @IsActive, @Category, @Note, 100, @UpdatedBy);

    SELECT Extension, IsActive, Category, Note
    FROM dbo.Finance_AttachmentType
    ORDER BY SortOrder, Extension;
END
GO
