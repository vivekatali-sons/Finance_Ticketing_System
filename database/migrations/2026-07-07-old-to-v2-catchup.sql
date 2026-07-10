-- =============================================================================
-- 2026-07-07-old-to-v2-catchup.sql  (GO-LIVE catch-up)
-- Cloned from 2026-06-27-old-to-v2-delta-migration.sql with TWO changes only:
--   (0b) ADDITIVE re-freeze: widen window to 2026-06-17 -> 2026-07-08 (today+1),
--        add ONLY new candidates, raise ceiling to 20000, and de-dup against
--        vw_WorkOrder_All (live + ARCHIVE) so already-migrated/archived tickets
--        are never re-copied (the original checked only the live WorkOrder table).
--   (1)  WorkOrder insert de-dups against vw_WorkOrder_All too.
-- The shared MIG_*IdMap tables are KEPT (never cleared) so the 17-27 June
-- conversations/attachments/history already migrated are skipped, not duplicated.
-- Everything else (children inserts, batching, orphan audit) is byte-identical.
-- Idempotent + resumable. Preserves WORKORDERID; blanks -> STATUSID 600 (Unassigned).
-- =============================================================================
SET NOCOUNT ON;
GO

-- ---------- 0. Control + mapping tables (idempotent; already exist from 06-27) ----------
IF OBJECT_ID('FSS_ServiceDesk_V2.dbo.MIG_DeltaSet') IS NULL
  CREATE TABLE FSS_ServiceDesk_V2.dbo.MIG_DeltaSet (WORKORDERID bigint PRIMARY KEY, IsBlank bit NOT NULL);
IF OBJECT_ID('FSS_ServiceDesk_V2.dbo.MIG_ConvIdMap') IS NULL
  CREATE TABLE FSS_ServiceDesk_V2.dbo.MIG_ConvIdMap (OldId int PRIMARY KEY, NewId int NOT NULL);
IF OBJECT_ID('FSS_ServiceDesk_V2.dbo.MIG_AttachIdMap') IS NULL
  CREATE TABLE FSS_ServiceDesk_V2.dbo.MIG_AttachIdMap (OldId int PRIMARY KEY, NewId int NOT NULL);
IF OBJECT_ID('FSS_ServiceDesk_V2.dbo.MIG_HistIdMap') IS NULL
  CREATE TABLE FSS_ServiceDesk_V2.dbo.MIG_HistIdMap (OldSLNO bigint PRIMARY KEY, NewSLNO bigint NOT NULL);
IF OBJECT_ID('FSS_ServiceDesk_V2.dbo.MIG_OnholdIdMap') IS NULL
  CREATE TABLE FSS_ServiceDesk_V2.dbo.MIG_OnholdIdMap (OldSLNO bigint PRIMARY KEY, NewSLNO bigint NOT NULL);
IF OBJECT_ID('FSS_ServiceDesk_V2.dbo.MIG_Log') IS NULL
  CREATE TABLE FSS_ServiceDesk_V2.dbo.MIG_Log (Id int IDENTITY PRIMARY KEY, Step varchar(60), Cnt int, At datetime DEFAULT GETDATE());
GO

-- ---------- 0b. ADDITIVE re-freeze (widened window, vw_WorkOrder_All de-dup, ceiling 20000) ----------
DECLARE @cand int = (
  SELECT COUNT(*) FROM FSS_ServiceDesk.dbo.WorkOrder o
  WHERE o.CREATEDTIME >= '2026-06-17' AND o.CREATEDTIME < '2026-07-08'
    AND NOT EXISTS (SELECT 1 FROM FSS_ServiceDesk_V2.dbo.vw_WorkOrder_All n WHERE n.WORKORDERID = o.WORKORDERID)
    AND NOT EXISTS (SELECT 1 FROM FSS_ServiceDesk_V2.dbo.MIG_DeltaSet d WHERE d.WORKORDERID = o.WORKORDERID)
);
IF @cand > 20000
  RAISERROR('Catch-up freeze aborted: %d new candidates exceed the 20000 ceiling - investigate scope.', 16, 1, @cand);
ELSE
BEGIN
  INSERT FSS_ServiceDesk_V2.dbo.MIG_DeltaSet (WORKORDERID, IsBlank)
  SELECT o.WORKORDERID,
         CASE WHEN (o.CATEGORYID IS NULL OR o.CATEGORYID=0) OR (o.STATUSID IS NULL OR o.STATUSID=0) THEN 1 ELSE 0 END
  FROM FSS_ServiceDesk.dbo.WorkOrder o
  WHERE o.CREATEDTIME >= '2026-06-17' AND o.CREATEDTIME < '2026-07-08'
    AND NOT EXISTS (SELECT 1 FROM FSS_ServiceDesk_V2.dbo.vw_WorkOrder_All n WHERE n.WORKORDERID = o.WORKORDERID)
    AND NOT EXISTS (SELECT 1 FROM FSS_ServiceDesk_V2.dbo.MIG_DeltaSet d WHERE d.WORKORDERID = o.WORKORDERID);
  INSERT FSS_ServiceDesk_V2.dbo.MIG_Log(Step,Cnt) VALUES ('catchup-freeze-added', @cand);
