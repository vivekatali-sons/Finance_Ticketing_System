-- ============================================================================
-- AR taxonomy re-seed: per-BU sub-categories from docs/24th June/AR Tickets Update 1.xlsx
--   * Replaces 20 flat BU-agnostic AR nodes (deactivated) with 151 per-BU nodes.
--   * Each node carries its own assignee + backup via Finance_TaxonomyOverrideAssignee
--     (new BackupUserId column). Resolver made leave-aware at node level.
-- Idempotent (guarded per node). SectionId 2 = AR.
-- ============================================================================

-- 0. Node-level backup column
IF COL_LENGTH('dbo.Finance_TaxonomyOverrideAssignee','BackupUserId') IS NULL
    ALTER TABLE dbo.Finance_TaxonomyOverrideAssignee ADD BackupUserId BIGINT NULL;
GO

-- 1. Clean slate for AR: remove any prior per-BU AR nodes + their overrides (none have
--    tickets yet), and deactivate the old flat BU-agnostic AR nodes (kept for history).
DELETE o FROM dbo.Finance_TaxonomyOverrideAssignee o
  JOIN dbo.Finance_Taxonomy t ON t.TaxonomyId = o.TaxonomyId
  WHERE t.SectionId = 2 AND t.BusinessUnitId IS NOT NULL;
DELETE FROM dbo.Finance_Taxonomy WHERE SectionId = 2 AND BusinessUnitId IS NOT NULL;
UPDATE dbo.Finance_Taxonomy SET IsActive = 0 WHERE SectionId = 2 AND BusinessUnitId IS NULL;
GO

-- 2. Per-BU AR nodes + node-level assignee/backup (TaxonomyId is a plain PK, assign MAX+1).
DECLARE @tid BIGINT;
SELECT @tid = (SELECT ISNULL(MAX(TaxonomyId),0) FROM dbo.Finance_Taxonomy);
IF @tid < (SELECT ISNULL(MAX(TaxonomyId),0) FROM dbo.Finance_TaxonomyOverrideAssignee)
    SET @tid = (SELECT MAX(TaxonomyId) FROM dbo.Finance_TaxonomyOverrideAssignee);

-- ===== BU ASHO (#1018) =====
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1018 AND MainCatName=N'Issuing Credit Notes' AND SubCatName=N'Back-Charge' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1018,2,N'A',N'Issuing Credit Notes',N'A.1',N'Back-Charge',N'Back-Charge',N'3Days',3,N'Normal',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1015,1016,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1018 AND MainCatName=N'Invoicing' AND SubCatName=N'Back-Charge' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1018,2,N'B',N'Invoicing',N'B.1',N'Back-Charge',N'Back-Charge',N'3Days',3,N'High',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1015,1016,1);
END

-- ===== BU ERAC (#1003) =====
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1003 AND MainCatName=N'Customer Refunds' AND SubCatName=N'Customer Refunds' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1003,2,N'A',N'Customer Refunds',N'A.1',N'Customer Refunds',N'Customer Refunds',N'3Days',3,N'High',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1018,1045,1);
END

-- ===== BU ASOEM (#1016) =====
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1016 AND MainCatName=N'Reporting' AND SubCatName=N'Invoice Summary Report' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1016,2,N'A',N'Reporting',N'A.1',N'Invoice Summary Report',N'Invoice Summary Report',N'2Days',2,N'Normal',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1054,1016,1);
END

-- ===== BU EAC -Al Maha (#1010) =====
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1010 AND MainCatName=N'Allocating and Clearing' AND SubCatName=N'Allocating and Clearing' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1010,2,N'A',N'Allocating and Clearing',N'A.1',N'Allocating and Clearing',N'Allocating and Clearing',N'2Days',2,N'Normal',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1038,1015,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1010 AND MainCatName=N'Collection' AND SubCatName=N'Collection' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1010,2,N'B',N'Collection',N'B.1',N'Collection',N'Collection',N'3Days',3,N'Normal',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1038,1015,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1010 AND MainCatName=N'Invoicing' AND SubCatName=N'Invoicing' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1010,2,N'C',N'Invoicing',N'C.1',N'Invoicing',N'Invoicing',N'2Days',2,N'High',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1038,1015,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1010 AND MainCatName=N'Issuing Credit Notes' AND SubCatName=N'Issuing Credit Notes' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1010,2,N'D',N'Issuing Credit Notes',N'D.1',N'Issuing Credit Notes',N'Issuing Credit Notes',N'3Days',3,N'Normal',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1038,1015,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1010 AND MainCatName=N'Reporting' AND SubCatName=N'Receivable Aging' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1010,2,N'E',N'Reporting',N'E.1',N'Receivable Aging',N'Receivable Aging',N'3Days',3,N'Normal',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1038,1015,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1010 AND MainCatName=N'Statement of Account (SOA)' AND SubCatName=N'Statement of Account (SOA)' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1010,2,N'F',N'Statement of Account (SOA)',N'F.1',N'Statement of Account (SOA)',N'Statement of Account (SOA)',N'5Days',5,N'Normal',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1038,1015,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1010 AND MainCatName=N'Closing AR Period' AND SubCatName=N'Closing AR Period' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1010,2,N'G',N'Closing AR Period',N'G.1',N'Closing AR Period',N'Closing AR Period',N'4Days',4,N'High',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1036,1015,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1010 AND MainCatName=N'Reconciling' AND SubCatName=N'Recon. Gl Vs Aging' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1010,2,N'H',N'Reconciling',N'H.1',N'Recon. Gl Vs Aging',N'Recon. Gl Vs Aging',N'3Days',3,N'Normal',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1036,1038,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1010 AND MainCatName=N'Reconciling' AND SubCatName=N'Recon. Clearing A/C' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1010,2,N'H',N'Reconciling',N'H.2',N'Recon. Clearing A/C',N'Recon. Clearing A/C',N'5Days',5,N'Normal',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1038,1015,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1010 AND MainCatName=N'Customer Creation' AND SubCatName=N'Customer Creation' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1010,2,N'I',N'Customer Creation',N'I.1',N'Customer Creation',N'Customer Creation',N'1Day',1,N'Normal',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1038,1015,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1010 AND MainCatName=N'Queries and Clarifications' AND SubCatName=N'Queries and Clarifications' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1010,2,N'J',N'Queries and Clarifications',N'J.1',N'Queries and Clarifications',N'Queries and Clarifications',N'5Days',5,N'Normal',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1038,1015,1);
END

