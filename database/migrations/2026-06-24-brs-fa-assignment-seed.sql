-- ============================================================================
-- Item 4 (CORRECTED) — BU-aware BRS / FA assignment per the 23-June docs.
--
-- The earlier approach (flat round-robin of the section team on every taxonomy
-- node) was WRONG: the docs assign by Business Unit (each BU has a designated
-- Owner/Staff + a Back Up used only when the owner is on leave), and FA has
-- category-level overrides plus a section Reviewer (approver). The taxonomy nodes
-- are BU-agnostic and the three round-robin SPs are BU-blind, so this adds a
-- BU-aware resolver and wires it into ticket + task creation (resolver first,
-- falling back to the existing round-robin → AP/AR and any unmapped BU behave
-- exactly as before; only BRS/FA with a mapping changes).
--
-- Rules captured:
--   BRS  Owner(primary)/BackUp per BU                (Form sheet)
--   FA   Staff(primary)/Backup per BU                (Staff Allocation sheet)
--   FA   Reviewer = Ameer Ahamed → FA task approver  (Finance_SectionApprover)
--   FA   category overrides → Ameer for ALL BUs:     F.1 F.2 F.3 G.1 G.2 G.4
--   Backup used only when the primary is inactive OR on leave (Users.IsOnLeave).
--
-- Self-resolving: users by email, BUs by BUCode, sections by code, override nodes
-- by SubCatCode — all at apply time. Prints diagnostics incl. UNMATCHED BU codes.
-- Idempotent. *** Validate on V2 before applying to prod (core create path). ***
-- ============================================================================
SET NOCOUNT ON;

-- ── 0. Availability flag (drives primary→backup fallback) ───────────────────
IF COL_LENGTH('dbo.Users', 'IsOnLeave') IS NULL
    ALTER TABLE dbo.Users ADD IsOnLeave BIT NOT NULL CONSTRAINT DF_Users_IsOnLeave DEFAULT (0);
GO

CREATE OR ALTER PROCEDURE dbo.usp_User_ToggleOnLeave
    @UserId BIGINT, @IsOnLeave BIT
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE dbo.Users SET IsOnLeave = @IsOnLeave WHERE UserId = @UserId;
    SELECT @@ROWCOUNT AS RowsAffected;
END
GO

-- ── 1. Mapping tables ───────────────────────────────────────────────────────
IF OBJECT_ID('dbo.Finance_SectionBuAssignee', 'U') IS NULL
    CREATE TABLE dbo.Finance_SectionBuAssignee (
        SectionId      INT    NOT NULL,
        BusinessUnitId BIGINT NOT NULL,
        PrimaryUserId  BIGINT NOT NULL,
        BackupUserId   BIGINT NULL,
        IsActive       BIT    NOT NULL CONSTRAINT DF_FSBA_Active DEFAULT (1),
        CONSTRAINT PK_Finance_SectionBuAssignee PRIMARY KEY (SectionId, BusinessUnitId)
    );
GO

IF OBJECT_ID('dbo.Finance_TaxonomyOverrideAssignee', 'U') IS NULL
    CREATE TABLE dbo.Finance_TaxonomyOverrideAssignee (
        TaxonomyId     BIGINT NOT NULL CONSTRAINT PK_Finance_TaxOverride PRIMARY KEY,
        AssigneeUserId BIGINT NOT NULL,
        IsActive       BIT    NOT NULL CONSTRAINT DF_FTOA_Active DEFAULT (1)
    );
GO