END
GO

-- ---------- 0c. Materialize the exact NEW-id set ONCE (indexed; avoids per-row view scan) ----------
IF OBJECT_ID('FSS_ServiceDesk_V2.dbo.MIG_CatchupNew') IS NOT NULL DROP TABLE FSS_ServiceDesk_V2.dbo.MIG_CatchupNew;
SELECT ds.WORKORDERID, ds.IsBlank
INTO FSS_ServiceDesk_V2.dbo.MIG_CatchupNew
FROM FSS_ServiceDesk_V2.dbo.MIG_DeltaSet ds
WHERE NOT EXISTS (SELECT 1 FROM FSS_ServiceDesk_V2.dbo.vw_WorkOrder_All n WHERE n.WORKORDERID = ds.WORKORDERID);
ALTER TABLE FSS_ServiceDesk_V2.dbo.MIG_CatchupNew ADD CONSTRAINT PK_MIG_CatchupNew PRIMARY KEY (WORKORDERID);
DELETE FROM FSS_ServiceDesk_V2.dbo.MIG_Log WHERE Step='catchup-newset';
INSERT FSS_ServiceDesk_V2.dbo.MIG_Log(Step,Cnt) SELECT 'catchup-newset', COUNT(*) FROM FSS_ServiceDesk_V2.dbo.MIG_CatchupNew;
GO

-- ---------- 1. WorkOrder (preserve WORKORDERID; blanks -> 600; new ids only via MIG_CatchupNew) ----------
SET IDENTITY_INSERT FSS_ServiceDesk_V2.dbo.WorkOrder ON;
INSERT INTO FSS_ServiceDesk_V2.dbo.WorkOrder (WORKORDERID, REQUESTERID, CREATEDBYID, CREATEDTIME, RESPONDEDTIME, DUEBYTIME, COMPLETEDTIME, TIMESPENTONREQ, TITLE, DESCRIPTION, AUTOCLOSETIME, ISPARENT, FR_DUETIME, RESOLVEDTIME, REQUESTTYPEID, IMPACTID, URGENCYID, PRIORITYID, STATUSID, MODEID, ISSUECATEGORYID, SLAID, SITEID, CATEGORYID, SUBCATEGORYID, ITEMID, TECHNICIANGROUPID, TECHNICIANID, ServiceCategoryID, UsersupportlocationID, ProjectID, Contact_number, Resolution, Reason_for_update, Attachment, Email_requestid, Worklog_hourstaken, Worklog_Minutestaken, TemplateID, Modify_by, Modify_on, is_unread, is_ack_sent, WO_Close_mode, IsScalated, On_Hold_Reason, is_duedate_updated, isroom_check_task, IsYardCheckList, User_survey_rating, User_survey_comments, Is_user_feedback_email_send, is_waiting_clrfc, sla_violate_alert1, sla_violate_alert2)
SELECT o.WORKORDERID, o.REQUESTERID, o.CREATEDBYID, o.CREATEDTIME, o.RESPONDEDTIME, o.DUEBYTIME, o.COMPLETEDTIME, o.TIMESPENTONREQ, o.TITLE, o.DESCRIPTION, o.AUTOCLOSETIME, o.ISPARENT, o.FR_DUETIME, o.RESOLVEDTIME, o.REQUESTTYPEID, o.IMPACTID, o.URGENCYID, o.PRIORITYID, CASE WHEN ds.IsBlank=1 THEN 600 ELSE o.STATUSID END, o.MODEID, o.ISSUECATEGORYID, o.SLAID, o.SITEID, o.CATEGORYID, o.SUBCATEGORYID, o.ITEMID, o.TECHNICIANGROUPID, o.TECHNICIANID, o.ServiceCategoryID, o.UsersupportlocationID, o.ProjectID, o.Contact_number, o.Resolution, o.Reason_for_update, o.Attachment, o.Email_requestid, o.Worklog_hourstaken, o.Worklog_Minutestaken, o.TemplateID, o.Modify_by, o.Modify_on, o.is_unread, o.is_ack_sent, o.WO_Close_mode, o.IsScalated, o.On_Hold_Reason, o.is_duedate_updated, o.isroom_check_task, o.IsYardCheckList, o.User_survey_rating, o.User_survey_comments, o.Is_user_feedback_email_send, o.is_waiting_clrfc, o.sla_violate_alert1, o.sla_violate_alert2
FROM FSS_ServiceDesk_V2.dbo.MIG_CatchupNew ds
JOIN FSS_ServiceDesk.dbo.WorkOrder o ON o.WORKORDERID = ds.WORKORDERID;
SET IDENTITY_INSERT FSS_ServiceDesk_V2.dbo.WorkOrder OFF;
DELETE FROM FSS_ServiceDesk_V2.dbo.MIG_Log WHERE Step='catchup-workorder';
INSERT FSS_ServiceDesk_V2.dbo.MIG_Log(Step,Cnt) SELECT 'catchup-workorder', COUNT(*) FROM FSS_ServiceDesk_V2.dbo.MIG_DeltaSet ds JOIN FSS_ServiceDesk_V2.dbo.WorkOrder n ON n.WORKORDERID=ds.WORKORDERID;
GO

