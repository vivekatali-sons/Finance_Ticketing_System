-- =============================================================================
-- 2026-06-27-archive-closed-tickets.sql  (PHASE 1: tables + move)  [hardened v2]
-- Move Closed(3) tickets from dbo.WorkOrder into per-created-year tables
-- WorkOrder_2023..2026 (identical schema), then DELETE from live. Idempotent,
-- resumable, batched (2000/iter), insert-before-delete + EXISTS(archive) guard,
-- dual reconciliation (no stranded/duplicate rows), dynamic FK disable, hard
-- THROW guards. Rollback: 2026-06-27-archive-teardown.sql.
-- =============================================================================
SET NOCOUNT ON;
GO
-- 0. control tables
IF OBJECT_ID('FSS_ServiceDesk_V2.dbo.MIG_Archive_Ledger') IS NULL
  CREATE TABLE FSS_ServiceDesk_V2.dbo.MIG_Archive_Ledger (WORKORDERID bigint PRIMARY KEY, ArchiveYear int NOT NULL, MovedAt datetime DEFAULT GETDATE());
IF OBJECT_ID('FSS_ServiceDesk_V2.dbo.MIG_Archive_Log') IS NULL
  CREATE TABLE FSS_ServiceDesk_V2.dbo.MIG_Archive_Log (Id int IDENTITY PRIMARY KEY, Step varchar(60), Cnt int, At datetime DEFAULT GETDATE());
GO
-- 1. archive tables (identical schema + PK + indexes)
IF OBJECT_ID('FSS_ServiceDesk_V2.dbo.WorkOrder_2023') IS NULL
BEGIN
  SELECT * INTO FSS_ServiceDesk_V2.dbo.WorkOrder_2023 FROM FSS_ServiceDesk_V2.dbo.WorkOrder WHERE 1=0;
  ALTER TABLE FSS_ServiceDesk_V2.dbo.WorkOrder_2023 ADD CONSTRAINT PK_WorkOrder_2023 PRIMARY KEY CLUSTERED (WORKORDERID);
  CREATE INDEX IX_WorkOrder_2023_Created ON FSS_ServiceDesk_V2.dbo.WorkOrder_2023(CREATEDTIME);
  CREATE INDEX IX_WorkOrder_2023_Status  ON FSS_ServiceDesk_V2.dbo.WorkOrder_2023(STATUSID);
END
IF OBJECT_ID('FSS_ServiceDesk_V2.dbo.WorkOrder_2024') IS NULL
BEGIN
  SELECT * INTO FSS_ServiceDesk_V2.dbo.WorkOrder_2024 FROM FSS_ServiceDesk_V2.dbo.WorkOrder WHERE 1=0;
  ALTER TABLE FSS_ServiceDesk_V2.dbo.WorkOrder_2024 ADD CONSTRAINT PK_WorkOrder_2024 PRIMARY KEY CLUSTERED (WORKORDERID);
  CREATE INDEX IX_WorkOrder_2024_Created ON FSS_ServiceDesk_V2.dbo.WorkOrder_2024(CREATEDTIME);
  CREATE INDEX IX_WorkOrder_2024_Status  ON FSS_ServiceDesk_V2.dbo.WorkOrder_2024(STATUSID);
END
IF OBJECT_ID('FSS_ServiceDesk_V2.dbo.WorkOrder_2025') IS NULL
BEGIN
  SELECT * INTO FSS_ServiceDesk_V2.dbo.WorkOrder_2025 FROM FSS_ServiceDesk_V2.dbo.WorkOrder WHERE 1=0;
  ALTER TABLE FSS_ServiceDesk_V2.dbo.WorkOrder_2025 ADD CONSTRAINT PK_WorkOrder_2025 PRIMARY KEY CLUSTERED (WORKORDERID);
  CREATE INDEX IX_WorkOrder_2025_Created ON FSS_ServiceDesk_V2.dbo.WorkOrder_2025(CREATEDTIME);
  CREATE INDEX IX_WorkOrder_2025_Status  ON FSS_ServiceDesk_V2.dbo.WorkOrder_2025(STATUSID);