-- ===== BU EAC -DXB (#1009) =====
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1009 AND MainCatName=N'Allocating and Clearing' AND SubCatName=N'Allocating and Clearing' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1009,2,N'A',N'Allocating and Clearing',N'A.1',N'Allocating and Clearing',N'Allocating and Clearing',N'2Days',2,N'Normal',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1038,1015,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1009 AND MainCatName=N'Collection' AND SubCatName=N'Collection' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1009,2,N'B',N'Collection',N'B.1',N'Collection',N'Collection',N'3Days',3,N'Normal',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1038,1015,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1009 AND MainCatName=N'Invoicing' AND SubCatName=N'Invoicing' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1009,2,N'C',N'Invoicing',N'C.1',N'Invoicing',N'Invoicing',N'2Days',2,N'High',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1038,1015,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1009 AND MainCatName=N'Issuing Credit Notes' AND SubCatName=N'Issuing Credit Notes' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1009,2,N'D',N'Issuing Credit Notes',N'D.1',N'Issuing Credit Notes',N'Issuing Credit Notes',N'3Days',3,N'Normal',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1038,1015,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1009 AND MainCatName=N'Reporting' AND SubCatName=N'Receivable Aging' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1009,2,N'E',N'Reporting',N'E.1',N'Receivable Aging',N'Receivable Aging',N'3Days',3,N'Normal',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1038,1015,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1009 AND MainCatName=N'Statement of Account (SOA)' AND SubCatName=N'Statement of Account (SOA)' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1009,2,N'F',N'Statement of Account (SOA)',N'F.1',N'Statement of Account (SOA)',N'Statement of Account (SOA)',N'5Days',5,N'Normal',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1038,1015,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1009 AND MainCatName=N'Closing AR Period' AND SubCatName=N'Closing AR Period' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1009,2,N'G',N'Closing AR Period',N'G.1',N'Closing AR Period',N'Closing AR Period',N'4Days',4,N'High',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1036,1015,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1009 AND MainCatName=N'Reconciling' AND SubCatName=N'Recon. Gl Vs Aging' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1009,2,N'H',N'Reconciling',N'H.1',N'Recon. Gl Vs Aging',N'Recon. Gl Vs Aging',N'3Days',3,N'Normal',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1036,1038,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1009 AND MainCatName=N'Reconciling' AND SubCatName=N'Recon. Clearing A/C' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1009,2,N'H',N'Reconciling',N'H.2',N'Recon. Clearing A/C',N'Recon. Clearing A/C',N'5Days',5,N'Normal',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1038,1015,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1009 AND MainCatName=N'Customer Creation' AND SubCatName=N'Customer Creation' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1009,2,N'I',N'Customer Creation',N'I.1',N'Customer Creation',N'Customer Creation',N'1Day',1,N'Normal',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1038,1015,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1009 AND MainCatName=N'Queries and Clarifications' AND SubCatName=N'Queries and Clarifications' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1009,2,N'J',N'Queries and Clarifications',N'J.1',N'Queries and Clarifications',N'Queries and Clarifications',N'5Days',5,N'Normal',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1038,1015,1);
END

-- ===== BU EAC -AUH (#1008) =====
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1008 AND MainCatName=N'Allocating and Clearing' AND SubCatName=N'Allocating and Clearing' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1008,2,N'A',N'Allocating and Clearing',N'A.1',N'Allocating and Clearing',N'Allocating and Clearing',N'2Days',2,N'Normal',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1038,1015,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1008 AND MainCatName=N'Collection' AND SubCatName=N'Collection' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1008,2,N'B',N'Collection',N'B.1',N'Collection',N'Collection',N'3Days',3,N'Normal',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1038,1015,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1008 AND MainCatName=N'Invoicing' AND SubCatName=N'Invoicing' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1008,2,N'C',N'Invoicing',N'C.1',N'Invoicing',N'Invoicing',N'2Days',2,N'High',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1038,1015,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1008 AND MainCatName=N'Issuing Credit Notes' AND SubCatName=N'Issuing Credit Notes' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1008,2,N'D',N'Issuing Credit Notes',N'D.1',N'Issuing Credit Notes',N'Issuing Credit Notes',N'3Days',3,N'Normal',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1038,1015,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1008 AND MainCatName=N'Reporting' AND SubCatName=N'Receivable Aging' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1008,2,N'E',N'Reporting',N'E.1',N'Receivable Aging',N'Receivable Aging',N'3Days',3,N'Normal',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1038,1015,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1008 AND MainCatName=N'Statement of Account (SOA)' AND SubCatName=N'Statement of Account (SOA)' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1008,2,N'F',N'Statement of Account (SOA)',N'F.1',N'Statement of Account (SOA)',N'Statement of Account (SOA)',N'5Days',5,N'Normal',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1038,1015,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1008 AND MainCatName=N'Closing AR Period' AND SubCatName=N'Closing AR Period' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1008,2,N'G',N'Closing AR Period',N'G.1',N'Closing AR Period',N'Closing AR Period',N'4Days',4,N'High',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1036,1015,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1008 AND MainCatName=N'Reconciling' AND SubCatName=N'Recon. Gl Vs Aging' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1008,2,N'H',N'Reconciling',N'H.1',N'Recon. Gl Vs Aging',N'Recon. Gl Vs Aging',N'3Days',3,N'Normal',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1036,1038,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1008 AND MainCatName=N'Reconciling' AND SubCatName=N'Recon. Clearing A/C' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1008,2,N'H',N'Reconciling',N'H.2',N'Recon. Clearing A/C',N'Recon. Clearing A/C',N'5Days',5,N'Normal',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1038,1015,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1008 AND MainCatName=N'Customer Creation' AND SubCatName=N'Customer Creation' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1008,2,N'I',N'Customer Creation',N'I.1',N'Customer Creation',N'Customer Creation',N'1Day',1,N'Normal',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1038,1015,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1008 AND MainCatName=N'Queries and Clarifications' AND SubCatName=N'Queries and Clarifications' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1008,2,N'J',N'Queries and Clarifications',N'J.1',N'Queries and Clarifications',N'Queries and Clarifications',N'5Days',5,N'Normal',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1038,1015,1);
END