-- ── 2. Resolver: (TaxonomyId, BU) → user, honouring overrides + leave fallback ─
CREATE OR ALTER PROCEDURE dbo.usp_Finance_ResolveAssignee
    @TaxonomyId     BIGINT,
    @BusinessUnitId BIGINT,
    @UserId         BIGINT OUTPUT,
    @Name           NVARCHAR(200) OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET @UserId = NULL; SET @Name = NULL;
    IF @TaxonomyId IS NULL RETURN;

    DECLARE @SectionId INT;
    SELECT @SectionId = SectionId FROM dbo.Finance_Taxonomy WHERE TaxonomyId = @TaxonomyId;
    IF @SectionId IS NULL RETURN;

    -- (a) Node-level override wins (e.g. FA Reports/Others → Ameer, all BUs).
    SELECT @UserId = o.AssigneeUserId
    FROM dbo.Finance_TaxonomyOverrideAssignee o
    WHERE o.TaxonomyId = @TaxonomyId AND o.IsActive = 1;

    -- (b) BU-based primary, backup only if primary inactive/on leave.
    IF @UserId IS NULL AND @BusinessUnitId IS NOT NULL
    BEGIN
        DECLARE @Primary BIGINT, @Backup BIGINT;
        SELECT @Primary = PrimaryUserId, @Backup = BackupUserId
        FROM dbo.Finance_SectionBuAssignee
        WHERE SectionId = @SectionId AND BusinessUnitId = @BusinessUnitId AND IsActive = 1;

        IF @Primary IS NOT NULL
        BEGIN
            IF EXISTS (SELECT 1 FROM dbo.Users WHERE UserId = @Primary AND IsActive = 1 AND ISNULL(IsOnLeave, 0) = 0)
                SET @UserId = @Primary;
            ELSE IF @Backup IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.Users WHERE UserId = @Backup AND IsActive = 1 AND ISNULL(IsOnLeave, 0) = 0)
                SET @UserId = @Backup;
            ELSE
                SET @UserId = @Primary;   -- last resort: primary even if on leave
        END
    END

    IF @UserId IS NOT NULL
        SET @Name = (SELECT FullName FROM dbo.Users WHERE UserId = @UserId);
END
GO

-- ── 3. Seed the BU mapping (resolve section/BU/users at apply time) ──────────
DECLARE @Map TABLE (SectionCode NVARCHAR(10), BUCode NVARCHAR(30), PrimaryEmail NVARCHAR(320), BackupEmail NVARCHAR(320));
INSERT INTO @Map VALUES
 -- BRS: Owner / Back Up
 ('BRS','ASMD',   'fida.madambillath@ali-sons.com',  'joey.virtudazo@ali-sons.com'),
 ('BRS','IEMM',   'joey.virtudazo@ali-sons.com',     'fida.madambillath@ali-sons.com'),
 ('BRS','GSMD',   'joey.virtudazo@ali-sons.com',     'fida.madambillath@ali-sons.com'),
 ('BRS','ASRE',   'mohammed.alsharafi@ali-sons.com', 'joey.virtudazo@ali-sons.com'),
 ('BRS','AMWAJ',  'fida.madambillath@ali-sons.com',  'joey.virtudazo@ali-sons.com'),
 ('BRS','ASCI',   'fida.madambillath@ali-sons.com',  'joey.virtudazo@ali-sons.com'),
 ('BRS','ASCC',   'fida.madambillath@ali-sons.com',  'joey.virtudazo@ali-sons.com'),
 ('BRS','EAI',    'joey.virtudazo@ali-sons.com',     'fida.madambillath@ali-sons.com'),
 ('BRS','ASMEF',  'joey.virtudazo@ali-sons.com',     'fida.madambillath@ali-sons.com'),
 ('BRS','ROSETTI','joey.virtudazo@ali-sons.com',     'fida.madambillath@ali-sons.com'),
 ('BRS','EAC AUH','joey.virtudazo@ali-sons.com',     'fida.madambillath@ali-sons.com'),
 ('BRS','EAC DXB','joey.virtudazo@ali-sons.com',     'fida.madambillath@ali-sons.com'),
 ('BRS','AL MAHA','joey.virtudazo@ali-sons.com',     'fida.madambillath@ali-sons.com'),
 -- FA: Staff / Backup (most BUs → Prathap; ASMD/IEMM/GSMD/ASRE → Yashora)
 ('FA','ASCC','prathap.puvananathan@ali-sons.com','yashora.gamarallage@ali-sons.com'),
 ('FA','ASCI','prathap.puvananathan@ali-sons.com','yashora.gamarallage@ali-sons.com'),
 ('FA','EAC AUH','prathap.puvananathan@ali-sons.com','yashora.gamarallage@ali-sons.com'),  -- doc 'EAC' → V2 splits AUH/DXB
 ('FA','EAC DXB','prathap.puvananathan@ali-sons.com','yashora.gamarallage@ali-sons.com'),
 ('FA','EAI', 'prathap.puvananathan@ali-sons.com','yashora.gamarallage@ali-sons.com'),
 ('FA','ASMEF','prathap.puvananathan@ali-sons.com','yashora.gamarallage@ali-sons.com'),    -- doc 'ASMF' → V2 ASMEF
 ('FA','AMWAJ','prathap.puvananathan@ali-sons.com','yashora.gamarallage@ali-sons.com'),    -- doc 'AMWJ' → V2 AMWAJ
 ('FA','ASOS','prathap.puvananathan@ali-sons.com','yashora.gamarallage@ali-sons.com'),
 ('FA','ASOEM','prathap.puvananathan@ali-sons.com','yashora.gamarallage@ali-sons.com'),    -- doc 'AOEM' → V2 ASOEM
 ('FA','MHTD','prathap.puvananathan@ali-sons.com','yashora.gamarallage@ali-sons.com'),     -- no V2 BUCode match (flagged)
 ('FA','ASHO','prathap.puvananathan@ali-sons.com','yashora.gamarallage@ali-sons.com'),     -- placeholder BU (team to confirm vs ASH)
 ('FA','ASCM','prathap.puvananathan@ali-sons.com','yashora.gamarallage@ali-sons.com'),     -- no V2 BUCode match (flagged)
 ('FA','ASMD','yashora.gamarallage@ali-sons.com','prathap.puvananathan@ali-sons.com'),
 ('FA','IEMM','yashora.gamarallage@ali-sons.com','prathap.puvananathan@ali-sons.com'),
 ('FA','GSMD','yashora.gamarallage@ali-sons.com','prathap.puvananathan@ali-sons.com'),
 ('FA','ASRE','yashora.gamarallage@ali-sons.com','prathap.puvananathan@ali-sons.com');