-- ---------- 4. WO_Conversation (fresh Id, capture old->new map) ----------
WHILE 1=1
BEGIN
  MERGE INTO FSS_ServiceDesk_V2.dbo.WO_Conversation AS tgt
  USING (
    SELECT TOP (2000) c.Id AS OldId, c.WOID, c.Conv_To, c.Conv_CC, c.Conv_Title, c.Description, c.Created_By, c.Created_On, c.recieved_emailid
    FROM FSS_ServiceDesk.dbo.WO_Conversation c
    JOIN FSS_ServiceDesk_V2.dbo.MIG_DeltaSet ds ON ds.WORKORDERID = c.WOID
    WHERE NOT EXISTS (SELECT 1 FROM FSS_ServiceDesk_V2.dbo.MIG_ConvIdMap m WHERE m.OldId = c.Id)
  ) AS src
  ON 1 = 0
  WHEN NOT MATCHED THEN
    INSERT (WOID, Conv_To, Conv_CC, Conv_Title, Description, Created_By, Created_On, recieved_emailid)
    VALUES (src.WOID, src.Conv_To, src.Conv_CC, src.Conv_Title, src.Description, src.Created_By, src.Created_On, src.recieved_emailid)
  OUTPUT src.OldId, inserted.Id INTO FSS_ServiceDesk_V2.dbo.MIG_ConvIdMap (OldId, NewId);
  IF @@ROWCOUNT = 0 BREAK;
END
DELETE FROM FSS_ServiceDesk_V2.dbo.MIG_Log WHERE Step='catchup-conversation';
INSERT FSS_ServiceDesk_V2.dbo.MIG_Log(Step,Cnt) SELECT 'catchup-conversation', COUNT(*) FROM FSS_ServiceDesk_V2.dbo.MIG_ConvIdMap;
GO

-- ---------- 5. WO_Conversation_Attachment (remap Conversation_Id) ----------
WHILE 1=1
BEGIN
  MERGE INTO FSS_ServiceDesk_V2.dbo.WO_Conversation_Attachment AS tgt
  USING (
    SELECT TOP (2000) a.Id AS OldId, a.WoId, m.NewId AS NewConvId, a.Attachment_Path, a.Original_Path
    FROM FSS_ServiceDesk.dbo.WO_Conversation_Attachment a
    JOIN FSS_ServiceDesk_V2.dbo.MIG_DeltaSet ds ON ds.WORKORDERID = a.WoId
    JOIN FSS_ServiceDesk_V2.dbo.MIG_ConvIdMap m ON m.OldId = a.Conversation_Id
    WHERE NOT EXISTS (SELECT 1 FROM FSS_ServiceDesk_V2.dbo.MIG_AttachIdMap am WHERE am.OldId = a.Id)
  ) AS src
  ON 1 = 0
  WHEN NOT MATCHED THEN
    INSERT (WoId, Conversation_Id, Attachment_Path, Original_Path)
    VALUES (src.WoId, src.NewConvId, src.Attachment_Path, src.Original_Path)
  OUTPUT src.OldId, inserted.Id INTO FSS_ServiceDesk_V2.dbo.MIG_AttachIdMap (OldId, NewId);
  IF @@ROWCOUNT = 0 BREAK;
END
DELETE FROM FSS_ServiceDesk_V2.dbo.MIG_Log WHERE Step='catchup-conv-attachment';
INSERT FSS_ServiceDesk_V2.dbo.MIG_Log(Step,Cnt) SELECT 'catchup-conv-attachment', COUNT(*) FROM FSS_ServiceDesk_V2.dbo.MIG_AttachIdMap;
GO