-- ===== BU EAI (#1007) =====
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1007 AND MainCatName=N'Allocating and Clearing' AND SubCatName=N'Allocating and Clearing' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1007,2,N'A',N'Allocating and Clearing',N'A.1',N'Allocating and Clearing',N'Allocating and Clearing',N'2Days',2,N'Normal',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1054,1016,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1007 AND MainCatName=N'Collection' AND SubCatName=N'Collection' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1007,2,N'B',N'Collection',N'B.1',N'Collection',N'Collection',N'3Days',3,N'Normal',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1054,1015,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1007 AND MainCatName=N'Invoicing' AND SubCatName=N'Invoicing' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1007,2,N'C',N'Invoicing',N'C.1',N'Invoicing',N'Invoicing',N'2Days',2,N'High',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1054,1016,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1007 AND MainCatName=N'Issuing Credit Notes' AND SubCatName=N'Issuing Credit Notes' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1007,2,N'D',N'Issuing Credit Notes',N'D.1',N'Issuing Credit Notes',N'Issuing Credit Notes',N'3Days',3,N'Normal',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1054,1016,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1007 AND MainCatName=N'Reporting' AND SubCatName=N'Receivable Aging' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1007,2,N'E',N'Reporting',N'E.1',N'Receivable Aging',N'Receivable Aging',N'3Days',3,N'Normal',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1054,1016,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1007 AND MainCatName=N'Reporting' AND SubCatName=N'Customer Summary Report' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1007,2,N'E',N'Reporting',N'E.2',N'Customer Summary Report',N'Customer Summary Report',N'3Days',3,N'Normal',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1054,1016,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1007 AND MainCatName=N'Reviewing / Approving / Confirming' AND SubCatName=N'Approving Invoice' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1007,2,N'F',N'Reviewing / Approving / Confirming',N'F.1',N'Approving Invoice',N'Approving Invoice',N'1Day',1,N'High',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1036,1016,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1007 AND MainCatName=N'Closing AR Period' AND SubCatName=N'Closing AR Period' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1007,2,N'G',N'Closing AR Period',N'G.1',N'Closing AR Period',N'Closing AR Period',N'4Days',4,N'High',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1036,1016,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1007 AND MainCatName=N'Reconciling' AND SubCatName=N'Recon. Gl Vs Aging' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1007,2,N'H',N'Reconciling',N'H.1',N'Recon. Gl Vs Aging',N'Recon. Gl Vs Aging',N'3Days',3,N'Normal',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1036,1016,1);
END

-- ===== BU ASOS (#1015) =====
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1015 AND MainCatName=N'Issuing Credit Notes' AND SubCatName=N'Issuing Credit Notes' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1015,2,N'A',N'Issuing Credit Notes',N'A.1',N'Issuing Credit Notes',N'Issuing Credit Notes',N'3Days',3,N'Normal',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1054,1016,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1015 AND MainCatName=N'Reporting' AND SubCatName=N'Invoice Summary Report' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1015,2,N'B',N'Reporting',N'B.1',N'Invoice Summary Report',N'Invoice Summary Report',N'2Days',2,N'Normal',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1054,1016,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1015 AND MainCatName=N'Invoicing' AND SubCatName=N'Invoicing' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1015,2,N'C',N'Invoicing',N'C.1',N'Invoicing',N'Invoicing',N'2Days',2,N'High',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1054,1016,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1015 AND MainCatName=N'Reviewing / Approving / Confirming' AND SubCatName=N'ICV Approving' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1015,2,N'D',N'Reviewing / Approving / Confirming',N'D.1',N'ICV Approving',N'ICV Approving',N'1Day',1,N'High',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1036,1016,1);
END

-- ===== BU ASCI (#1006) =====
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1006 AND MainCatName=N'Statement of Account (SOA)' AND SubCatName=N'Statement of Account (SOA)' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1006,2,N'A',N'Statement of Account (SOA)',N'A.1',N'Statement of Account (SOA)',N'Statement of Account (SOA)',N'5Days',5,N'Normal',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1015,1016,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1006 AND MainCatName=N'Reporting' AND SubCatName=N'Receivable Aging' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1006,2,N'B',N'Reporting',N'B.1',N'Receivable Aging',N'Receivable Aging',N'3Days',3,N'Normal',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1015,1016,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1006 AND MainCatName=N'Reviewing / Approving / Confirming' AND SubCatName=N'Approving Invoice' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1006,2,N'C',N'Reviewing / Approving / Confirming',N'C.1',N'Approving Invoice',N'Approving Invoice',N'1Day',1,N'High',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1036,1016,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1006 AND MainCatName=N'Closing AR Period' AND SubCatName=N'Closing AR Period' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1006,2,N'D',N'Closing AR Period',N'D.1',N'Closing AR Period',N'Closing AR Period',N'4Days',4,N'High',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1036,1016,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1006 AND MainCatName=N'Reconciling' AND SubCatName=N'Reconciling' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1006,2,N'E',N'Reconciling',N'E.1',N'Reconciling',N'Reconciling',N'3Days',3,N'Normal',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1036,1016,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1006 AND MainCatName=N'Reconciling' AND SubCatName=N'Recon. Clearing A/C' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1006,2,N'E',N'Reconciling',N'E.2',N'Recon. Clearing A/C',N'Recon. Clearing A/C',N'5Days',5,N'Normal',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1015,1016,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1006 AND MainCatName=N'Customer Creation' AND SubCatName=N'Customer Creation' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1006,2,N'F',N'Customer Creation',N'F.1',N'Customer Creation',N'Customer Creation',N'1Day',1,N'High',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1015,1016,1);
END