END
IF OBJECT_ID('FSS_ServiceDesk_V2.dbo.WorkOrder_2026') IS NULL
BEGIN
  SELECT * INTO FSS_ServiceDesk_V2.dbo.WorkOrder_2026 FROM FSS_ServiceDesk_V2.dbo.WorkOrder WHERE 1=0;
  ALTER TABLE FSS_ServiceDesk_V2.dbo.WorkOrder_2026 ADD CONSTRAINT PK_WorkOrder_2026 PRIMARY KEY CLUSTERED (WORKORDERID);
  CREATE INDEX IX_WorkOrder_2026_Created ON FSS_ServiceDesk_V2.dbo.WorkOrder_2026(CREATEDTIME);
  CREATE INDEX IX_WorkOrder_2026_Status  ON FSS_ServiceDesk_V2.dbo.WorkOrder_2026(STATUSID);
END
GO
-- 2. guarded move (all in ONE batch so THROW guards actually abort it)
SET XACT_ABORT ON;
SET NOCOUNT ON;
DECLARE @ids TABLE(id bigint PRIMARY KEY);

-- GUARD 1: no computed columns (SELECT*INTO clone + explicit IDENTITY_INSERT would break on one)
IF EXISTS (SELECT 1 FROM FSS_ServiceDesk_V2.sys.computed_columns WHERE object_id=OBJECT_ID('FSS_ServiceDesk_V2.dbo.WorkOrder'))
  THROW 50001, 'Archive aborted: dbo.WorkOrder has a computed column; clone/insert would be invalid.', 1;

-- GUARD 2: every Closed(3) ticket must fall inside a year table (else it would be silently skipped)
DECLARE @outliers int = (SELECT COUNT(*) FROM FSS_ServiceDesk_V2.dbo.WorkOrder
  WHERE STATUSID=3 AND (CREATEDTIME < '2023-01-01' OR CREATEDTIME >= '2027-01-01'));
IF @outliers > 0
  THROW 50002, 'Archive aborted: Closed tickets exist outside 2023-2026; add a year table first.', 1;

-- GUARD 3: disable EVERY enabled FK referencing WorkOrder (dynamic - catches an unknown 5th), then assert none remain
DECLARE @sql nvarchar(max) = N'';
SELECT @sql += 'ALTER TABLE ' + QUOTENAME(OBJECT_SCHEMA_NAME(parent_object_id)) + '.' + QUOTENAME(OBJECT_NAME(parent_object_id))
             + ' NOCHECK CONSTRAINT ' + QUOTENAME(name) + ';' + CHAR(10)
FROM FSS_ServiceDesk_V2.sys.foreign_keys
WHERE referenced_object_id = OBJECT_ID('FSS_ServiceDesk_V2.dbo.WorkOrder') AND is_disabled = 0;
IF @sql <> N'' EXEC sys.sp_executesql @sql;
IF EXISTS (SELECT 1 FROM FSS_ServiceDesk_V2.sys.foreign_keys WHERE referenced_object_id=OBJECT_ID('FSS_ServiceDesk_V2.dbo.WorkOrder') AND is_disabled=0)
  THROW 50003, 'Archive aborted: an enabled FK still references WorkOrder after NOCHECK.', 1;