-- Diagnostic: UNMATCHED doc BU codes (no BusinessUnitDefinition.BUCode) — reconcile these.
SELECT DISTINCT m.SectionCode, m.BUCode AS UnmatchedBUCode
FROM @Map m
WHERE NOT EXISTS (SELECT 1 FROM dbo.BusinessUnitDefinition b WHERE b.BUCode = m.BUCode);

-- Refresh BRS/FA rows (clean re-seed each run).
DELETE FROM dbo.Finance_SectionBuAssignee
WHERE SectionId IN (SELECT SectionId FROM dbo.Finance_Section WHERE Code IN ('BRS','FA'));

INSERT INTO dbo.Finance_SectionBuAssignee (SectionId, BusinessUnitId, PrimaryUserId, BackupUserId, IsActive)
SELECT s.SectionId, b.BusinessUnitId, up.UserId, ub.UserId, 1
FROM @Map m
JOIN dbo.Finance_Section s ON s.Code = m.SectionCode
JOIN dbo.BusinessUnitDefinition b ON b.BUCode = m.BUCode
JOIN dbo.Users up ON up.Email = m.PrimaryEmail
LEFT JOIN dbo.Users ub ON ub.Email = m.BackupEmail;

-- ── 4. FA category overrides → Ameer (all BUs) ──────────────────────────────
DECLARE @Ameer BIGINT = (SELECT TOP 1 UserId FROM dbo.Users WHERE Email = 'ameer.ahamed@ali-sons.com');
DECLARE @FA INT = (SELECT SectionId FROM dbo.Finance_Section WHERE Code = 'FA');

DELETE FROM dbo.Finance_TaxonomyOverrideAssignee
WHERE TaxonomyId IN (SELECT TaxonomyId FROM dbo.Finance_Taxonomy WHERE SectionId = @FA);

IF @Ameer IS NOT NULL AND @FA IS NOT NULL
    INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId, AssigneeUserId, IsActive)
    SELECT t.TaxonomyId, @Ameer, 1
    FROM dbo.Finance_Taxonomy t
    WHERE t.SectionId = @FA AND t.SubCatCode IN (N'F.1', N'F.2', N'F.3', N'G.1', N'G.2', N'G.4');

-- ── 5. FA Reviewer = Ameer → FA section approver ────────────────────────────
IF @Ameer IS NOT NULL AND @FA IS NOT NULL
BEGIN
    IF EXISTS (SELECT 1 FROM dbo.Finance_SectionApprover WHERE SectionId = @FA)
        UPDATE dbo.Finance_SectionApprover SET ApproverUserId = @Ameer, IsActive = 1 WHERE SectionId = @FA;
    ELSE
        INSERT INTO dbo.Finance_SectionApprover (SectionId, ApproverUserId, IsActive) VALUES (@FA, @Ameer, 1);