-- ===== BU ASCC (#1005) =====
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1005 AND MainCatName=N'Collection' AND SubCatName=N'Collection' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1005,2,N'A',N'Collection',N'A.1',N'Collection',N'Collection',N'3Days',3,N'Normal',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1015,1016,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1005 AND MainCatName=N'Invoicing' AND SubCatName=N'Back-Charge' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1005,2,N'B',N'Invoicing',N'B.1',N'Back-Charge',N'Back-Charge',N'3Days',3,N'High',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1015,1016,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1005 AND MainCatName=N'Issuing Credit Notes' AND SubCatName=N'Back-Charge' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1005,2,N'C',N'Issuing Credit Notes',N'C.1',N'Back-Charge',N'Back-Charge',N'3Days',3,N'Normal',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1015,1016,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1005 AND MainCatName=N'Reviewing / Approving / Confirming' AND SubCatName=N'Approving Invoice' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1005,2,N'D',N'Reviewing / Approving / Confirming',N'D.1',N'Approving Invoice',N'Approving Invoice',N'1Day',1,N'High',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1036,1016,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1005 AND MainCatName=N'Closing AR Period' AND SubCatName=N'Closing AR Period' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1005,2,N'E',N'Closing AR Period',N'E.1',N'Closing AR Period',N'Closing AR Period',N'4Days',4,N'High',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1036,1016,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1005 AND MainCatName=N'Reconciling' AND SubCatName=N'Reconciling' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1005,2,N'F',N'Reconciling',N'F.1',N'Reconciling',N'Reconciling',N'3Days',3,N'Normal',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1036,1016,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1005 AND MainCatName=N'Reconciling' AND SubCatName=N'Recon. Clearing A/C' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1005,2,N'F',N'Reconciling',N'F.2',N'Recon. Clearing A/C',N'Recon. Clearing A/C',N'5Days',5,N'Normal',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1015,1016,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1005 AND MainCatName=N'Customer Creation' AND SubCatName=N'Customer Creation' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1005,2,N'G',N'Customer Creation',N'G.1',N'Customer Creation',N'Customer Creation',N'1Day',1,N'High',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1015,1016,1);
END

-- ===== BU ASMEF (#1014) =====
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1014 AND MainCatName=N'Allocating and Clearing' AND SubCatName=N'Allocating and Clearing' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1014,2,N'A',N'Allocating and Clearing',N'A.1',N'Allocating and Clearing',N'Allocating and Clearing',N'2Days',2,N'Normal',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1054,1016,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1014 AND MainCatName=N'Collection' AND SubCatName=N'Collection' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1014,2,N'B',N'Collection',N'B.1',N'Collection',N'Collection',N'3Days',3,N'Normal',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1054,1015,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1014 AND MainCatName=N'Invoicing' AND SubCatName=N'Back-Charge' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1014,2,N'C',N'Invoicing',N'C.1',N'Back-Charge',N'Back-Charge',N'3Days',3,N'High',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1015,1016,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1014 AND MainCatName=N'Invoicing' AND SubCatName=N'Invoicing' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1014,2,N'C',N'Invoicing',N'C.2',N'Invoicing',N'Invoicing',N'2Days',2,N'High',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1054,1016,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1014 AND MainCatName=N'Issuing Credit Notes' AND SubCatName=N'Back-Charge' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1014,2,N'D',N'Issuing Credit Notes',N'D.1',N'Back-Charge',N'Back-Charge',N'3Days',3,N'Normal',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1015,1016,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1014 AND MainCatName=N'Issuing Credit Notes' AND SubCatName=N'Issuing Credit Notes' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1014,2,N'D',N'Issuing Credit Notes',N'D.2',N'Issuing Credit Notes',N'Issuing Credit Notes',N'3Days',3,N'Normal',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1054,1016,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1014 AND MainCatName=N'Reporting' AND SubCatName=N'Receivable Aging' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1014,2,N'E',N'Reporting',N'E.1',N'Receivable Aging',N'Receivable Aging',N'3Days',3,N'Normal',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1054,1016,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1014 AND MainCatName=N'Reporting' AND SubCatName=N'Customer Summary Report' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1014,2,N'E',N'Reporting',N'E.2',N'Customer Summary Report',N'Customer Summary Report',N'3Days',3,N'Normal',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1054,1016,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1014 AND MainCatName=N'Statement of Account (SOA)' AND SubCatName=N'Statement of Account (SOA)' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1014,2,N'F',N'Statement of Account (SOA)',N'F.1',N'Statement of Account (SOA)',N'Statement of Account (SOA)',N'5Days',5,N'Normal',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1054,1016,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1014 AND MainCatName=N'Reviewing / Approving / Confirming' AND SubCatName=N'Approving Invoice' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1014,2,N'G',N'Reviewing / Approving / Confirming',N'G.1',N'Approving Invoice',N'Approving Invoice',N'1Day',1,N'High',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1036,1016,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1014 AND MainCatName=N'Closing AR Period' AND SubCatName=N'Closing AR Period' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1014,2,N'H',N'Closing AR Period',N'H.1',N'Closing AR Period',N'Closing AR Period',N'4Days',4,N'High',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1036,1016,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1014 AND MainCatName=N'Reconciling' AND SubCatName=N'Recon. Gl Vs Aging' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1014,2,N'I',N'Reconciling',N'I.1',N'Recon. Gl Vs Aging',N'Recon. Gl Vs Aging',N'3Days',3,N'Normal',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1036,1016,1);
END

