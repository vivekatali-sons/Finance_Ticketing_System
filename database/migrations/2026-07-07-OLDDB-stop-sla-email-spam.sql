/* =============================================================================
   2026-07-07  GO-LIVE  |  STOP OLD-SYSTEM SLA EMAIL SPAM
   -----------------------------------------------------------------------------
   *** RUN AGAINST THE OLD DB:  FSS_ServiceDesk  (the legacy ManageEngine DB) ***
   *** DO NOT run against FSS_ServiceDesk_V2. V2 is already clean.            ***

   REQUIRES: db_owner / db_ddladmin (ALTER PROCEDURE) + DELETE on SD_email_message.
             (The app login fss_sd_usr is READ-ONLY on this DB and CANNOT run this.)
   ALSO (sysadmin): disable the SQL Agent job that calls these SPs on a schedule,
             and/or stop the old ManageEngine mail-sender service, so the queued
             backlog stops draining to users.

   WHY (evidence, 2026-07-07):
     - The old system is still running its notification job. sp_send_email_on_sla_
       violation has NO status filter, so it fired "Ticket have breached the SLA"
       emails for ancient CLOSED tickets (#53883, #87662, #88374, ...).
     - 93,539 SLA emails were queued in the last 24h into SD_email_message, which
       holds 3,960,673 rows the old mailer is actively sending to users.
     - V2 (FSS_ServiceDesk_V2) is now the system of record and owns SLA emails via
       usp_FinanceSla_DispatchWarnings (correctly gated). The old system must stop.

   REVERSIBLE: original SP bodies are backed up to MIG_OldSlaSp_Backup; purged mail
     rows are backed up to MIG_SD_email_message_SLA_purged before delete.
   ============================================================================= */
SET NOCOUNT ON;
GO

-- 0. Back up current SP definitions so they can be restored if ever needed
IF OBJECT_ID('dbo.MIG_OldSlaSp_Backup') IS NULL
  CREATE TABLE dbo.MIG_OldSlaSp_Backup (SpName sysname, Definition nvarchar(max), BackedUpAt datetime DEFAULT GETDATE());
INSERT dbo.MIG_OldSlaSp_Backup (SpName, Definition)
SELECT o.name, m.definition
FROM sys.sql_modules m JOIN sys.objects o ON o.object_id = m.object_id
WHERE o.name IN ('sp_send_email_on_sla_violation','sp_send_SLA_warning_notification')
  AND NOT EXISTS (SELECT 1 FROM dbo.MIG_OldSlaSp_Backup b WHERE b.SpName = o.name);
GO

-- 1. Neutralize the SLA notification SPs (stop GENERATING new SLA emails)
ALTER PROCEDURE dbo.sp_send_email_on_sla_violation AS
BEGIN
    SET NOCOUNT ON;
    RETURN;   -- disabled at go-live 2026-07-07: SLA emails now owned by V2
END
GO
ALTER PROCEDURE dbo.sp_send_SLA_warning_notification AS
BEGIN
    SET NOCOUNT ON;
    RETURN;   -- disabled at go-live 2026-07-07: SLA emails now owned by V2
END
GO

-- 2. Purge the ALREADY-QUEUED SLA emails from the mail backlog (stop them sending).
--    Back up first, then delete only the SLA-format rows (leaves other mail intact).
IF OBJECT_ID('dbo.MIG_SD_email_message_SLA_purged') IS NULL
    SELECT * INTO dbo.MIG_SD_email_message_SLA_purged
    FROM dbo.SD_email_message
    WHERE msg_subject LIKE 'Ticket have breached the SLA%'
       OR msg_subject LIKE 'SLA escalation warning%';
ELSE
    INSERT INTO dbo.MIG_SD_email_message_SLA_purged
    SELECT * FROM dbo.SD_email_message
    WHERE (msg_subject LIKE 'Ticket have breached the SLA%' OR msg_subject LIKE 'SLA escalation warning%');

DELETE m FROM dbo.SD_email_message m
WHERE m.msg_subject LIKE 'Ticket have breached the SLA%'
   OR m.msg_subject LIKE 'SLA escalation warning%';
GO

-- 3. Verify
SELECT 'remaining SLA rows in queue' AS Check_,
       COUNT(*) AS Cnt
FROM dbo.SD_email_message
WHERE msg_subject LIKE 'Ticket have breached the SLA%'
   OR msg_subject LIKE 'SLA escalation warning%';
GO
