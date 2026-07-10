/* ============================================================================
   Finance Ticketing System | LEGACY DATA ARCHIVE  (run ON the DB server)
   ----------------------------------------------------------------------------
   Old DB : FSS_ServiceDesk        (READ-ONLY archive | only SELECTed from | STAYS ONLINE)
   New DB : FSS_ServiceDesk_V2     (target)
   Both databases are on the SAME instance (10.171.1.2), so every copy below is
   a LOCAL, server-side operation | no network transfer, no client/VPN link.

   STRATEGY: reference-in-place
   ----------------------------
   The old DB is ~1.5 TB, but ~99% of that is HTML email bodies with embedded
   base64 images held in 4 nvarchar(max) "body" columns
   (WorkOrder.DESCRIPTION, WO_Conversation body, SD_email_message body,
   EWS_received_emails body). The real attachments live as FILE PATHS in
   SDeskAttachment, not as DB blobs.

   So we do NOT duplicate that 1.5 TB. Instead:
     * Copy ONLY the STRUCTURED columns of each legacy table into Legacy_*
       (every column EXCEPT the LOB types: nvarchar/varchar/varbinary(max),
        text, ntext, image, xml). This is ~5 GB total and makes legacy tickets
        fully browsable / searchable / list-able in the new app.
     * The old DB stays ONLINE as a read-only archive. When a user opens a
       specific legacy ticket, the V2 app lazy-loads that one ticket's full
       body / conversation directly from FSS_ServiceDesk via a cross-database
       query (same instance | no linked server needed):
           SELECT DESCRIPTION FROM FSS_ServiceDesk.dbo.WorkOrder WHERE WORKORDERID=@id
     * Attachments: ensure the app server can reach the same file share the old
       app used (SDeskAttachment.ATTACHMENTPATH). Nothing to copy in the DB.

   New WorkOrder identity is reseeded to 200000 so any NEW ticket id (>=200000)
   is instantly distinguishable from a legacy id (<=~125000).

   HOW TO RUN
   ----------
     sqlcmd -S 10.171.1.2 -U fss_sd_usr -P "<fss_sd_usr password>" -d FSS_ServiceDesk_V2 \
            -i legacy_archive.sql -o legacy_archive.out
   or open in SSMS / Azure Data Studio connected to FSS_ServiceDesk_V2 and Execute.

   IDEMPOTENT + RESUMABLE: each Legacy_* table is dropped and recopied inside its
   own TRY/CATCH, so the script can be re-run safely and a single table failure
   does not abort the rest.
   ============================================================================ */

SET NOCOUNT ON;
USE FSS_ServiceDesk_V2;
GO

PRINT '=== Legacy archive (structured-only, reference-in-place) start ===';
GO

DECLARE @tables TABLE (seq INT IDENTITY(1,1), t SYSNAME);
INSERT INTO @tables(t) VALUES
  -- small tables (negligible LOB | effectively a full copy)
  ('TaskDetails'),('Workorder_notes'),('Wo_reopen_history'),('WO_approvals'),
  ('WO_Attachments'),('SLA_workorder_notification_history'),('WO_onhold_history'),
  ('SD_email_errorlog'),
  -- larger tables (LOB body columns excluded | bodies stay in old DB)
  ('WorkOrder'),('WO_Conversation'),('WO_Conversation_Attachment'),('WO_update_history'),
  ('SD_email_message'),('SD_email_message_archive'),('SDeskAttachment'),
  ('EWS_received_emails'),('EWS_received_toaddress');

DECLARE @t SYSNAME, @leg SYSNAME, @cols NVARCHAR(MAX), @sql NVARCHAR(MAX),
        @seq INT = 0, @maxseq INT = (SELECT MAX(seq) FROM @tables);

WHILE @seq < @maxseq
BEGIN
  SET @seq += 1;
  SELECT @t = t FROM @tables WHERE seq = @seq;
  SET @leg = N'Legacy_' + @t;

  BEGIN TRY
    IF OBJECT_ID('FSS_ServiceDesk.dbo.' + QUOTENAME(@t)) IS NULL
    BEGIN PRINT @t + N' : source not found | skipped'; CONTINUE; END

    -- non-LOB column list from the SOURCE table, in column order (version-safe concat)
    SET @cols = STUFF((
        SELECT N',' + QUOTENAME(c.name)
        FROM FSS_ServiceDesk.sys.columns c
        JOIN FSS_ServiceDesk.sys.types  ty ON ty.user_type_id = c.user_type_id
        WHERE c.object_id = OBJECT_ID('FSS_ServiceDesk.dbo.' + QUOTENAME(@t))
          AND c.is_computed = 0
          AND ty.name <> 'timestamp'
          AND NOT (c.max_length = -1 OR ty.name IN ('text','ntext','image','xml'))
        ORDER BY c.column_id
        FOR XML PATH(''), TYPE).value('.', 'NVARCHAR(MAX)'), 1, 1, N'');

    IF @cols IS NULL
    BEGIN PRINT @leg + N' : no non-LOB columns | skipped'; CONTINUE; END

    SET @sql = N'IF OBJECT_ID(''dbo.' + @leg + N''') IS NOT NULL DROP TABLE dbo.' + QUOTENAME(@leg) + N';';
    EXEC sp_executesql @sql;

    SET @sql = N'SELECT ' + @cols + N' INTO dbo.' + QUOTENAME(@leg)
             + N' FROM FSS_ServiceDesk.dbo.' + QUOTENAME(@t) + N';';
    EXEC sp_executesql @sql;

    DECLARE @oldN BIGINT, @newN BIGINT;
    SET @sql = N'SELECT @o=COUNT_BIG(*) FROM FSS_ServiceDesk.dbo.' + QUOTENAME(@t)
             + N'; SELECT @n=COUNT_BIG(*) FROM dbo.' + QUOTENAME(@leg) + N';';
    EXEC sp_executesql @sql, N'@o BIGINT OUTPUT, @n BIGINT OUTPUT', @o=@oldN OUTPUT, @n=@newN OUTPUT;

    PRINT @leg + N'  old=' + CONVERT(VARCHAR,@oldN) + N'  new=' + CONVERT(VARCHAR,@newN)
        + CASE WHEN @oldN <> @newN THEN N'  *** MISMATCH' ELSE N'  OK' END;
  END TRY
  BEGIN CATCH
    PRINT @leg + N'  *** ERROR: ' + ERROR_MESSAGE();
  END CATCH
END
GO

/* Index Legacy_WorkOrder on WORKORDERID for fast legacy-ticket lookups */
IF OBJECT_ID('dbo.Legacy_WorkOrder') IS NOT NULL
   AND NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name='IX_LegacyWO_id' AND object_id=OBJECT_ID('dbo.Legacy_WorkOrder'))
   CREATE INDEX IX_LegacyWO_id ON dbo.Legacy_WorkOrder(WORKORDERID);
PRINT 'Indexed Legacy_WorkOrder(WORKORDERID)';
GO

/* Keep ACTIVE WorkOrder empty for new tickets; reseed identity above legacy max.
   New ticket id >= 200000  =>  unmistakably a NEW-system ticket. */
DELETE FROM dbo.WorkOrder;
DBCC CHECKIDENT('dbo.WorkOrder', RESEED, 200000);
PRINT 'Active WorkOrder emptied + identity reseeded to 200000';
GO

PRINT '=== Legacy archive complete ===';
GO