-- ===== BU ASRE (#1004) =====
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1004 AND MainCatName=N'Allocating and Clearing' AND SubCatName=N'Allocating and Clearing' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1004,2,N'A',N'Allocating and Clearing',N'A.1',N'Allocating and Clearing',N'Allocating and Clearing',N'2Days',2,N'Normal',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1016,1015,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1004 AND MainCatName=N'Collection' AND SubCatName=N'Collection' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1004,2,N'B',N'Collection',N'B.1',N'Collection',N'Collection',N'3Days',3,N'Normal',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1016,1015,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1004 AND MainCatName=N'Customer Refunds' AND SubCatName=N'Customer Refunds' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1004,2,N'C',N'Customer Refunds',N'C.1',N'Customer Refunds',N'Customer Refunds',N'3Days',3,N'High',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1016,1015,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1004 AND MainCatName=N'NOQODI Top Up' AND SubCatName=N'NOQODI Top Up' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1004,2,N'D',N'NOQODI Top Up',N'D.1',N'NOQODI Top Up',N'NOQODI Top Up',N'2Days',2,N'High',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1016,1015,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1004 AND MainCatName=N'Invoicing' AND SubCatName=N'Back-Charge' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1004,2,N'E',N'Invoicing',N'E.1',N'Back-Charge',N'Back-Charge',N'3Days',3,N'High',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1015,1016,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1004 AND MainCatName=N'Invoicing' AND SubCatName=N'Invoicing' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1004,2,N'E',N'Invoicing',N'E.2',N'Invoicing',N'Invoicing',N'2Days',2,N'High',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1016,1015,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1004 AND MainCatName=N'Issuing Credit Notes' AND SubCatName=N'Issuing Credit Notes' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1004,2,N'F',N'Issuing Credit Notes',N'F.1',N'Issuing Credit Notes',N'Issuing Credit Notes',N'3Days',3,N'Normal',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1016,1015,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1004 AND MainCatName=N'Customer Creation' AND SubCatName=N'Customer Creation' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1004,2,N'G',N'Customer Creation',N'G.1',N'Customer Creation',N'Customer Creation',N'1Day',1,N'Normal',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1016,1015,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1004 AND MainCatName=N'Payment Calculation' AND SubCatName=N'Payment Calculation' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1004,2,N'H',N'Payment Calculation',N'H.1',N'Payment Calculation',N'Payment Calculation',N'1Day',1,N'High',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1016,1015,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1004 AND MainCatName=N'Staff Recovery' AND SubCatName=N'Staff Recovery' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1004,2,N'I',N'Staff Recovery',N'I.1',N'Staff Recovery',N'Staff Recovery',N'1Day',1,N'Normal',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1016,1015,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1004 AND MainCatName=N'Reporting' AND SubCatName=N'Receivable Aging' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1004,2,N'J',N'Reporting',N'J.1',N'Receivable Aging',N'Receivable Aging',N'3Days',3,N'Normal',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1016,1015,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1004 AND MainCatName=N'Statement of Account (SOA)' AND SubCatName=N'Statement of Account (SOA)' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1004,2,N'K',N'Statement of Account (SOA)',N'K.1',N'Statement of Account (SOA)',N'Statement of Account (SOA)',N'5Days',5,N'Normal',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1016,1015,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1004 AND MainCatName=N'Tenancy Termination' AND SubCatName=N'Tenancy Termination' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1004,2,N'L',N'Tenancy Termination',N'L.1',N'Tenancy Termination',N'Tenancy Termination',N'3Days',3,N'High',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1016,1015,1);
END

-- ===== BU GSMD (#1013) =====
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1013 AND MainCatName=N'Allocating and Clearing' AND SubCatName=N'Allocating and Clearing' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1013,2,N'A',N'Allocating and Clearing',N'A.1',N'Allocating and Clearing',N'Allocating and Clearing',N'2Days',2,N'Normal',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1018,1036,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1013 AND MainCatName=N'Collection' AND SubCatName=N'Collection' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1013,2,N'B',N'Collection',N'B.1',N'Collection',N'Collection',N'3Days',3,N'Normal',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1018,1036,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1013 AND MainCatName=N'Customer Refunds' AND SubCatName=N'Customer Refunds' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1013,2,N'C',N'Customer Refunds',N'C.1',N'Customer Refunds',N'Customer Refunds',N'3Days',3,N'High',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1045,1018,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1013 AND MainCatName=N'Finance Confirmation' AND SubCatName=N'Finance Confirmation' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1013,2,N'D',N'Finance Confirmation',N'D.1',N'Finance Confirmation',N'Finance Confirmation',N'2Days',2,N'High',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1018,1016,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1013 AND MainCatName=N'Invoicing' AND SubCatName=N'Back-Charge' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1013,2,N'E',N'Invoicing',N'E.1',N'Back-Charge',N'Back-Charge',N'3Days',3,N'High',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1015,1016,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1013 AND MainCatName=N'Issuing Credit Notes' AND SubCatName=N'Issuing Credit Notes' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1013,2,N'F',N'Issuing Credit Notes',N'F.1',N'Issuing Credit Notes',N'Issuing Credit Notes',N'3Days',3,N'Normal',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1018,1036,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1013 AND MainCatName=N'Issuing Credit Notes' AND SubCatName=N'Back-Charge' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1013,2,N'F',N'Issuing Credit Notes',N'F.2',N'Back-Charge',N'Back-Charge',N'3Days',3,N'High',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1015,1016,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1013 AND MainCatName=N'Jornal Voucher' AND SubCatName=N'Customer''s Balance Trans.' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1013,2,N'G',N'Jornal Voucher',N'G.1',N'Customer''s Balance Trans.',N'Customer''s Balance Trans.',N'2Days',2,N'High',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1018,1016,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1013 AND MainCatName=N'Mortgage Upload / Release' AND SubCatName=N'Mortgage Upload / Release' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1013,2,N'H',N'Mortgage Upload / Release',N'H.1',N'Mortgage Upload / Release',N'Mortgage Upload / Release',N'2Days',2,N'High',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1018,1036,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1013 AND MainCatName=N'Payment Calculation' AND SubCatName=N'Collection Incentives Cal.' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1013,2,N'I',N'Payment Calculation',N'I.1',N'Collection Incentives Cal.',N'Collection Incentives Cal.',N'5Days',5,N'Normal',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1036,1016,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1013 AND MainCatName=N'Payment Calculation' AND SubCatName=N'PDC Calculation' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1013,2,N'I',N'Payment Calculation',N'I.2',N'PDC Calculation',N'PDC Calculation',N'1Day',1,N'High',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1018,1016,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1013 AND MainCatName=N'Payment Calculation' AND SubCatName=N'Early Settlement Cal.' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1013,2,N'I',N'Payment Calculation',N'I.3',N'Early Settlement Cal.',N'Early Settlement Cal.',N'3Days',3,N'Normal',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1018,1036,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1013 AND MainCatName=N'Reconciling' AND SubCatName=N'Recon. Gl Vs Aging' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1013,2,N'J',N'Reconciling',N'J.1',N'Recon. Gl Vs Aging',N'Recon. Gl Vs Aging',N'3Days',3,N'Normal',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1036,1016,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1013 AND MainCatName=N'Reporting' AND SubCatName=N'Receivable Aging' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1013,2,N'K',N'Reporting',N'K.1',N'Receivable Aging',N'Receivable Aging',N'3Days',3,N'High',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1036,1018,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1013 AND MainCatName=N'Reporting' AND SubCatName=N'Credit Bal. Analysis' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1013,2,N'K',N'Reporting',N'K.3',N'Credit Bal. Analysis',N'Credit Bal. Analysis',N'7Days',7,N'Normal',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1036,1018,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1013 AND MainCatName=N'Reporting' AND SubCatName=N'Expected PDC Collection' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1013,2,N'K',N'Reporting',N'K.4',N'Expected PDC Collection',N'Expected PDC Collection',N'3Days',3,N'Normal',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1036,1018,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1013 AND MainCatName=N'Reviewing / Approving / Confirming' AND SubCatName=N'Approving Customer''s Refund' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1013,2,N'L',N'Reviewing / Approving / Confirming',N'L.1',N'Approving Customer''s Refund',N'Approving Customer''s Refund',N'1Day',1,N'High',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1036,1016,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1013 AND MainCatName=N'Reviewing / Approving / Confirming' AND SubCatName=N'Approving Early Settlement' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1013,2,N'L',N'Reviewing / Approving / Confirming',N'L.2',N'Approving Early Settlement',N'Approving Early Settlement',N'1Day',1,N'High',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1036,1016,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1013 AND MainCatName=N'Reviewing / Approving / Confirming' AND SubCatName=N'Approving Invoice' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1013,2,N'L',N'Reviewing / Approving / Confirming',N'L.3',N'Approving Invoice',N'Approving Invoice',N'1Day',1,N'High',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1036,1016,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1013 AND MainCatName=N'Statement of Account (SOA)' AND SubCatName=N'Statement of Account (SOA)' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1013,2,N'M',N'Statement of Account (SOA)',N'M.1',N'Statement of Account (SOA)',N'Statement of Account (SOA)',N'5Days',5,N'Normal',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1018,1036,1);
END