-- ---------- 5b. Orphan-attachment AUDIT (must be 0; logged, not silent) ----------
DELETE FROM FSS_ServiceDesk_V2.dbo.MIG_Log WHERE Step IN ('catchup-attach-orphan-nullparent','catchup-attach-orphan-mapmiss');
INSERT FSS_ServiceDesk_V2.dbo.MIG_Log(Step,Cnt)
SELECT 'catchup-attach-orphan-nullparent', COUNT(*)
FROM FSS_ServiceDesk.dbo.WO_Conversation_Attachment a JOIN FSS_ServiceDesk_V2.dbo.MIG_DeltaSet ds ON ds.WORKORDERID = a.WoId
WHERE a.Conversation_Id IS NULL AND NOT EXISTS (SELECT 1 FROM FSS_ServiceDesk_V2.dbo.MIG_AttachIdMap am WHERE am.OldId=a.Id);
INSERT FSS_ServiceDesk_V2.dbo.MIG_Log(Step,Cnt)
SELECT 'catchup-attach-orphan-mapmiss', COUNT(*)
FROM FSS_ServiceDesk.dbo.WO_Conversation_Attachment a JOIN FSS_ServiceDesk_V2.dbo.MIG_DeltaSet ds ON ds.WORKORDERID = a.WoId
WHERE a.Conversation_Id IS NOT NULL
  AND NOT EXISTS (SELECT 1 FROM FSS_ServiceDesk_V2.dbo.MIG_ConvIdMap m  WHERE m.OldId = a.Conversation_Id)
  AND NOT EXISTS (SELECT 1 FROM FSS_ServiceDesk_V2.dbo.MIG_AttachIdMap am WHERE am.OldId = a.Id);
GO

-- ---------- 6. WO_update_history (fresh SLNO) ----------
WHILE 1=1
BEGIN
  MERGE INTO FSS_ServiceDesk_V2.dbo.WO_update_history AS tgt
  USING (
    SELECT TOP (2000) h.SLNO AS OldSLNO, h.WOID, h.Field_name, h.Field_desc, h.Old_value, h.New_nValue, h.Updated_by, h.Updated_on
    FROM FSS_ServiceDesk.dbo.WO_update_history h
    JOIN FSS_ServiceDesk_V2.dbo.MIG_DeltaSet ds ON ds.WORKORDERID = h.WOID
    WHERE NOT EXISTS (SELECT 1 FROM FSS_ServiceDesk_V2.dbo.MIG_HistIdMap m WHERE m.OldSLNO = h.SLNO)
  ) AS src
  ON 1 = 0
  WHEN NOT MATCHED THEN
    INSERT (WOID, Field_name, Field_desc, Old_value, New_nValue, Updated_by, Updated_on)
    VALUES (src.WOID, src.Field_name, src.Field_desc, src.Old_value, src.New_nValue, src.Updated_by, src.Updated_on)
  OUTPUT src.OldSLNO, inserted.SLNO INTO FSS_ServiceDesk_V2.dbo.MIG_HistIdMap (OldSLNO, NewSLNO);
  IF @@ROWCOUNT = 0 BREAK;
END
DELETE FROM FSS_ServiceDesk_V2.dbo.MIG_Log WHERE Step='catchup-update-history';
INSERT FSS_ServiceDesk_V2.dbo.MIG_Log(Step,Cnt) SELECT 'catchup-update-history', COUNT(*) FROM FSS_ServiceDesk_V2.dbo.MIG_HistIdMap;
GO

-- ---------- 7. WO_onhold_history (fresh SLNO) ----------
WHILE 1=1
BEGIN
  MERGE INTO FSS_ServiceDesk_V2.dbo.WO_onhold_history AS tgt
  USING (
    SELECT TOP (2000) h.SLNO AS OldSLNO, h.WOID, h.Hold_start_time, h.Hold_end_time, h.Onhold_by, h.On_Hold_Reason
    FROM FSS_ServiceDesk.dbo.WO_onhold_history h
    JOIN FSS_ServiceDesk_V2.dbo.MIG_DeltaSet ds ON ds.WORKORDERID = h.WOID
    WHERE NOT EXISTS (SELECT 1 FROM FSS_ServiceDesk_V2.dbo.MIG_OnholdIdMap m WHERE m.OldSLNO = h.SLNO)
  ) AS src
  ON 1 = 0
  WHEN NOT MATCHED THEN
    INSERT (WOID, Hold_start_time, Hold_end_time, Onhold_by, On_Hold_Reason)
    VALUES (src.WOID, src.Hold_start_time, src.Hold_end_time, src.Onhold_by, src.On_Hold_Reason)
  OUTPUT src.OldSLNO, inserted.SLNO INTO FSS_ServiceDesk_V2.dbo.MIG_OnholdIdMap (OldSLNO, NewSLNO);
  IF @@ROWCOUNT = 0 BREAK;
END
DELETE FROM FSS_ServiceDesk_V2.dbo.MIG_Log WHERE Step='catchup-onhold-history';
INSERT FSS_ServiceDesk_V2.dbo.MIG_Log(Step,Cnt) SELECT 'catchup-onhold-history', COUNT(*) FROM FSS_ServiceDesk_V2.dbo.MIG_OnholdIdMap;
GO