END

-- Coverage tally
SELECT s.Code AS Section, COUNT(*) AS MappedBUs,
       SUM(CASE WHEN a.BackupUserId IS NULL THEN 1 ELSE 0 END) AS MissingBackup
FROM dbo.Finance_SectionBuAssignee a
JOIN dbo.Finance_Section s ON s.SectionId = a.SectionId
GROUP BY s.Code;
SELECT COUNT(*) AS FaOverrideNodes FROM dbo.Finance_TaxonomyOverrideAssignee;
GO

-- ============================================================================
-- 6. Wire the resolver into the 3 assignment paths (resolver first; NULL → the
--    existing round-robin, so AP/AR and any unmapped BU are byte-identical to
--    today). Reproduced faithfully from the current SP definitions.
-- ============================================================================

-- 6a. Ticket assignment ------------------------------------------------------
CREATE OR ALTER PROCEDURE [dbo].[usp_WorkOrder_Create]
    @Title           NVARCHAR(500),
    @Description     NVARCHAR(MAX) = NULL,
    @RequesterId     BIGINT,
    @PriorityId      BIGINT        = NULL,
    @BusinessUnitId  BIGINT        = NULL,
    @CategoryId      BIGINT        = NULL,
    @SubCategoryId   BIGINT        = NULL,
    @ItemId          BIGINT        = NULL,
    @TechnicianId    BIGINT        = NULL,
    @SiteId          BIGINT        = NULL,
    @RequestTypeId   BIGINT        = NULL,
    @ModeId          BIGINT        = NULL,
    @CreatedBy       BIGINT        = NULL,
    @SectionId          INT        = NULL,
    @FinanceTaxonomyId  BIGINT     = NULL,
    @NewWorkOrderId  BIGINT        OUTPUT