-- MOVE 
  -- ---- year 2023: move Closed(3), created 2023 (batched, idempotent, SARGable range) ----
  WHILE 1=1
  BEGIN
    DELETE @ids;
    INSERT @ids(id) SELECT TOP (2000) w.WORKORDERID FROM FSS_ServiceDesk_V2.dbo.WorkOrder w
      WHERE w.STATUSID=3 AND w.CREATEDTIME >= '2023-01-01' AND w.CREATEDTIME < '2024-01-01'
        AND NOT EXISTS (SELECT 1 FROM FSS_ServiceDesk_V2.dbo.WorkOrder_2023 a WHERE a.WORKORDERID=w.WORKORDERID);
    IF @@ROWCOUNT=0 BREAK;
    SET IDENTITY_INSERT FSS_ServiceDesk_V2.dbo.WorkOrder_2023 ON;
    INSERT INTO FSS_ServiceDesk_V2.dbo.WorkOrder_2023 (WORKORDERID, REQUESTERID, CREATEDBYID, CREATEDTIME, RESPONDEDTIME, DUEBYTIME, COMPLETEDTIME, TIMESPENTONREQ, TITLE, DESCRIPTION, AUTOCLOSETIME, ISPARENT, FR_DUETIME, RESOLVEDTIME, REQUESTTYPEID, IMPACTID, URGENCYID, PRIORITYID, STATUSID, MODEID, ISSUECATEGORYID, SLAID, SITEID, CATEGORYID, SUBCATEGORYID, ITEMID, TECHNICIANGROUPID, TECHNICIANID, ServiceCategoryID, UsersupportlocationID, ProjectID, Contact_number, Resolution, Reason_for_update, Attachment, Email_requestid, Worklog_hourstaken, Worklog_Minutestaken, TemplateID, Modify_by, Modify_on, is_unread, is_ack_sent, WO_Close_mode, IsScalated, On_Hold_Reason, is_duedate_updated, isroom_check_task, IsYardCheckList, User_survey_rating, User_survey_comments, Is_user_feedback_email_send, is_waiting_clrfc, sla_violate_alert1, sla_violate_alert2, OnHoldReason, MODIFIEDTIME, MODIFIEDBY, CancelledReason, BusinessUnitId, SectionId, FinanceTaxonomyId, SlaPausedSince, TaskSlaPausedSince, ExternalRequesterEmail, ExternalRequesterName)
      SELECT WORKORDERID, REQUESTERID, CREATEDBYID, CREATEDTIME, RESPONDEDTIME, DUEBYTIME, COMPLETEDTIME, TIMESPENTONREQ, TITLE, DESCRIPTION, AUTOCLOSETIME, ISPARENT, FR_DUETIME, RESOLVEDTIME, REQUESTTYPEID, IMPACTID, URGENCYID, PRIORITYID, STATUSID, MODEID, ISSUECATEGORYID, SLAID, SITEID, CATEGORYID, SUBCATEGORYID, ITEMID, TECHNICIANGROUPID, TECHNICIANID, ServiceCategoryID, UsersupportlocationID, ProjectID, Contact_number, Resolution, Reason_for_update, Attachment, Email_requestid, Worklog_hourstaken, Worklog_Minutestaken, TemplateID, Modify_by, Modify_on, is_unread, is_ack_sent, WO_Close_mode, IsScalated, On_Hold_Reason, is_duedate_updated, isroom_check_task, IsYardCheckList, User_survey_rating, User_survey_comments, Is_user_feedback_email_send, is_waiting_clrfc, sla_violate_alert1, sla_violate_alert2, OnHoldReason, MODIFIEDTIME, MODIFIEDBY, CancelledReason, BusinessUnitId, SectionId, FinanceTaxonomyId, SlaPausedSince, TaskSlaPausedSince, ExternalRequesterEmail, ExternalRequesterName FROM FSS_ServiceDesk_V2.dbo.WorkOrder w JOIN @ids i ON i.id=w.WORKORDERID WHERE w.STATUSID=3;
    SET IDENTITY_INSERT FSS_ServiceDesk_V2.dbo.WorkOrder_2023 OFF;
    INSERT FSS_ServiceDesk_V2.dbo.MIG_Archive_Ledger(WORKORDERID,ArchiveYear)
      SELECT i.id,2023 FROM @ids i WHERE NOT EXISTS(SELECT 1 FROM FSS_ServiceDesk_V2.dbo.MIG_Archive_Ledger l WHERE l.WORKORDERID=i.id);
    DELETE w FROM FSS_ServiceDesk_V2.dbo.WorkOrder w JOIN @ids i ON i.id=w.WORKORDERID
      WHERE w.STATUSID=3 AND EXISTS (SELECT 1 FROM FSS_ServiceDesk_V2.dbo.WorkOrder_2023 a WHERE a.WORKORDERID=w.WORKORDERID);
  END
  -- reconcile A: drop any live row already archived (crash-orphan between insert-commit and delete)
  DELETE w FROM FSS_ServiceDesk_V2.dbo.WorkOrder w
    WHERE w.STATUSID=3 AND w.CREATEDTIME >= '2023-01-01' AND w.CREATEDTIME < '2024-01-01'
      AND EXISTS (SELECT 1 FROM FSS_ServiceDesk_V2.dbo.WorkOrder_2023 a WHERE a.WORKORDERID=w.WORKORDERID);
  -- reconcile B: drop any archived row that is back in live (reopened mid-move) -> live wins, no UNION dup
  DELETE a FROM FSS_ServiceDesk_V2.dbo.WorkOrder_2023 a WHERE EXISTS (SELECT 1 FROM FSS_ServiceDesk_V2.dbo.WorkOrder w WHERE w.WORKORDERID=a.WORKORDERID);

  -- ---- year 2024: move Closed(3), created 2024 (batched, idempotent, SARGable range) ----
  WHILE 1=1
  BEGIN
    DELETE @ids;
    INSERT @ids(id) SELECT TOP (2000) w.WORKORDERID FROM FSS_ServiceDesk_V2.dbo.WorkOrder w
      WHERE w.STATUSID=3 AND w.CREATEDTIME >= '2024-01-01' AND w.CREATEDTIME < '2025-01-01'
        AND NOT EXISTS (SELECT 1 FROM FSS_ServiceDesk_V2.dbo.WorkOrder_2024 a WHERE a.WORKORDERID=w.WORKORDERID);
    IF @@ROWCOUNT=0 BREAK;
    SET IDENTITY_INSERT FSS_ServiceDesk_V2.dbo.WorkOrder_2024 ON;
    INSERT INTO FSS_ServiceDesk_V2.dbo.WorkOrder_2024 (WORKORDERID, REQUESTERID, CREATEDBYID, CREATEDTIME, RESPONDEDTIME, DUEBYTIME, COMPLETEDTIME, TIMESPENTONREQ, TITLE, DESCRIPTION, AUTOCLOSETIME, ISPARENT, FR_DUETIME, RESOLVEDTIME, REQUESTTYPEID, IMPACTID, URGENCYID, PRIORITYID, STATUSID, MODEID, ISSUECATEGORYID, SLAID, SITEID, CATEGORYID, SUBCATEGORYID, ITEMID, TECHNICIANGROUPID, TECHNICIANID, ServiceCategoryID, UsersupportlocationID, ProjectID, Contact_number, Resolution, Reason_for_update, Attachment, Email_requestid, Worklog_hourstaken, Worklog_Minutestaken, TemplateID, Modify_by, Modify_on, is_unread, is_ack_sent, WO_Close_mode, IsScalated, On_Hold_Reason, is_duedate_updated, isroom_check_task, IsYardCheckList, User_survey_rating, User_survey_comments, Is_user_feedback_email_send, is_waiting_clrfc, sla_violate_alert1, sla_violate_alert2, OnHoldReason, MODIFIEDTIME, MODIFIEDBY, CancelledReason, BusinessUnitId, SectionId, FinanceTaxonomyId, SlaPausedSince, TaskSlaPausedSince, ExternalRequesterEmail, ExternalRequesterName)
      SELECT WORKORDERID, REQUESTERID, CREATEDBYID, CREATEDTIME, RESPONDEDTIME, DUEBYTIME, COMPLETEDTIME, TIMESPENTONREQ, TITLE, DESCRIPTION, AUTOCLOSETIME, ISPARENT, FR_DUETIME, RESOLVEDTIME, REQUESTTYPEID, IMPACTID, URGENCYID, PRIORITYID, STATUSID, MODEID, ISSUECATEGORYID, SLAID, SITEID, CATEGORYID, SUBCATEGORYID, ITEMID, TECHNICIANGROUPID, TECHNICIANID, ServiceCategoryID, UsersupportlocationID, ProjectID, Contact_number, Resolution, Reason_for_update, Attachment, Email_requestid, Worklog_hourstaken, Worklog_Minutestaken, TemplateID, Modify_by, Modify_on, is_unread, is_ack_sent, WO_Close_mode, IsScalated, On_Hold_Reason, is_duedate_updated, isroom_check_task, IsYardCheckList, User_survey_rating, User_survey_comments, Is_user_feedback_email_send, is_waiting_clrfc, sla_violate_alert1, sla_violate_alert2, OnHoldReason, MODIFIEDTIME, MODIFIEDBY, CancelledReason, BusinessUnitId, SectionId, FinanceTaxonomyId, SlaPausedSince, TaskSlaPausedSince, ExternalRequesterEmail, ExternalRequesterName FROM FSS_ServiceDesk_V2.dbo.WorkOrder w JOIN @ids i ON i.id=w.WORKORDERID WHERE w.STATUSID=3;
    SET IDENTITY_INSERT FSS_ServiceDesk_V2.dbo.WorkOrder_2024 OFF;
    INSERT FSS_ServiceDesk_V2.dbo.MIG_Archive_Ledger(WORKORDERID,ArchiveYear)
      SELECT i.id,2024 FROM @ids i WHERE NOT EXISTS(SELECT 1 FROM FSS_ServiceDesk_V2.dbo.MIG_Archive_Ledger l WHERE l.WORKORDERID=i.id);
    DELETE w FROM FSS_ServiceDesk_V2.dbo.WorkOrder w JOIN @ids i ON i.id=w.WORKORDERID
      WHERE w.STATUSID=3 AND EXISTS (SELECT 1 FROM FSS_ServiceDesk_V2.dbo.WorkOrder_2024 a WHERE a.WORKORDERID=w.WORKORDERID);
  END
  -- reconcile A: drop any live row already archived (crash-orphan between insert-commit and delete)
  DELETE w FROM FSS_ServiceDesk_V2.dbo.WorkOrder w
    WHERE w.STATUSID=3 AND w.CREATEDTIME >= '2024-01-01' AND w.CREATEDTIME < '2025-01-01'
      AND EXISTS (SELECT 1 FROM FSS_ServiceDesk_V2.dbo.WorkOrder_2024 a WHERE a.WORKORDERID=w.WORKORDERID);
  -- reconcile B: drop any archived row that is back in live (reopened mid-move) -> live wins, no UNION dup
  DELETE a FROM FSS_ServiceDesk_V2.dbo.WorkOrder_2024 a WHERE EXISTS (SELECT 1 FROM FSS_ServiceDesk_V2.dbo.WorkOrder w WHERE w.WORKORDERID=a.WORKORDERID);

  -- ---- year 2025: move Closed(3), created 2025 (batched, idempotent, SARGable range) ----
  WHILE 1=1
  BEGIN
    DELETE @ids;
    INSERT @ids(id) SELECT TOP (2000) w.WORKORDERID FROM FSS_ServiceDesk_V2.dbo.WorkOrder w
      WHERE w.STATUSID=3 AND w.CREATEDTIME >= '2025-01-01' AND w.CREATEDTIME < '2026-01-01'
        AND NOT EXISTS (SELECT 1 FROM FSS_ServiceDesk_V2.dbo.WorkOrder_2025 a WHERE a.WORKORDERID=w.WORKORDERID);
    IF @@ROWCOUNT=0 BREAK;
    SET IDENTITY_INSERT FSS_ServiceDesk_V2.dbo.WorkOrder_2025 ON;
    INSERT INTO FSS_ServiceDesk_V2.dbo.WorkOrder_2025 (WORKORDERID, REQUESTERID, CREATEDBYID, CREATEDTIME, RESPONDEDTIME, DUEBYTIME, COMPLETEDTIME, TIMESPENTONREQ, TITLE, DESCRIPTION, AUTOCLOSETIME, ISPARENT, FR_DUETIME, RESOLVEDTIME, REQUESTTYPEID, IMPACTID, URGENCYID, PRIORITYID, STATUSID, MODEID, ISSUECATEGORYID, SLAID, SITEID, CATEGORYID, SUBCATEGORYID, ITEMID, TECHNICIANGROUPID, TECHNICIANID, ServiceCategoryID, UsersupportlocationID, ProjectID, Contact_number, Resolution, Reason_for_update, Attachment, Email_requestid, Worklog_hourstaken, Worklog_Minutestaken, TemplateID, Modify_by, Modify_on, is_unread, is_ack_sent, WO_Close_mode, IsScalated, On_Hold_Reason, is_duedate_updated, isroom_check_task, IsYardCheckList, User_survey_rating, User_survey_comments, Is_user_feedback_email_send, is_waiting_clrfc, sla_violate_alert1, sla_violate_alert2, OnHoldReason, MODIFIEDTIME, MODIFIEDBY, CancelledReason, BusinessUnitId, SectionId, FinanceTaxonomyId, SlaPausedSince, TaskSlaPausedSince, ExternalRequesterEmail, ExternalRequesterName)
      SELECT WORKORDERID, REQUESTERID, CREATEDBYID, CREATEDTIME, RESPONDEDTIME, DUEBYTIME, COMPLETEDTIME, TIMESPENTONREQ, TITLE, DESCRIPTION, AUTOCLOSETIME, ISPARENT, FR_DUETIME, RESOLVEDTIME, REQUESTTYPEID, IMPACTID, URGENCYID, PRIORITYID, STATUSID, MODEID, ISSUECATEGORYID, SLAID, SITEID, CATEGORYID, SUBCATEGORYID, ITEMID, TECHNICIANGROUPID, TECHNICIANID, ServiceCategoryID, UsersupportlocationID, ProjectID, Contact_number, Resolution, Reason_for_update, Attachment, Email_requestid, Worklog_hourstaken, Worklog_Minutestaken, TemplateID, Modify_by, Modify_on, is_unread, is_ack_sent, WO_Close_mode, IsScalated, On_Hold_Reason, is_duedate_updated, isroom_check_task, IsYardCheckList, User_survey_rating, User_survey_comments, Is_user_feedback_email_send, is_waiting_clrfc, sla_violate_alert1, sla_violate_alert2, OnHoldReason, MODIFIEDTIME, MODIFIEDBY, CancelledReason, BusinessUnitId, SectionId, FinanceTaxonomyId, SlaPausedSince, TaskSlaPausedSince, ExternalRequesterEmail, ExternalRequesterName FROM FSS_ServiceDesk_V2.dbo.WorkOrder w JOIN @ids i ON i.id=w.WORKORDERID WHERE w.STATUSID=3;
    SET IDENTITY_INSERT FSS_ServiceDesk_V2.dbo.WorkOrder_2025 OFF;
    INSERT FSS_ServiceDesk_V2.dbo.MIG_Archive_Ledger(WORKORDERID,ArchiveYear)
      SELECT i.id,2025 FROM @ids i WHERE NOT EXISTS(SELECT 1 FROM FSS_ServiceDesk_V2.dbo.MIG_Archive_Ledger l WHERE l.WORKORDERID=i.id);
    DELETE w FROM FSS_ServiceDesk_V2.dbo.WorkOrder w JOIN @ids i ON i.id=w.WORKORDERID
      WHERE w.STATUSID=3 AND EXISTS (SELECT 1 FROM FSS_ServiceDesk_V2.dbo.WorkOrder_2025 a WHERE a.WORKORDERID=w.WORKORDERID);
  END
  -- reconcile A: drop any live row already archived (crash-orphan between insert-commit and delete)
  DELETE w FROM FSS_ServiceDesk_V2.dbo.WorkOrder w
    WHERE w.STATUSID=3 AND w.CREATEDTIME >= '2025-01-01' AND w.CREATEDTIME < '2026-01-01'
      AND EXISTS (SELECT 1 FROM FSS_ServiceDesk_V2.dbo.WorkOrder_2025 a WHERE a.WORKORDERID=w.WORKORDERID);
  -- reconcile B: drop any archived row that is back in live (reopened mid-move) -> live wins, no UNION dup
  DELETE a FROM FSS_ServiceDesk_V2.dbo.WorkOrder_2025 a WHERE EXISTS (SELECT 1 FROM FSS_ServiceDesk_V2.dbo.WorkOrder w WHERE w.WORKORDERID=a.WORKORDERID);

  -- ---- year 2026: move Closed(3), created 2026 (batched, idempotent, SARGable range) ----
  WHILE 1=1
  BEGIN
    DELETE @ids;
    INSERT @ids(id) SELECT TOP (2000) w.WORKORDERID FROM FSS_ServiceDesk_V2.dbo.WorkOrder w
      WHERE w.STATUSID=3 AND w.CREATEDTIME >= '2026-01-01' AND w.CREATEDTIME < '2027-01-01'
        AND NOT EXISTS (SELECT 1 FROM FSS_ServiceDesk_V2.dbo.WorkOrder_2026 a WHERE a.WORKORDERID=w.WORKORDERID);
    IF @@ROWCOUNT=0 BREAK;
    SET IDENTITY_INSERT FSS_ServiceDesk_V2.dbo.WorkOrder_2026 ON;
    INSERT INTO FSS_ServiceDesk_V2.dbo.WorkOrder_2026 (WORKORDERID, REQUESTERID, CREATEDBYID, CREATEDTIME, RESPONDEDTIME, DUEBYTIME, COMPLETEDTIME, TIMESPENTONREQ, TITLE, DESCRIPTION, AUTOCLOSETIME, ISPARENT, FR_DUETIME, RESOLVEDTIME, REQUESTTYPEID, IMPACTID, URGENCYID, PRIORITYID, STATUSID, MODEID, ISSUECATEGORYID, SLAID, SITEID, CATEGORYID, SUBCATEGORYID, ITEMID, TECHNICIANGROUPID, TECHNICIANID, ServiceCategoryID, UsersupportlocationID, ProjectID, Contact_number, Resolution, Reason_for_update, Attachment, Email_requestid, Worklog_hourstaken, Worklog_Minutestaken, TemplateID, Modify_by, Modify_on, is_unread, is_ack_sent, WO_Close_mode, IsScalated, On_Hold_Reason, is_duedate_updated, isroom_check_task, IsYardCheckList, User_survey_rating, User_survey_comments, Is_user_feedback_email_send, is_waiting_clrfc, sla_violate_alert1, sla_violate_alert2, OnHoldReason, MODIFIEDTIME, MODIFIEDBY, CancelledReason, BusinessUnitId, SectionId, FinanceTaxonomyId, SlaPausedSince, TaskSlaPausedSince, ExternalRequesterEmail, ExternalRequesterName)
      SELECT WORKORDERID, REQUESTERID, CREATEDBYID, CREATEDTIME, RESPONDEDTIME, DUEBYTIME, COMPLETEDTIME, TIMESPENTONREQ, TITLE, DESCRIPTION, AUTOCLOSETIME, ISPARENT, FR_DUETIME, RESOLVEDTIME, REQUESTTYPEID, IMPACTID, URGENCYID, PRIORITYID, STATUSID, MODEID, ISSUECATEGORYID, SLAID, SITEID, CATEGORYID, SUBCATEGORYID, ITEMID, TECHNICIANGROUPID, TECHNICIANID, ServiceCategoryID, UsersupportlocationID, ProjectID, Contact_number, Resolution, Reason_for_update, Attachment, Email_requestid, Worklog_hourstaken, Worklog_Minutestaken, TemplateID, Modify_by, Modify_on, is_unread, is_ack_sent, WO_Close_mode, IsScalated, On_Hold_Reason, is_duedate_updated, isroom_check_task, IsYardCheckList, User_survey_rating, User_survey_comments, Is_user_feedback_email_send, is_waiting_clrfc, sla_violate_alert1, sla_violate_alert2, OnHoldReason, MODIFIEDTIME, MODIFIEDBY, CancelledReason, BusinessUnitId, SectionId, FinanceTaxonomyId, SlaPausedSince, TaskSlaPausedSince, ExternalRequesterEmail, ExternalRequesterName FROM FSS_ServiceDesk_V2.dbo.WorkOrder w JOIN @ids i ON i.id=w.WORKORDERID WHERE w.STATUSID=3;
    SET IDENTITY_INSERT FSS_ServiceDesk_V2.dbo.WorkOrder_2026 OFF;
    INSERT FSS_ServiceDesk_V2.dbo.MIG_Archive_Ledger(WORKORDERID,ArchiveYear)
      SELECT i.id,2026 FROM @ids i WHERE NOT EXISTS(SELECT 1 FROM FSS_ServiceDesk_V2.dbo.MIG_Archive_Ledger l WHERE l.WORKORDERID=i.id);
    DELETE w FROM FSS_ServiceDesk_V2.dbo.WorkOrder w JOIN @ids i ON i.id=w.WORKORDERID
      WHERE w.STATUSID=3 AND EXISTS (SELECT 1 FROM FSS_ServiceDesk_V2.dbo.WorkOrder_2026 a WHERE a.WORKORDERID=w.WORKORDERID);
  END
  -- reconcile A: drop any live row already archived (crash-orphan between insert-commit and delete)
  DELETE w FROM FSS_ServiceDesk_V2.dbo.WorkOrder w
    WHERE w.STATUSID=3 AND w.CREATEDTIME >= '2026-01-01' AND w.CREATEDTIME < '2027-01-01'
      AND EXISTS (SELECT 1 FROM FSS_ServiceDesk_V2.dbo.WorkOrder_2026 a WHERE a.WORKORDERID=w.WORKORDERID);
  -- reconcile B: drop any archived row that is back in live (reopened mid-move) -> live wins, no UNION dup
  DELETE a FROM FSS_ServiceDesk_V2.dbo.WorkOrder_2026 a WHERE EXISTS (SELECT 1 FROM FSS_ServiceDesk_V2.dbo.WorkOrder w WHERE w.WORKORDERID=a.WORKORDERID);