-- ===== BU IEMM (#1012) =====
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1012 AND MainCatName=N'Allocating and Clearing' AND SubCatName=N'Allocating and Clearing' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1012,2,N'A',N'Allocating and Clearing',N'A.1',N'Allocating and Clearing',N'Allocating and Clearing',N'2Days',2,N'Normal',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1018,1036,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1012 AND MainCatName=N'Collection' AND SubCatName=N'Collection' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1012,2,N'B',N'Collection',N'B.1',N'Collection',N'Collection',N'3Days',3,N'Normal',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1018,1036,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1012 AND MainCatName=N'Customer Refunds' AND SubCatName=N'Customer Refunds' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1012,2,N'C',N'Customer Refunds',N'C.1',N'Customer Refunds',N'Customer Refunds',N'3Days',3,N'High',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1045,1018,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1012 AND MainCatName=N'Finance Confirmation' AND SubCatName=N'Finance Confirmation' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1012,2,N'D',N'Finance Confirmation',N'D.1',N'Finance Confirmation',N'Finance Confirmation',N'2Days',2,N'High',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1018,1016,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1012 AND MainCatName=N'Invoicing' AND SubCatName=N'Back-Charge' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1012,2,N'E',N'Invoicing',N'E.1',N'Back-Charge',N'Back-Charge',N'3Days',3,N'High',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1015,1016,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1012 AND MainCatName=N'Issuing Credit Notes' AND SubCatName=N'Issuing Credit Notes' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1012,2,N'F',N'Issuing Credit Notes',N'F.1',N'Issuing Credit Notes',N'Issuing Credit Notes',N'3Days',3,N'Normal',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1018,1036,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1012 AND MainCatName=N'Issuing Credit Notes' AND SubCatName=N'Back-Charge' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1012,2,N'F',N'Issuing Credit Notes',N'F.2',N'Back-Charge',N'Back-Charge',N'3Days',3,N'High',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1015,1016,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1012 AND MainCatName=N'Jornal Voucher' AND SubCatName=N'Customer''s Balance Trans.' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1012,2,N'G',N'Jornal Voucher',N'G.1',N'Customer''s Balance Trans.',N'Customer''s Balance Trans.',N'2Days',2,N'High',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1018,1016,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1012 AND MainCatName=N'Mortgage Upload / Release' AND SubCatName=N'Mortgage Upload / Release' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1012,2,N'H',N'Mortgage Upload / Release',N'H.1',N'Mortgage Upload / Release',N'Mortgage Upload / Release',N'2Days',2,N'High',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1018,1036,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1012 AND MainCatName=N'Payment Calculation' AND SubCatName=N'Collection Incentives Cal.' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1012,2,N'I',N'Payment Calculation',N'I.1',N'Collection Incentives Cal.',N'Collection Incentives Cal.',N'5Days',5,N'Normal',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1036,1016,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1012 AND MainCatName=N'Payment Calculation' AND SubCatName=N'PDC Calculation' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1012,2,N'I',N'Payment Calculation',N'I.2',N'PDC Calculation',N'PDC Calculation',N'1Day',1,N'High',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1018,1016,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1012 AND MainCatName=N'Payment Calculation' AND SubCatName=N'Early Settlement Cal.' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1012,2,N'I',N'Payment Calculation',N'I.3',N'Early Settlement Cal.',N'Early Settlement Cal.',N'3Days',3,N'Normal',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1018,1036,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1012 AND MainCatName=N'Reconciling' AND SubCatName=N'Recon. Gl Vs Aging' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1012,2,N'J',N'Reconciling',N'J.1',N'Recon. Gl Vs Aging',N'Recon. Gl Vs Aging',N'3Days',3,N'Normal',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1036,1016,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1012 AND MainCatName=N'Reporting' AND SubCatName=N'Receivable Aging' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1012,2,N'K',N'Reporting',N'K.1',N'Receivable Aging',N'Receivable Aging',N'3Days',3,N'High',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1036,1018,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1012 AND MainCatName=N'Reporting' AND SubCatName=N'Credit Bal. Analysis' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1012,2,N'K',N'Reporting',N'K.3',N'Credit Bal. Analysis',N'Credit Bal. Analysis',N'7Days',7,N'Normal',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1036,1018,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1012 AND MainCatName=N'Reporting' AND SubCatName=N'Expected PDC Collection' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1012,2,N'K',N'Reporting',N'K.4',N'Expected PDC Collection',N'Expected PDC Collection',N'3Days',3,N'Normal',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1036,1018,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1012 AND MainCatName=N'Reviewing / Approving / Confirming' AND SubCatName=N'Approving Customer''s Refund' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1012,2,N'L',N'Reviewing / Approving / Confirming',N'L.1',N'Approving Customer''s Refund',N'Approving Customer''s Refund',N'1Day',1,N'High',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1036,1016,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1012 AND MainCatName=N'Reviewing / Approving / Confirming' AND SubCatName=N'Approving Early Settlement' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1012,2,N'L',N'Reviewing / Approving / Confirming',N'L.2',N'Approving Early Settlement',N'Approving Early Settlement',N'1Day',1,N'High',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1036,1016,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1012 AND MainCatName=N'Reviewing / Approving / Confirming' AND SubCatName=N'Approving Invoice' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1012,2,N'L',N'Reviewing / Approving / Confirming',N'L.3',N'Approving Invoice',N'Approving Invoice',N'1Day',1,N'High',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1036,1016,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1012 AND MainCatName=N'Statement of Account (SOA)' AND SubCatName=N'Statement of Account (SOA)' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1012,2,N'M',N'Statement of Account (SOA)',N'M.1',N'Statement of Account (SOA)',N'Statement of Account (SOA)',N'5Days',5,N'Normal',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1018,1036,1);
END