AS
BEGIN
    SET NOCOUNT ON;

    IF @SectionId IS NULL OR @SectionId <= 0
    BEGIN
        RAISERROR('Section is required.', 16, 1);
        RETURN;
    END

    IF @PriorityId IS NULL SET @PriorityId = 3;

    DECLARE @SLAId BIGINT = NULL, @SLADays INT = 0, @SLAHours INT = 0;
    DECLARE @DueDate DATETIME = NULL, @Now DATETIME = GETDATE();

    IF @FinanceTaxonomyId IS NOT NULL
    BEGIN
        DECLARE @TaxSlaDays INT = NULL;
        SELECT @TaxSlaDays = SlaDays FROM dbo.Finance_Taxonomy WHERE TaxonomyId = @FinanceTaxonomyId;

        IF @TechnicianId IS NULL
        BEGIN
            DECLARE @nm NVARCHAR(200);
            -- BU-aware resolver first (BRS/FA per 23-June docs); NULL → round-robin.
            EXEC dbo.usp_Finance_ResolveAssignee
                @TaxonomyId = @FinanceTaxonomyId, @BusinessUnitId = @BusinessUnitId,
                @UserId = @TechnicianId OUTPUT, @Name = @nm OUTPUT;
            IF @TechnicianId IS NULL
                EXEC dbo.usp_Finance_Taxonomy_NextTechnician
                    @TaxonomyId = @FinanceTaxonomyId,
                    @TechnicianId = @TechnicianId OUTPUT,
                    @AssigneeName = @nm OUTPUT;
        END

        IF @TaxSlaDays IS NOT NULL AND @TaxSlaDays > 0
            EXEC dbo.usp_Finance_PreviewDueDate @SlaDays = @TaxSlaDays, @StartDate = @Now, @DueDate = @DueDate OUTPUT;
    END
    ELSE
    BEGIN
        IF @TechnicianId IS NULL AND @ItemId IS NOT NULL
            EXEC dbo.usp_FinanceAssignment_PickForItem @ItemId = @ItemId, @TechnicianId = @TechnicianId OUTPUT;

        IF @ItemId IS NOT NULL
            SELECT TOP 1 @SLAId = fs.FinanceSLAId, @SLADays = ISNULL(fs.ResolutionDays,0), @SLAHours = ISNULL(fs.ResolutionHours,0)
            FROM dbo.Finance_SLADefinition fs WHERE fs.ItemId = @ItemId AND fs.IsActive = 1;

        IF @SLAId IS NOT NULL AND (@SLADays > 0 OR @SLAHours > 0)
        BEGIN
            DECLARE @WH_Start TIME='09:00:00', @WH_End TIME='18:00:00';
            SELECT TOP 1 @WH_Start=ISNULL(StartTime,'09:00:00'), @WH_End=ISNULL(EndTime,'18:00:00') FROM dbo.WorkingHours;
            DECLARE @WorkMinsPerDay INT = DATEDIFF(MINUTE,@WH_Start,@WH_End);
            IF @WorkMinsPerDay <= 0 SET @WorkMinsPerDay = 540;
            DECLARE @TotalSLAMinutes INT = (@SLADays*@WorkMinsPerDay)+(@SLAHours*60);
            IF @TotalSLAMinutes > 0
                EXEC dbo.usp_CalculateDueDate @StartDate=@Now, @SLAMinutes=@TotalSLAMinutes, @DueDate=@DueDate OUTPUT;
        END
    END

    DECLARE @StatusId BIGINT = CASE WHEN @TechnicianId IS NULL THEN 301 ELSE 1 END;

    INSERT INTO dbo.WorkOrder (
        TITLE, DESCRIPTION, REQUESTERID, STATUSID, PRIORITYID,
        CATEGORYID, SUBCATEGORYID, BusinessUnitId, ItemId,
        TECHNICIANID, SITEID, REQUESTTYPEID, MODEID,
        SLAID, DUEBYTIME, CREATEDTIME, CREATEDBYID,
        SectionId, FinanceTaxonomyId
    )
    VALUES (
        @Title, @Description, @RequesterId, @StatusId, @PriorityId,
        @CategoryId, @SubCategoryId, @BusinessUnitId, @ItemId,
        @TechnicianId, @SiteId, @RequestTypeId, @ModeId,
        @SLAId, @DueDate, GETDATE(), @CreatedBy,
        @SectionId, @FinanceTaxonomyId
    );

    SET @NewWorkOrderId = SCOPE_IDENTITY();

    IF @TechnicianId IS NOT NULL AND @CategoryId IS NOT NULL
    BEGIN
        IF EXISTS (SELECT 1 FROM dbo.CategoryAssignmentTracker WHERE CategoryId=@CategoryId)
            UPDATE dbo.CategoryAssignmentTracker SET LastAssignedTechnicianId=@TechnicianId, LastAssignedDate=GETDATE() WHERE CategoryId=@CategoryId;
        ELSE
            INSERT INTO dbo.CategoryAssignmentTracker (CategoryId, LastAssignedTechnicianId, LastAssignedDate) VALUES (@CategoryId, @TechnicianId, GETDATE());
    END

    IF @FinanceTaxonomyId IS NOT NULL
    BEGIN
        BEGIN TRY
            DECLARE @creatorUid INT = TRY_CONVERT(INT, @CreatedBy);
            IF @creatorUid IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.Users WHERE UserId=@creatorUid AND ISNULL(IsActive,1)=1)
                SELECT TOP 1 @creatorUid = UserId FROM dbo.Users WHERE UserId IN (72,74) AND ISNULL(IsActive,1)=1 ORDER BY UserId;

            IF @creatorUid IS NOT NULL
            BEGIN
                DECLARE @mand TABLE (rn INT IDENTITY(1,1), pid INT);
                INSERT INTO @mand(pid)
                    SELECT pt.PredefinedTaskId
                    FROM dbo.Finance_PredefinedTask pt
                    WHERE pt.TaxonomyId = @FinanceTaxonomyId AND pt.IsMandatory = 1 AND pt.IsActive = 1
                      AND NOT EXISTS (SELECT 1 FROM dbo.Finance_TicketTasks tt
                                      WHERE tt.ParentWorkOrderId = @NewWorkOrderId AND tt.Title = pt.TaskName)
                    ORDER BY pt.SeqNo;
                DECLARE @mi INT = 1, @mmax INT = (SELECT COUNT(*) FROM @mand), @mpid INT, @mNewTask BIGINT;
                WHILE @mi <= @mmax
                BEGIN
                    SELECT @mpid = pid FROM @mand WHERE rn = @mi;
                    EXEC dbo.usp_FinanceTask_SpawnPredefined
                        @PredefinedTaskId  = @mpid,
                        @ParentWorkOrderId = @NewWorkOrderId,
                        @CreatedByUserId   = @creatorUid,
                        @NewTaskId         = @mNewTask OUTPUT;
                    SET @mi = @mi + 1;
                END
            END
        END TRY
        BEGIN CATCH
        END CATCH
    END