-- VERIFY: no WORKORDERID may exist in both live and an archive (UNION duplicate)
DECLARE @dups int = (SELECT COUNT(*) FROM FSS_ServiceDesk_V2.dbo.WorkOrder w WHERE EXISTS(SELECT 1 FROM FSS_ServiceDesk_V2.dbo.WorkOrder_2023 a WHERE a.WORKORDERID=w.WORKORDERID) OR EXISTS(SELECT 1 FROM FSS_ServiceDesk_V2.dbo.WorkOrder_2024 a WHERE a.WORKORDERID=w.WORKORDERID) OR EXISTS(SELECT 1 FROM FSS_ServiceDesk_V2.dbo.WorkOrder_2025 a WHERE a.WORKORDERID=w.WORKORDERID) OR EXISTS(SELECT 1 FROM FSS_ServiceDesk_V2.dbo.WorkOrder_2026 a WHERE a.WORKORDERID=w.WORKORDERID));
IF @dups > 0
  THROW 50004, 'Archive verify failed: a WORKORDERID exists in both live and an archive table.', 1;

-- LOG (whole-table snapshots + the must-watch 'closed-still-live'; >0 just means re-run to sweep newly-closed)
DELETE FROM FSS_ServiceDesk_V2.dbo.MIG_Archive_Log WHERE Step IN ('archive-2023','archive-2024','archive-2025','archive-2026','live-remaining','closed-still-live','both-dup');
INSERT FSS_ServiceDesk_V2.dbo.MIG_Archive_Log(Step,Cnt) SELECT 'archive-2023', COUNT(*) FROM FSS_ServiceDesk_V2.dbo.WorkOrder_2023;
INSERT FSS_ServiceDesk_V2.dbo.MIG_Archive_Log(Step,Cnt) SELECT 'archive-2024', COUNT(*) FROM FSS_ServiceDesk_V2.dbo.WorkOrder_2024;
INSERT FSS_ServiceDesk_V2.dbo.MIG_Archive_Log(Step,Cnt) SELECT 'archive-2025', COUNT(*) FROM FSS_ServiceDesk_V2.dbo.WorkOrder_2025;
INSERT FSS_ServiceDesk_V2.dbo.MIG_Archive_Log(Step,Cnt) SELECT 'archive-2026', COUNT(*) FROM FSS_ServiceDesk_V2.dbo.WorkOrder_2026;
INSERT FSS_ServiceDesk_V2.dbo.MIG_Archive_Log(Step,Cnt) SELECT 'live-remaining', COUNT(*) FROM FSS_ServiceDesk_V2.dbo.WorkOrder;
INSERT FSS_ServiceDesk_V2.dbo.MIG_Archive_Log(Step,Cnt) SELECT 'closed-still-live', COUNT(*) FROM FSS_ServiceDesk_V2.dbo.WorkOrder WHERE STATUSID=3;
INSERT FSS_ServiceDesk_V2.dbo.MIG_Archive_Log(Step,Cnt) VALUES ('both-dup', @dups);
GO