-- ===== BU ASMD (#1011) =====
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1011 AND MainCatName=N'Allocating and Clearing' AND SubCatName=N'Allocating and Clearing' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1011,2,N'A',N'Allocating and Clearing',N'A.1',N'Allocating and Clearing',N'Allocating and Clearing',N'2Days',2,N'Normal',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1018,1036,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1011 AND MainCatName=N'Collection' AND SubCatName=N'Collection' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1011,2,N'B',N'Collection',N'B.1',N'Collection',N'Collection',N'3Days',3,N'Normal',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1018,1036,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1011 AND MainCatName=N'Customer Refunds' AND SubCatName=N'Customer Refunds' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1011,2,N'C',N'Customer Refunds',N'C.1',N'Customer Refunds',N'Customer Refunds',N'3Days',3,N'High',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1045,1018,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1011 AND MainCatName=N'Finance Confirmation' AND SubCatName=N'Finance Confirmation' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1011,2,N'D',N'Finance Confirmation',N'D.1',N'Finance Confirmation',N'Finance Confirmation',N'2Days',2,N'High',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1018,1016,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1011 AND MainCatName=N'Invoicing' AND SubCatName=N'Back-Charge' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1011,2,N'E',N'Invoicing',N'E.1',N'Back-Charge',N'Back-Charge',N'3Days',3,N'High',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1015,1016,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1011 AND MainCatName=N'Issuing Credit Notes' AND SubCatName=N'Issuing Credit Notes' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1011,2,N'F',N'Issuing Credit Notes',N'F.1',N'Issuing Credit Notes',N'Issuing Credit Notes',N'3Days',3,N'Normal',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1018,1036,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1011 AND MainCatName=N'Issuing Credit Notes' AND SubCatName=N'Back-Charge' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1011,2,N'F',N'Issuing Credit Notes',N'F.2',N'Back-Charge',N'Back-Charge',N'3Days',3,N'High',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1015,1016,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1011 AND MainCatName=N'Jornal Voucher' AND SubCatName=N'Customer''s Balance Trans.' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1011,2,N'G',N'Jornal Voucher',N'G.1',N'Customer''s Balance Trans.',N'Customer''s Balance Trans.',N'2Days',2,N'High',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1018,1016,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1011 AND MainCatName=N'Mortgage Upload / Release' AND SubCatName=N'Mortgage Upload / Release' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1011,2,N'H',N'Mortgage Upload / Release',N'H.1',N'Mortgage Upload / Release',N'Mortgage Upload / Release',N'2Days',2,N'High',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1018,1036,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1011 AND MainCatName=N'Payment Calculation' AND SubCatName=N'Collection Incentives Cal.' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1011,2,N'I',N'Payment Calculation',N'I.1',N'Collection Incentives Cal.',N'Collection Incentives Cal.',N'5Days',5,N'Normal',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1036,1016,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1011 AND MainCatName=N'Payment Calculation' AND SubCatName=N'PDC Calculation' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1011,2,N'I',N'Payment Calculation',N'I.2',N'PDC Calculation',N'PDC Calculation',N'1Day',1,N'High',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1018,1016,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1011 AND MainCatName=N'Payment Calculation' AND SubCatName=N'Early Settlement Cal.' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1011,2,N'I',N'Payment Calculation',N'I.3',N'Early Settlement Cal.',N'Early Settlement Cal.',N'3Days',3,N'Normal',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1018,1036,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1011 AND MainCatName=N'Reconciling' AND SubCatName=N'Recon. Gl Vs Aging' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1011,2,N'J',N'Reconciling',N'J.1',N'Recon. Gl Vs Aging',N'Recon. Gl Vs Aging',N'3Days',3,N'Normal',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1036,1016,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1011 AND MainCatName=N'Reporting' AND SubCatName=N'Receivable Aging' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1011,2,N'K',N'Reporting',N'K.1',N'Receivable Aging',N'Receivable Aging',N'3Days',3,N'High',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1036,1018,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1011 AND MainCatName=N'Reporting' AND SubCatName=N'Quarterly AVME Report' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1011,2,N'K',N'Reporting',N'K.2',N'Quarterly AVME Report',N'Quarterly AVME Report',N'5Days',5,N'Normal',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1036,1018,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1011 AND MainCatName=N'Reporting' AND SubCatName=N'Credit Bal. Analysis' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1011,2,N'K',N'Reporting',N'K.3',N'Credit Bal. Analysis',N'Credit Bal. Analysis',N'7Days',7,N'Normal',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1036,1018,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1011 AND MainCatName=N'Reporting' AND SubCatName=N'Expected PDC Collection' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1011,2,N'K',N'Reporting',N'K.4',N'Expected PDC Collection',N'Expected PDC Collection',N'3Days',3,N'Normal',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1036,1018,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1011 AND MainCatName=N'Reviewing / Approving / Confirming' AND SubCatName=N'Approving Customer''s Refund' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1011,2,N'L',N'Reviewing / Approving / Confirming',N'L.1',N'Approving Customer''s Refund',N'Approving Customer''s Refund',N'1Day',1,N'High',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1036,1016,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1011 AND MainCatName=N'Reviewing / Approving / Confirming' AND SubCatName=N'Approving Early Settlement' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1011,2,N'L',N'Reviewing / Approving / Confirming',N'L.2',N'Approving Early Settlement',N'Approving Early Settlement',N'1Day',1,N'High',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1036,1016,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1011 AND MainCatName=N'Reviewing / Approving / Confirming' AND SubCatName=N'Approving Invoice' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1011,2,N'L',N'Reviewing / Approving / Confirming',N'L.3',N'Approving Invoice',N'Approving Invoice',N'1Day',1,N'High',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1036,1016,1);
END
IF NOT EXISTS(SELECT 1 FROM dbo.Finance_Taxonomy WHERE SectionId=2 AND BusinessUnitId=1011 AND MainCatName=N'Statement of Account (SOA)' AND SubCatName=N'Statement of Account (SOA)' AND IsActive=1)
BEGIN
  SET @tid = @tid + 1;
  INSERT INTO dbo.Finance_Taxonomy (TaxonomyId,BusinessUnitId,SectionId,MainCatCode,MainCatName,SubCatCode,SubCatName,ItemName,SlaText,SlaDays,Priority,AttachmentsRequired,IsActive)
  VALUES (@tid,1011,2,N'M',N'Statement of Account (SOA)',N'M.1',N'Statement of Account (SOA)',N'Statement of Account (SOA)',N'5Days',5,N'Normal',0,1);
  INSERT INTO dbo.Finance_TaxonomyOverrideAssignee (TaxonomyId,AssigneeUserId,BackupUserId,IsActive) VALUES (@tid,1018,1036,1);