END
GO

-- 6b. Mandatory task spawn (assignment) --------------------------------------
CREATE OR ALTER PROCEDURE dbo.usp_FinanceTask_SpawnPredefined
    @PredefinedTaskId  INT,
    @ParentWorkOrderId BIGINT,
    @CreatedByUserId   INT,
    @NewTaskId         BIGINT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET @NewTaskId = NULL;

    DECLARE @TaxonomyId BIGINT, @Name NVARCHAR(400), @SlaText NVARCHAR(50),
            @SlaDays INT, @IsMandatory BIT;
    SELECT @TaxonomyId=TaxonomyId, @Name=TaskName, @SlaText=SlaText,
           @SlaDays=ISNULL(SlaDays,0), @IsMandatory=IsMandatory
    FROM dbo.Finance_PredefinedTask WHERE PredefinedTaskId=@PredefinedTaskId AND IsActive=1;
    IF @Name IS NULL RETURN;

    DECLARE @Now DATETIME = GETDATE();

    -- BU-aware resolver first (per 23-June docs); NULL → the task's round-robin pool.
    DECLARE @uid INT, @anm NVARCHAR(200);
    DECLARE @BUp BIGINT = (SELECT BusinessUnitId FROM dbo.WorkOrder WHERE WORKORDERID=@ParentWorkOrderId);
    DECLARE @rUid BIGINT;
    EXEC dbo.usp_Finance_ResolveAssignee @TaxonomyId=@TaxonomyId, @BusinessUnitId=@BUp,
         @UserId=@rUid OUTPUT, @Name=@anm OUTPUT;
    IF @rUid IS NOT NULL SET @uid = @rUid;
    ELSE EXEC dbo.usp_Finance_PredefinedTask_NextAssignee @PredefinedTaskId=@PredefinedTaskId,
         @UserId=@uid OUTPUT, @AssigneeName=@anm OUTPUT;

    DECLARE @Due DATETIME = NULL;
    IF @SlaDays > 0 EXEC dbo.usp_Finance_PreviewDueDate @SlaDays=@SlaDays, @StartDate=@Now, @DueDate=@Due OUTPUT;

    DECLARE @ReqAppr BIT = @IsMandatory;
    DECLARE @AssigneeFull NVARCHAR(200) = (SELECT FullName FROM dbo.Users WHERE UserId=@uid);

    INSERT INTO dbo.Finance_TicketTasks
        (ParentWorkOrderId, Title, Description, FinanceTaxonomyId, AssignedToUserId, CreatedByUserId,
         Status, DueDate, SlaText, RequiresApproval, ApprovalStatus)
    VALUES
        (@ParentWorkOrderId, @Name, NULL, @TaxonomyId, @uid, @CreatedByUserId,
         N'In Progress', @Due, @SlaText, @ReqAppr, NULL);
    SET @NewTaskId = SCOPE_IDENTITY();

    IF @SlaDays > 0
    BEGIN
        DECLARE @ParentDue DATETIME = (SELECT DUEBYTIME FROM dbo.WorkOrder WHERE WORKORDERID=@ParentWorkOrderId);
        DECLARE @NewParentDue DATETIME, @StartFrom DATETIME = ISNULL(@ParentDue, @Now);
        EXEC dbo.usp_Finance_PreviewDueDate @SlaDays=@SlaDays, @StartDate=@StartFrom, @DueDate=@NewParentDue OUTPUT;
        UPDATE dbo.WorkOrder SET DUEBYTIME=@NewParentDue WHERE WORKORDERID=@ParentWorkOrderId;
    END

    INSERT INTO dbo.WO_update_history (WOID, Field_name, Field_desc, Old_value, New_nValue, Updated_by, Updated_on)
    VALUES (@ParentWorkOrderId, N'Task Added',
            CASE WHEN @IsMandatory=1 THEN N'Predefined mandatory task auto-started' ELSE N'Predefined optional task added' END,
            NULL,
            LEFT(CASE WHEN @IsMandatory=1 THEN N'Mandatory task "' ELSE N'Optional task "' END
                 + @Name + N'" assigned to ' + ISNULL(@AssigneeFull, N'?')
                 + CASE WHEN @ReqAppr=1 THEN N' (approval required)' ELSE N'' END, 300),
            CONVERT(VARCHAR(50), @CreatedByUserId), GETDATE());
END
GO

-- 6c. Optional/manual task create (carries the On-Hold model + resolver) ------
CREATE OR ALTER PROCEDURE [dbo].[usp_FinanceTask_Create]
    @ParentWorkOrderId BIGINT, @Title NVARCHAR(500), @Description NVARCHAR(MAX)=NULL,
    @CategoryId BIGINT=NULL, @SubCategoryId BIGINT=NULL, @ItemId BIGINT=NULL,
    @FinanceTaxonomyId BIGINT=NULL, @AssignedToUserId INT=NULL, @CreatedByUserId INT,
    @DueDate DATETIME=NULL, @RequiresApproval BIT=0, @NewTaskId BIGINT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM dbo.WorkOrder WHERE WORKORDERID=@ParentWorkOrderId) THROW 50030,'Parent ticket not found.',1;

    IF NOT EXISTS (SELECT 1 FROM dbo.Finance_TicketTasks WHERE ParentWorkOrderId=@ParentWorkOrderId)
        SET @RequiresApproval = 1;

    DECLARE @SlaText NVARCHAR(50)=NULL, @SlaDays INT=0, @SlaHours INT=0, @TaskSlaDays INT=0;
    DECLARE @ComputedDue DATETIME=NULL, @Now DATETIME=GETDATE();

    IF @FinanceTaxonomyId IS NOT NULL
    BEGIN
        DECLARE @TaxDays INT=NULL;
        SELECT @TaxDays=SlaDays, @SlaText=SlaText FROM dbo.Finance_Taxonomy WHERE TaxonomyId=@FinanceTaxonomyId;
        SET @TaskSlaDays=ISNULL(@TaxDays,0);
        IF @TaxDays>0 EXEC dbo.usp_Finance_PreviewDueDate @SlaDays=@TaxDays, @StartDate=@Now, @DueDate=@ComputedDue OUTPUT;
        IF @AssignedToUserId IS NULL
        BEGIN
            -- BU-aware resolver first (per 23-June docs); NULL → taxonomy round-robin.
            DECLARE @BUx BIGINT = (SELECT BusinessUnitId FROM dbo.WorkOrder WHERE WORKORDERID=@ParentWorkOrderId);
            DECLARE @rUid BIGINT, @rNm NVARCHAR(200);
            EXEC dbo.usp_Finance_ResolveAssignee @TaxonomyId=@FinanceTaxonomyId, @BusinessUnitId=@BUx,
                 @UserId=@rUid OUTPUT, @Name=@rNm OUTPUT;
            IF @rUid IS NOT NULL SET @AssignedToUserId = @rUid;
            ELSE
            BEGIN
                DECLARE @AutoUser BIGINT=NULL, @nm NVARCHAR(200);
                EXEC dbo.usp_Finance_Taxonomy_NextUser @TaxonomyId=@FinanceTaxonomyId, @UserId=@AutoUser OUTPUT, @AssigneeName=@nm OUTPUT;
                SET @AssignedToUserId=@AutoUser;
            END
        END
    END
    ELSE IF @ItemId IS NOT NULL
    BEGIN
        SELECT TOP 1 @SlaDays=ISNULL(fs.ResolutionDays,0), @SlaHours=ISNULL(fs.ResolutionHours,0) FROM dbo.Finance_SLADefinition fs WHERE fs.ItemId=@ItemId AND fs.IsActive=1;
        SET @TaskSlaDays=@SlaDays;
        IF @SlaDays>0 OR @SlaHours>0
        BEGIN
            SET @SlaText=CASE WHEN @SlaDays>0 THEN CAST(@SlaDays AS NVARCHAR(10))+N' Day'+CASE WHEN @SlaDays=1 THEN N'' ELSE N's' END ELSE CAST(@SlaHours AS NVARCHAR(10))+N' Hour' END;
            DECLARE @WMpd INT=(SELECT TOP 1 DATEDIFF(MINUTE,ISNULL(StartTime,'09:00:00'),ISNULL(EndTime,'18:00:00')) FROM dbo.WorkingHours);
            IF @WMpd IS NULL OR @WMpd<=0 SET @WMpd=540;
            DECLARE @Mins INT=(@SlaDays*@WMpd)+(@SlaHours*60);
            IF @Mins>0 EXEC dbo.usp_CalculateDueDate @StartDate=@Now, @SLAMinutes=@Mins, @DueDate=@ComputedDue OUTPUT;
        END
    END

    IF @AssignedToUserId IS NULL SET @AssignedToUserId=(SELECT TOP 1 UserId FROM dbo.Users WHERE FullName=N'Ahmad Basil Salah Babaa' AND IsActive=1);
    IF @AssignedToUserId IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.Users WHERE UserId=@AssignedToUserId AND IsActive=1) THROW 50031,'No active assignee available for this task.',1;

    DECLARE @FinalDue DATETIME=ISNULL(@DueDate,@ComputedDue);
    DECLARE @AssigneeName NVARCHAR(200)=(SELECT FullName FROM dbo.Users WHERE UserId=@AssignedToUserId);

    DECLARE @Held TABLE (TaskId BIGINT, Title NVARCHAR(500));
    INSERT INTO @Held (TaskId, Title)
    SELECT TaskId, Title FROM dbo.Finance_TicketTasks
    WHERE ParentWorkOrderId = @ParentWorkOrderId AND Status IN (N'Pending', N'In Progress');

    INSERT INTO dbo.Finance_TicketTasks
        (ParentWorkOrderId, Title, Description, CategoryId, SubCategoryId, ItemId, FinanceTaxonomyId,
         AssignedToUserId, CreatedByUserId, Status, DueDate, SlaText, RequiresApproval, ApprovalStatus)
    VALUES
        (@ParentWorkOrderId, @Title, @Description, @CategoryId, @SubCategoryId, @ItemId, @FinanceTaxonomyId,
         @AssignedToUserId, @CreatedByUserId, N'In Progress', @FinalDue, @SlaText, @RequiresApproval, NULL);
    SET @NewTaskId=SCOPE_IDENTITY();

    IF EXISTS (SELECT 1 FROM @Held)
    BEGIN
        UPDATE dbo.Finance_TicketTasks SET Status = N'On Hold', ModifiedDate = @Now
        WHERE TaskId IN (SELECT TaskId FROM @Held);

        INSERT INTO dbo.WO_update_history (WOID, Field_name, Field_desc, Old_value, New_nValue, Updated_by, Updated_on)
        SELECT @ParentWorkOrderId, N'Task On Hold', N'Task auto-held (new task became active)', NULL,
               LEFT(N'Task "' + h.Title + N'" put on hold | new task "' + @Title + N'" became active', 300),
               CONVERT(VARCHAR(50), @CreatedByUserId), @Now
        FROM @Held h;
    END

    IF @TaskSlaDays>0
    BEGIN
        DECLARE @ParentDue DATETIME=(SELECT DUEBYTIME FROM dbo.WorkOrder WHERE WORKORDERID=@ParentWorkOrderId);
        DECLARE @NewParentDue DATETIME, @StartFrom DATETIME = ISNULL(@ParentDue, @Now);
        EXEC dbo.usp_Finance_PreviewDueDate @SlaDays=@TaskSlaDays, @StartDate=@StartFrom, @DueDate=@NewParentDue OUTPUT;
        UPDATE dbo.WorkOrder SET DUEBYTIME=@NewParentDue WHERE WORKORDERID=@ParentWorkOrderId;
    END

    INSERT INTO dbo.WO_update_history (WOID, Field_name, Field_desc, Old_value, New_nValue, Updated_by, Updated_on)
    VALUES (@ParentWorkOrderId, N'Task Added', N'Task delegated', NULL,
            LEFT(N'Task "'+@Title+N'" assigned to '+ISNULL(@AssigneeName,N'?')+CASE WHEN @RequiresApproval=1 THEN N' (approval required)' ELSE N'' END,300),
            CONVERT(VARCHAR(50),@CreatedByUserId), GETDATE());
END
GO