END
GO

-- 3. Resolver: make node-level override leave-aware (primary -> backup when on leave).
--    Preserves FA single-assignee overrides (BackupUserId NULL => no fallback, same as before).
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
    DECLARE @SectionId INT, @Today DATE = CAST(GETDATE() AS DATE);
    SELECT @SectionId = SectionId FROM dbo.Finance_Taxonomy WHERE TaxonomyId = @TaxonomyId;
    IF @SectionId IS NULL RETURN;
    DECLARE @oPrim BIGINT, @oBack BIGINT;
    SELECT @oPrim = AssigneeUserId, @oBack = BackupUserId
    FROM dbo.Finance_TaxonomyOverrideAssignee WHERE TaxonomyId = @TaxonomyId AND IsActive = 1;
    IF @oPrim IS NOT NULL
    BEGIN
        IF EXISTS (SELECT 1 FROM dbo.Users u WHERE u.UserId = @oPrim AND u.IsActive = 1 AND ISNULL(u.IsOnLeave,0) = 0
                   AND NOT EXISTS (SELECT 1 FROM dbo.Finance_TechnicianLeave l WHERE l.UserId = @oPrim AND @Today BETWEEN l.FromDate AND l.ToDate))
            SET @UserId = @oPrim;
        ELSE IF @oBack IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.Users u WHERE u.UserId = @oBack AND u.IsActive = 1 AND ISNULL(u.IsOnLeave,0) = 0
                   AND NOT EXISTS (SELECT 1 FROM dbo.Finance_TechnicianLeave l WHERE l.UserId = @oBack AND @Today BETWEEN l.FromDate AND l.ToDate))
            SET @UserId = @oBack;
        ELSE SET @UserId = @oPrim;
    END
    IF @UserId IS NULL AND @BusinessUnitId IS NOT NULL
    BEGIN
        DECLARE @Primary BIGINT, @Backup BIGINT;
        SELECT @Primary = PrimaryUserId, @Backup = BackupUserId
        FROM dbo.Finance_SectionBuAssignee WHERE SectionId = @SectionId AND BusinessUnitId = @BusinessUnitId AND IsActive = 1;
        IF @Primary IS NOT NULL
        BEGIN
            IF EXISTS (SELECT 1 FROM dbo.Users u WHERE u.UserId = @Primary AND u.IsActive = 1 AND ISNULL(u.IsOnLeave, 0) = 0
                       AND NOT EXISTS (SELECT 1 FROM dbo.Finance_TechnicianLeave l WHERE l.UserId = @Primary AND @Today BETWEEN l.FromDate AND l.ToDate))
                SET @UserId = @Primary;
            ELSE IF @Backup IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.Users u WHERE u.UserId = @Backup AND u.IsActive = 1 AND ISNULL(u.IsOnLeave, 0) = 0
                       AND NOT EXISTS (SELECT 1 FROM dbo.Finance_TechnicianLeave l WHERE l.UserId = @Backup AND @Today BETWEEN l.FromDate AND l.ToDate))
                SET @UserId = @Backup;
            ELSE SET @UserId = @Primary;
        END
    END
    IF @UserId IS NOT NULL SET @Name = (SELECT FullName FROM dbo.Users WHERE UserId = @UserId);
END
GO
