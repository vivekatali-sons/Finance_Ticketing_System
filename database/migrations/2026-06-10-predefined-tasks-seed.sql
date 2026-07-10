-- Generated predefined-task seed (AP PAYMENTS, With Sub Task workbook).
SET QUOTED_IDENTIFIER ON; SET ANSI_NULLS ON; SET NOCOUNT ON;
GO
DELETE a FROM dbo.Finance_PredefinedTaskAssignee a
  JOIN dbo.Finance_PredefinedTask t ON t.PredefinedTaskId=a.PredefinedTaskId
  JOIN dbo.Finance_Taxonomy x ON x.TaxonomyId=t.TaxonomyId
  WHERE x.SectionId=1 AND x.MainCatName='PAYMENTS';
DELETE t FROM dbo.Finance_PredefinedTaskTracker t
  JOIN dbo.Finance_PredefinedTask p ON p.PredefinedTaskId=t.PredefinedTaskId
  JOIN dbo.Finance_Taxonomy x ON x.TaxonomyId=p.TaxonomyId
  WHERE x.SectionId=1 AND x.MainCatName='PAYMENTS';
DELETE t FROM dbo.Finance_PredefinedTask t
  JOIN dbo.Finance_Taxonomy x ON x.TaxonomyId=t.TaxonomyId
  WHERE x.SectionId=1 AND x.MainCatName='PAYMENTS';
GO
DECLARE @pt INT;
INSERT INTO dbo.Finance_PredefinedTask (TaxonomyId, TaskName, IsMandatory, SeqNo, SlaText, SlaDays, Priority, AttachmentsHint, IsActive)
 VALUES (7, N'Vendor Reconciliation', 1, 1, N'3Days', 3, N'Normal', N'Approved Vendor Reconciliation, invoices copies', 1);
SET @pt = SCOPE_IDENTITY();
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Alphin Antony', NULL, 1, 1);
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Ghabreil Kourieh', 87, 2, 1);
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Joyanne Paguia Zuela', 89, 3, 1);
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Suaad Ahmed Saleh Ali Almessabi', 102, 4, 1);
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Aysha Abdullah Al Menhali', 86, 5, 1);
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Ousha Almheiri', NULL, 6, 1);
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Mohammed Saleh Ahmed Al-Sharafi', 94, 7, 1);
INSERT INTO dbo.Finance_PredefinedTask (TaxonomyId, TaskName, IsMandatory, SeqNo, SlaText, SlaDays, Priority, AttachmentsHint, IsActive)
 VALUES (7, N'Regular Supplier Invoice Booking', 0, 2, N'1Day', 1, N'High', N'Approved Vendor Reconciliation, invoices copies', 1);
SET @pt = SCOPE_IDENTITY();
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Arwa Mohsen Mohammed Harhara', 85, 1, 1);
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'HUDA MOHAMED MOHAMED NASRALLA KISHTA', 88, 2, 1);
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Maduni Abeyrathna', NULL, 3, 1);
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Salman Farsi Ibralebbe Aliyar', 75, 4, 1);
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Asha Meenakshiammal Mekhalingam', NULL, 5, 1);
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'JOANA  EIGO', NULL, 6, 1);
INSERT INTO dbo.Finance_PredefinedTask (TaxonomyId, TaskName, IsMandatory, SeqNo, SlaText, SlaDays, Priority, AttachmentsHint, IsActive)
 VALUES (11, N'Internal Memo Invoice Booking', 1, 1, N'1Day', 1, N'High', N'Internal Memo Copy with Relevant Documents', 1);
SET @pt = SCOPE_IDENTITY();
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Maduni Abeyrathna', NULL, 1, 1);
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Salman Farsi Ibralebbe Aliyar', 75, 2, 1);
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Joyanne Paguia Zuela', 89, 3, 1);
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Noor Mohamed Bahurutheen Noor Mohamed', 77, 4, 1);
INSERT INTO dbo.Finance_PredefinedTask (TaxonomyId, TaskName, IsMandatory, SeqNo, SlaText, SlaDays, Priority, AttachmentsHint, IsActive)
 VALUES (12, N'Booking of Insurance Refund AP invoice', 1, 1, N'3Days', 3, N'Normal', N'Approved Memo & Relevant Supporting Documents', 1);
SET @pt = SCOPE_IDENTITY();
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Ghabreil Kourieh', 87, 1, 1);
INSERT INTO dbo.Finance_PredefinedTask (TaxonomyId, TaskName, IsMandatory, SeqNo, SlaText, SlaDays, Priority, AttachmentsHint, IsActive)
 VALUES (13, N'Booking of Customer Refund AP invoice', 1, 1, N'3Days', 3, N'Normal', N'Approved Memo & Relevant Supporting Documents', 1);
SET @pt = SCOPE_IDENTITY();
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Ghabreil Kourieh', 87, 1, 1);
INSERT INTO dbo.Finance_PredefinedTask (TaxonomyId, TaskName, IsMandatory, SeqNo, SlaText, SlaDays, Priority, AttachmentsHint, IsActive)
 VALUES (15, N'Utilities Invoice Booking', 1, 1, N'3Days', 3, N'Normal', N'Utility Bills', 1);
SET @pt = SCOPE_IDENTITY();
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Abdallah Moustafa Abdalla Farahat', 84, 1, 1);
INSERT INTO dbo.Finance_PredefinedTask (TaxonomyId, TaskName, IsMandatory, SeqNo, SlaText, SlaDays, Priority, AttachmentsHint, IsActive)
 VALUES (33, N'Vendor Reconciliation', 1, 1, N'3Days', 3, N'Normal', N'Approved Vendor Reconciliation, invoices copies', 1);
SET @pt = SCOPE_IDENTITY();
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Alphin Antony', NULL, 1, 1);
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Ghabreil Kourieh', 87, 2, 1);
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Joyanne Paguia Zuela', 89, 3, 1);
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Suaad Ahmed Saleh Ali Almessabi', 102, 4, 1);
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Aysha Abdullah Al Menhali', 86, 5, 1);
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Ousha Almheiri', NULL, 6, 1);
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Mohammed Saleh Ahmed Al-Sharafi', 94, 7, 1);
INSERT INTO dbo.Finance_PredefinedTask (TaxonomyId, TaskName, IsMandatory, SeqNo, SlaText, SlaDays, Priority, AttachmentsHint, IsActive)
 VALUES (33, N'Regular Supplier Invoice Booking', 0, 2, N'1Day', 1, N'High', N'Approved Vendor Reconciliation, invoices copies', 1);
SET @pt = SCOPE_IDENTITY();
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Arwa Mohsen Mohammed Harhara', 85, 1, 1);
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'HUDA MOHAMED MOHAMED NASRALLA KISHTA', 88, 2, 1);
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Maduni Abeyrathna', NULL, 3, 1);
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Salman Farsi Ibralebbe Aliyar', 75, 4, 1);
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Asha Meenakshiammal Mekhalingam', NULL, 5, 1);
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'JOANA  EIGO', NULL, 6, 1);
INSERT INTO dbo.Finance_PredefinedTask (TaxonomyId, TaskName, IsMandatory, SeqNo, SlaText, SlaDays, Priority, AttachmentsHint, IsActive)
 VALUES (37, N'Internal Memo Invoice Booking', 1, 1, N'1Day', 1, N'High', N'Internal Memo Copy with Relevant Documents', 1);
SET @pt = SCOPE_IDENTITY();
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Maduni Abeyrathna', NULL, 1, 1);
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Salman Farsi Ibralebbe Aliyar', 75, 2, 1);
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Joyanne Paguia Zuela', 89, 3, 1);
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Noor Mohamed Bahurutheen Noor Mohamed', 77, 4, 1);
INSERT INTO dbo.Finance_PredefinedTask (TaxonomyId, TaskName, IsMandatory, SeqNo, SlaText, SlaDays, Priority, AttachmentsHint, IsActive)
 VALUES (38, N'Booking of Insurance Refund AP invoice', 1, 1, N'3Days', 3, N'Normal', N'Approved Memo & Relevant Supporting Documents', 1);
SET @pt = SCOPE_IDENTITY();
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Ghabreil Kourieh', 87, 1, 1);
INSERT INTO dbo.Finance_PredefinedTask (TaxonomyId, TaskName, IsMandatory, SeqNo, SlaText, SlaDays, Priority, AttachmentsHint, IsActive)
 VALUES (39, N'Booking of Customer Refund AP invoice', 1, 1, N'3Days', 3, N'Normal', N'Approved Memo & Relevant Supporting Documents', 1);
SET @pt = SCOPE_IDENTITY();
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Ghabreil Kourieh', 87, 1, 1);
INSERT INTO dbo.Finance_PredefinedTask (TaxonomyId, TaskName, IsMandatory, SeqNo, SlaText, SlaDays, Priority, AttachmentsHint, IsActive)
 VALUES (41, N'Utilities Invoice Booking', 1, 1, N'3Days', 3, N'Normal', N'Utility Bills', 1);
SET @pt = SCOPE_IDENTITY();
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Abdallah Moustafa Abdalla Farahat', 84, 1, 1);
INSERT INTO dbo.Finance_PredefinedTask (TaxonomyId, TaskName, IsMandatory, SeqNo, SlaText, SlaDays, Priority, AttachmentsHint, IsActive)
 VALUES (59, N'Vendor Reconciliation', 1, 1, N'3Days', 3, N'Normal', N'Approved Vendor Reconciliation, invoices copies', 1);
SET @pt = SCOPE_IDENTITY();
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Alphin Antony', NULL, 1, 1);
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Ghabreil Kourieh', 87, 2, 1);
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Joyanne Paguia Zuela', 89, 3, 1);
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Suaad Ahmed Saleh Ali Almessabi', 102, 4, 1);
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Aysha Abdullah Al Menhali', 86, 5, 1);
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Ousha Almheiri', NULL, 6, 1);
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Mohammed Saleh Ahmed Al-Sharafi', 94, 7, 1);
INSERT INTO dbo.Finance_PredefinedTask (TaxonomyId, TaskName, IsMandatory, SeqNo, SlaText, SlaDays, Priority, AttachmentsHint, IsActive)
 VALUES (59, N'Regular Supplier Invoice Booking', 0, 2, N'1Day', 1, N'High', N'Approved Vendor Reconciliation, invoices copies', 1);
SET @pt = SCOPE_IDENTITY();
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Arwa Mohsen Mohammed Harhara', 85, 1, 1);
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'HUDA MOHAMED MOHAMED NASRALLA KISHTA', 88, 2, 1);
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Maduni Abeyrathna', NULL, 3, 1);
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Salman Farsi Ibralebbe Aliyar', 75, 4, 1);
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Asha Meenakshiammal Mekhalingam', NULL, 5, 1);
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'JOANA  EIGO', NULL, 6, 1);
INSERT INTO dbo.Finance_PredefinedTask (TaxonomyId, TaskName, IsMandatory, SeqNo, SlaText, SlaDays, Priority, AttachmentsHint, IsActive)
 VALUES (63, N'Internal Memo Invoice Booking', 1, 1, N'1Day', 1, N'High', N'Internal Memo Copy with Relevant Documents', 1);
SET @pt = SCOPE_IDENTITY();
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Maduni Abeyrathna', NULL, 1, 1);
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Salman Farsi Ibralebbe Aliyar', 75, 2, 1);
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Joyanne Paguia Zuela', 89, 3, 1);
INSERT INTO dbo.Finance_PredefinedTask (TaxonomyId, TaskName, IsMandatory, SeqNo, SlaText, SlaDays, Priority, AttachmentsHint, IsActive)
 VALUES (64, N'Booking of Insurance Refund AP invoice', 1, 1, N'3Days', 3, N'Normal', N'Approved Memo & Relevant Supporting Documents', 1);
SET @pt = SCOPE_IDENTITY();
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Ghabreil Kourieh', 87, 1, 1);
INSERT INTO dbo.Finance_PredefinedTask (TaxonomyId, TaskName, IsMandatory, SeqNo, SlaText, SlaDays, Priority, AttachmentsHint, IsActive)
 VALUES (65, N'Booking of Customer Refund AP invoice', 1, 1, N'3Days', 3, N'Normal', N'Approved Memo & Relevant Supporting Documents', 1);
SET @pt = SCOPE_IDENTITY();
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Ghabreil Kourieh', 87, 1, 1);
INSERT INTO dbo.Finance_PredefinedTask (TaxonomyId, TaskName, IsMandatory, SeqNo, SlaText, SlaDays, Priority, AttachmentsHint, IsActive)
 VALUES (67, N'Utilities Invoice Booking', 1, 1, N'3Days', 3, N'Normal', N'Utility Bills', 1);
SET @pt = SCOPE_IDENTITY();
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Abdallah Moustafa Abdalla Farahat', 84, 1, 1);
INSERT INTO dbo.Finance_PredefinedTask (TaxonomyId, TaskName, IsMandatory, SeqNo, SlaText, SlaDays, Priority, AttachmentsHint, IsActive)
 VALUES (85, N'Vendor Reconciliation', 1, 1, N'3Days', 3, N'Normal', N'Approved Vendor Reconciliation, invoices copies', 1);
SET @pt = SCOPE_IDENTITY();
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'HUDA MOHAMED MOHAMED NASRALLA KISHTA', 88, 1, 1);
INSERT INTO dbo.Finance_PredefinedTask (TaxonomyId, TaskName, IsMandatory, SeqNo, SlaText, SlaDays, Priority, AttachmentsHint, IsActive)
 VALUES (85, N'Regular Supplier Invoice Booking', 0, 2, N'1Day', 1, N'High', N'Approved Vendor Reconciliation, invoices copies', 1);
SET @pt = SCOPE_IDENTITY();
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'HUDA MOHAMED MOHAMED NASRALLA KISHTA', 88, 1, 1);
INSERT INTO dbo.Finance_PredefinedTask (TaxonomyId, TaskName, IsMandatory, SeqNo, SlaText, SlaDays, Priority, AttachmentsHint, IsActive)
 VALUES (89, N'Internal Memo Invoice Booking', 1, 1, N'1Day', 1, N'High', N'Internal Memo Copy with Relevant Documents', 1);
SET @pt = SCOPE_IDENTITY();
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Walid Ahmed Abdelshafie Abdelrahman', 103, 1, 1);
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'HUDA MOHAMED MOHAMED NASRALLA KISHTA', 88, 2, 1);
INSERT INTO dbo.Finance_PredefinedTask (TaxonomyId, TaskName, IsMandatory, SeqNo, SlaText, SlaDays, Priority, AttachmentsHint, IsActive)
 VALUES (90, N'Booking of Insurance Refund AP invoice', 1, 1, N'3Days', 3, N'Normal', N'Approved Memo & Relevant Supporting Documents', 1);
SET @pt = SCOPE_IDENTITY();
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Walid Ahmed Abdelshafie Abdelrahman', 103, 1, 1);
INSERT INTO dbo.Finance_PredefinedTask (TaxonomyId, TaskName, IsMandatory, SeqNo, SlaText, SlaDays, Priority, AttachmentsHint, IsActive)
 VALUES (91, N'Booking of Customer Refund AP invoice', 1, 1, N'3Days', 3, N'Normal', N'Approved Memo & Relevant Supporting Documents', 1);
SET @pt = SCOPE_IDENTITY();
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Walid Ahmed Abdelshafie Abdelrahman', 103, 1, 1);
INSERT INTO dbo.Finance_PredefinedTask (TaxonomyId, TaskName, IsMandatory, SeqNo, SlaText, SlaDays, Priority, AttachmentsHint, IsActive)
 VALUES (93, N'Utilities Invoice Booking', 1, 1, N'3Days', 3, N'Normal', N'Utility Bills', 1);
SET @pt = SCOPE_IDENTITY();
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Walid Ahmed Abdelshafie Abdelrahman', 103, 1, 1);
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'HUDA MOHAMED MOHAMED NASRALLA KISHTA', 88, 2, 1);
INSERT INTO dbo.Finance_PredefinedTask (TaxonomyId, TaskName, IsMandatory, SeqNo, SlaText, SlaDays, Priority, AttachmentsHint, IsActive)
 VALUES (111, N'Vendor Reconciliation', 1, 1, N'3Days', 3, N'Normal', N'Approved Vendor Reconciliation, invoices copies', 1);
SET @pt = SCOPE_IDENTITY();
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Walid Ahmed Abdelshafie Abdelrahman', 103, 1, 1);
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'HUDA MOHAMED MOHAMED NASRALLA KISHTA', 88, 2, 1);
INSERT INTO dbo.Finance_PredefinedTask (TaxonomyId, TaskName, IsMandatory, SeqNo, SlaText, SlaDays, Priority, AttachmentsHint, IsActive)
 VALUES (111, N'Regular Supplier Invoice Booking', 0, 2, N'1Day', 1, N'High', N'Approved Vendor Reconciliation, invoices copies', 1);
SET @pt = SCOPE_IDENTITY();
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Salman Farsi Ibralebbe Aliyar', 75, 1, 1);
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Walid Ahmed Abdelshafie Abdelrahman', 103, 2, 1);
INSERT INTO dbo.Finance_PredefinedTask (TaxonomyId, TaskName, IsMandatory, SeqNo, SlaText, SlaDays, Priority, AttachmentsHint, IsActive)
 VALUES (115, N'Internal Memo Invoice Booking', 1, 1, N'1Day', 1, N'High', N'Internal Memo Copy with Relevant Documents', 1);
SET @pt = SCOPE_IDENTITY();
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Walid Ahmed Abdelshafie Abdelrahman', 103, 1, 1);
INSERT INTO dbo.Finance_PredefinedTask (TaxonomyId, TaskName, IsMandatory, SeqNo, SlaText, SlaDays, Priority, AttachmentsHint, IsActive)
 VALUES (116, N'Booking of Insurance Refund AP invoice', 1, 1, N'3Days', 3, N'Normal', N'Approved Memo & Relevant Supporting Documents', 1);
SET @pt = SCOPE_IDENTITY();
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Walid Ahmed Abdelshafie Abdelrahman', 103, 1, 1);
INSERT INTO dbo.Finance_PredefinedTask (TaxonomyId, TaskName, IsMandatory, SeqNo, SlaText, SlaDays, Priority, AttachmentsHint, IsActive)
 VALUES (117, N'Booking of Customer Refund AP invoice', 1, 1, N'3Days', 3, N'Normal', N'Approved Memo & Relevant Supporting Documents', 1);
SET @pt = SCOPE_IDENTITY();
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Walid Ahmed Abdelshafie Abdelrahman', 103, 1, 1);
INSERT INTO dbo.Finance_PredefinedTask (TaxonomyId, TaskName, IsMandatory, SeqNo, SlaText, SlaDays, Priority, AttachmentsHint, IsActive)
 VALUES (119, N'Utilities Invoice Booking', 1, 1, N'3Days', 3, N'Normal', N'Utility Bills', 1);
SET @pt = SCOPE_IDENTITY();
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Walid Ahmed Abdelshafie Abdelrahman', 103, 1, 1);
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Sharfudeen Abdul Hameed', 101, 2, 1);
INSERT INTO dbo.Finance_PredefinedTask (TaxonomyId, TaskName, IsMandatory, SeqNo, SlaText, SlaDays, Priority, AttachmentsHint, IsActive)
 VALUES (137, N'Vendor Reconciliation', 1, 1, N'3Days', 3, N'Normal', N'Approved Vendor Reconciliation, invoices copies', 1);
SET @pt = SCOPE_IDENTITY();
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Satyendra Kumar Chaturvedi', NULL, 1, 1);
INSERT INTO dbo.Finance_PredefinedTask (TaxonomyId, TaskName, IsMandatory, SeqNo, SlaText, SlaDays, Priority, AttachmentsHint, IsActive)
 VALUES (137, N'Regular Supplier Invoice Booking', 0, 2, N'1Day', 1, N'High', N'Approved Vendor Reconciliation, invoices copies', 1);
SET @pt = SCOPE_IDENTITY();
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Satyendra Kumar Chaturvedi', NULL, 1, 1);
INSERT INTO dbo.Finance_PredefinedTask (TaxonomyId, TaskName, IsMandatory, SeqNo, SlaText, SlaDays, Priority, AttachmentsHint, IsActive)
 VALUES (141, N'Internal Memo Invoice Booking', 1, 1, N'1Day', 1, N'High', N'Internal Memo Copy with Relevant Documents', 1);
SET @pt = SCOPE_IDENTITY();
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Satyendra Kumar Chaturvedi', NULL, 1, 1);
INSERT INTO dbo.Finance_PredefinedTask (TaxonomyId, TaskName, IsMandatory, SeqNo, SlaText, SlaDays, Priority, AttachmentsHint, IsActive)
 VALUES (142, N'Booking of Insurance Refund AP invoice', 1, 1, N'3Days', 3, N'Normal', N'Approved Memo & Relevant Supporting Documents', 1);
SET @pt = SCOPE_IDENTITY();
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Satyendra Kumar Chaturvedi', NULL, 1, 1);
INSERT INTO dbo.Finance_PredefinedTask (TaxonomyId, TaskName, IsMandatory, SeqNo, SlaText, SlaDays, Priority, AttachmentsHint, IsActive)
 VALUES (143, N'Booking of Customer Refund AP invoice', 1, 1, N'3Days', 3, N'Normal', N'Approved Memo & Relevant Supporting Documents', 1);
SET @pt = SCOPE_IDENTITY();
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Satyendra Kumar Chaturvedi', NULL, 1, 1);
INSERT INTO dbo.Finance_PredefinedTask (TaxonomyId, TaskName, IsMandatory, SeqNo, SlaText, SlaDays, Priority, AttachmentsHint, IsActive)
 VALUES (145, N'Utilities Invoice Booking', 1, 1, N'3Days', 3, N'Normal', N'Utility Bills', 1);
SET @pt = SCOPE_IDENTITY();
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Satyendra Kumar Chaturvedi', NULL, 1, 1);
INSERT INTO dbo.Finance_PredefinedTask (TaxonomyId, TaskName, IsMandatory, SeqNo, SlaText, SlaDays, Priority, AttachmentsHint, IsActive)
 VALUES (163, N'Vendor Reconciliation', 1, 1, N'3Days', 3, N'Normal', N'Approved Vendor Reconciliation, invoices copies', 1);
SET @pt = SCOPE_IDENTITY();
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Mariam Saeed Hasan Salem Alsuwaidi', NULL, 1, 1);
INSERT INTO dbo.Finance_PredefinedTask (TaxonomyId, TaskName, IsMandatory, SeqNo, SlaText, SlaDays, Priority, AttachmentsHint, IsActive)
 VALUES (163, N'Regular Supplier Invoice Booking', 0, 2, N'1Day', 1, N'High', N'Approved Vendor Reconciliation, invoices copies', 1);
SET @pt = SCOPE_IDENTITY();
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Mariam Saeed Hasan Salem Alsuwaidi', NULL, 1, 1);
INSERT INTO dbo.Finance_PredefinedTask (TaxonomyId, TaskName, IsMandatory, SeqNo, SlaText, SlaDays, Priority, AttachmentsHint, IsActive)
 VALUES (167, N'Internal Memo Invoice Booking', 1, 1, N'1Day', 1, N'High', N'Internal Memo Copy with Relevant Documents', 1);
SET @pt = SCOPE_IDENTITY();
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Mariam Saeed Hasan Salem Alsuwaidi', NULL, 1, 1);
INSERT INTO dbo.Finance_PredefinedTask (TaxonomyId, TaskName, IsMandatory, SeqNo, SlaText, SlaDays, Priority, AttachmentsHint, IsActive)
 VALUES (168, N'Booking of Insurance Refund AP invoice', 1, 1, N'3Days', 3, N'Normal', N'Approved Memo & Relevant Supporting Documents', 1);
SET @pt = SCOPE_IDENTITY();
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Mariam Saeed Hasan Salem Alsuwaidi', NULL, 1, 1);
INSERT INTO dbo.Finance_PredefinedTask (TaxonomyId, TaskName, IsMandatory, SeqNo, SlaText, SlaDays, Priority, AttachmentsHint, IsActive)
 VALUES (169, N'Booking of Customer Refund AP invoice', 1, 1, N'3Days', 3, N'Normal', N'Approved Memo & Relevant Supporting Documents', 1);
SET @pt = SCOPE_IDENTITY();
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Mariam Saeed Hasan Salem Alsuwaidi', NULL, 1, 1);
INSERT INTO dbo.Finance_PredefinedTask (TaxonomyId, TaskName, IsMandatory, SeqNo, SlaText, SlaDays, Priority, AttachmentsHint, IsActive)
 VALUES (171, N'Utilities Invoice Booking', 1, 1, N'3Days', 3, N'Normal', N'Utility Bills', 1);
SET @pt = SCOPE_IDENTITY();
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Mariam Saeed Hasan Salem Alsuwaidi', NULL, 1, 1);
INSERT INTO dbo.Finance_PredefinedTask (TaxonomyId, TaskName, IsMandatory, SeqNo, SlaText, SlaDays, Priority, AttachmentsHint, IsActive)
 VALUES (215, N'Vendor Reconciliation', 1, 1, N'3Days', 3, N'Normal', N'Approved Vendor Reconciliation, invoices copies', 1);
SET @pt = SCOPE_IDENTITY();
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Alphin Antony', NULL, 1, 1);
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Ghabreil Kourieh', 87, 2, 1);
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Joyanne Paguia Zuela', 89, 3, 1);
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Suaad Ahmed Saleh Ali Almessabi', 102, 4, 1);
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Aysha Abdullah Al Menhali', 86, 5, 1);
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Ousha Almheiri', NULL, 6, 1);
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Mohammed Saleh Ahmed Al-Sharafi', 94, 7, 1);
INSERT INTO dbo.Finance_PredefinedTask (TaxonomyId, TaskName, IsMandatory, SeqNo, SlaText, SlaDays, Priority, AttachmentsHint, IsActive)
 VALUES (215, N'Regular Supplier Invoice Booking', 0, 2, N'1Day', 1, N'High', N'Approved Vendor Reconciliation, invoices copies', 1);
SET @pt = SCOPE_IDENTITY();
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Arwa Mohsen Mohammed Harhara', 85, 1, 1);
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'HUDA MOHAMED MOHAMED NASRALLA KISHTA', 88, 2, 1);
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Maduni Abeyrathna', NULL, 3, 1);
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Salman Farsi Ibralebbe Aliyar', 75, 4, 1);
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Asha Meenakshiammal Mekhalingam', NULL, 5, 1);
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'JOANA  EIGO', NULL, 6, 1);
INSERT INTO dbo.Finance_PredefinedTask (TaxonomyId, TaskName, IsMandatory, SeqNo, SlaText, SlaDays, Priority, AttachmentsHint, IsActive)
 VALUES (219, N'Internal Memo Invoice Booking', 1, 1, N'1Day', 1, N'High', N'Internal Memo Copy with Relevant Documents', 1);
SET @pt = SCOPE_IDENTITY();
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Asha Meenakshiammal Mekhalingam', NULL, 1, 1);
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'JOANA  EIGO', NULL, 2, 1);
INSERT INTO dbo.Finance_PredefinedTask (TaxonomyId, TaskName, IsMandatory, SeqNo, SlaText, SlaDays, Priority, AttachmentsHint, IsActive)
 VALUES (220, N'Booking of Insurance Refund AP invoice', 1, 1, N'3Days', 3, N'Normal', N'Approved Memo & Relevant Supporting Documents', 1);
SET @pt = SCOPE_IDENTITY();
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Alphin Antony', NULL, 1, 1);
INSERT INTO dbo.Finance_PredefinedTask (TaxonomyId, TaskName, IsMandatory, SeqNo, SlaText, SlaDays, Priority, AttachmentsHint, IsActive)
 VALUES (221, N'Booking of Customer Refund AP invoice', 1, 1, N'3Days', 3, N'Normal', N'Approved Memo & Relevant Supporting Documents', 1);
SET @pt = SCOPE_IDENTITY();
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Alphin Antony', NULL, 1, 1);
INSERT INTO dbo.Finance_PredefinedTask (TaxonomyId, TaskName, IsMandatory, SeqNo, SlaText, SlaDays, Priority, AttachmentsHint, IsActive)
 VALUES (223, N'Utilities Invoice Booking', 1, 1, N'3Days', 3, N'Normal', N'Utility Bills', 1);
SET @pt = SCOPE_IDENTITY();
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Abdallah Moustafa Abdalla Farahat', 84, 1, 1);
INSERT INTO dbo.Finance_PredefinedTask (TaxonomyId, TaskName, IsMandatory, SeqNo, SlaText, SlaDays, Priority, AttachmentsHint, IsActive)
 VALUES (189, N'Vendor Reconciliation', 1, 1, N'3Days', 3, N'Normal', N'Approved Vendor Reconciliation, invoices copies', 1);
SET @pt = SCOPE_IDENTITY();
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Alphin Antony', NULL, 1, 1);
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Ghabreil Kourieh', 87, 2, 1);
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Joyanne Paguia Zuela', 89, 3, 1);
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Suaad Ahmed Saleh Ali Almessabi', 102, 4, 1);
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Aysha Abdullah Al Menhali', 86, 5, 1);
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Ousha Almheiri', NULL, 6, 1);
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Mohammed Saleh Ahmed Al-Sharafi', 94, 7, 1);
INSERT INTO dbo.Finance_PredefinedTask (TaxonomyId, TaskName, IsMandatory, SeqNo, SlaText, SlaDays, Priority, AttachmentsHint, IsActive)
 VALUES (189, N'Regular Supplier Invoice Booking', 0, 2, N'1Day', 1, N'High', N'Approved Vendor Reconciliation, invoices copies', 1);
SET @pt = SCOPE_IDENTITY();
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Arwa Mohsen Mohammed Harhara', 85, 1, 1);
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'HUDA MOHAMED MOHAMED NASRALLA KISHTA', 88, 2, 1);
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Maduni Abeyrathna', NULL, 3, 1);
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Salman Farsi Ibralebbe Aliyar', 75, 4, 1);
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Asha Meenakshiammal Mekhalingam', NULL, 5, 1);
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'JOANA  EIGO', NULL, 6, 1);
INSERT INTO dbo.Finance_PredefinedTask (TaxonomyId, TaskName, IsMandatory, SeqNo, SlaText, SlaDays, Priority, AttachmentsHint, IsActive)
 VALUES (193, N'Internal Memo Invoice Booking', 1, 1, N'1Day', 1, N'High', N'Internal Memo Copy with Relevant Documents', 1);
SET @pt = SCOPE_IDENTITY();
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Asha Meenakshiammal Mekhalingam', NULL, 1, 1);
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'JOANA  EIGO', NULL, 2, 1);
INSERT INTO dbo.Finance_PredefinedTask (TaxonomyId, TaskName, IsMandatory, SeqNo, SlaText, SlaDays, Priority, AttachmentsHint, IsActive)
 VALUES (194, N'Booking of Insurance Refund AP invoice', 1, 1, N'3Days', 3, N'Normal', N'Approved Memo & Relevant Supporting Documents', 1);
SET @pt = SCOPE_IDENTITY();
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Alphin Antony', NULL, 1, 1);
INSERT INTO dbo.Finance_PredefinedTask (TaxonomyId, TaskName, IsMandatory, SeqNo, SlaText, SlaDays, Priority, AttachmentsHint, IsActive)
 VALUES (195, N'Booking of Customer Refund AP invoice', 1, 1, N'3Days', 3, N'Normal', N'Approved Memo & Relevant Supporting Documents', 1);
SET @pt = SCOPE_IDENTITY();
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Alphin Antony', NULL, 1, 1);
INSERT INTO dbo.Finance_PredefinedTask (TaxonomyId, TaskName, IsMandatory, SeqNo, SlaText, SlaDays, Priority, AttachmentsHint, IsActive)
 VALUES (197, N'Utilities Invoice Booking', 1, 1, N'3Days', 3, N'Normal', N'Utility Bills', 1);
SET @pt = SCOPE_IDENTITY();
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Abdallah Moustafa Abdalla Farahat', 84, 1, 1);
INSERT INTO dbo.Finance_PredefinedTask (TaxonomyId, TaskName, IsMandatory, SeqNo, SlaText, SlaDays, Priority, AttachmentsHint, IsActive)
 VALUES (241, N'Vendor Reconciliation', 1, 1, N'3Days', 3, N'Normal', N'Approved Vendor Reconciliation, invoices copies', 1);
SET @pt = SCOPE_IDENTITY();
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Alphin Antony', NULL, 1, 1);
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Ghabreil Kourieh', 87, 2, 1);
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Joyanne Paguia Zuela', 89, 3, 1);
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Suaad Ahmed Saleh Ali Almessabi', 102, 4, 1);
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Aysha Abdullah Al Menhali', 86, 5, 1);
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Ousha Almheiri', NULL, 6, 1);
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Mohammed Saleh Ahmed Al-Sharafi', 94, 7, 1);
INSERT INTO dbo.Finance_PredefinedTask (TaxonomyId, TaskName, IsMandatory, SeqNo, SlaText, SlaDays, Priority, AttachmentsHint, IsActive)
 VALUES (241, N'Regular Supplier Invoice Booking', 0, 2, N'1Day', 1, N'High', N'Approved Vendor Reconciliation, invoices copies', 1);
SET @pt = SCOPE_IDENTITY();
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Arwa Mohsen Mohammed Harhara', 85, 1, 1);
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'HUDA MOHAMED MOHAMED NASRALLA KISHTA', 88, 2, 1);
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Maduni Abeyrathna', NULL, 3, 1);
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Salman Farsi Ibralebbe Aliyar', 75, 4, 1);
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Asha Meenakshiammal Mekhalingam', NULL, 5, 1);
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'JOANA  EIGO', NULL, 6, 1);
INSERT INTO dbo.Finance_PredefinedTask (TaxonomyId, TaskName, IsMandatory, SeqNo, SlaText, SlaDays, Priority, AttachmentsHint, IsActive)
 VALUES (245, N'Internal Memo Invoice Booking', 1, 1, N'1Day', 1, N'High', N'Internal Memo Copy with Relevant Documents', 1);
SET @pt = SCOPE_IDENTITY();
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Asha Meenakshiammal Mekhalingam', NULL, 1, 1);
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'JOANA  EIGO', NULL, 2, 1);
INSERT INTO dbo.Finance_PredefinedTask (TaxonomyId, TaskName, IsMandatory, SeqNo, SlaText, SlaDays, Priority, AttachmentsHint, IsActive)
 VALUES (246, N'Booking of Insurance Refund AP invoice', 1, 1, N'3Days', 3, N'Normal', N'Approved Memo & Relevant Supporting Documents', 1);
SET @pt = SCOPE_IDENTITY();
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Alphin Antony', NULL, 1, 1);
INSERT INTO dbo.Finance_PredefinedTask (TaxonomyId, TaskName, IsMandatory, SeqNo, SlaText, SlaDays, Priority, AttachmentsHint, IsActive)
 VALUES (247, N'Booking of Customer Refund AP invoice', 1, 1, N'3Days', 3, N'Normal', N'Approved Memo & Relevant Supporting Documents', 1);
SET @pt = SCOPE_IDENTITY();
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Alphin Antony', NULL, 1, 1);
INSERT INTO dbo.Finance_PredefinedTask (TaxonomyId, TaskName, IsMandatory, SeqNo, SlaText, SlaDays, Priority, AttachmentsHint, IsActive)
 VALUES (249, N'Utilities Invoice Booking', 1, 1, N'3Days', 3, N'Normal', N'Utility Bills', 1);
SET @pt = SCOPE_IDENTITY();
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Abdallah Moustafa Abdalla Farahat', 84, 1, 1);
INSERT INTO dbo.Finance_PredefinedTask (TaxonomyId, TaskName, IsMandatory, SeqNo, SlaText, SlaDays, Priority, AttachmentsHint, IsActive)
 VALUES (267, N'Vendor Reconciliation', 1, 1, N'3Days', 3, N'Normal', N'Approved Vendor Reconciliation, invoices copies', 1);
SET @pt = SCOPE_IDENTITY();
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Ghabreil Kourieh', 87, 1, 1);
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Suaad Ahmed Saleh Ali Almessabi', 102, 2, 1);
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Aysha Abdullah Al Menhali', 86, 3, 1);
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Ousha Almheiri', NULL, 4, 1);
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Mohammed Saleh Ahmed Al-Sharafi', 94, 5, 1);
INSERT INTO dbo.Finance_PredefinedTask (TaxonomyId, TaskName, IsMandatory, SeqNo, SlaText, SlaDays, Priority, AttachmentsHint, IsActive)
 VALUES (267, N'Regular Supplier Invoice Booking', 0, 2, N'1Day', 1, N'High', N'Approved Vendor Reconciliation, invoices copies', 1);
SET @pt = SCOPE_IDENTITY();
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Mohamed Arafath Zahir Hussain', 93, 1, 1);
INSERT INTO dbo.Finance_PredefinedTask (TaxonomyId, TaskName, IsMandatory, SeqNo, SlaText, SlaDays, Priority, AttachmentsHint, IsActive)
 VALUES (271, N'Internal Memo Invoice Booking', 1, 1, N'1Day', 1, N'High', N'Internal Memo Copy with Relevant Documents', 1);
SET @pt = SCOPE_IDENTITY();
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Mohamed Arafath Zahir Hussain', 93, 1, 1);
INSERT INTO dbo.Finance_PredefinedTask (TaxonomyId, TaskName, IsMandatory, SeqNo, SlaText, SlaDays, Priority, AttachmentsHint, IsActive)
 VALUES (272, N'Booking of Insurance Refund AP invoice', 1, 1, N'3Days', 3, N'Normal', N'Approved Memo & Relevant Supporting Documents', 1);
SET @pt = SCOPE_IDENTITY();
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Mohamed Arafath Zahir Hussain', 93, 1, 1);
INSERT INTO dbo.Finance_PredefinedTask (TaxonomyId, TaskName, IsMandatory, SeqNo, SlaText, SlaDays, Priority, AttachmentsHint, IsActive)
 VALUES (273, N'Booking of Customer Refund AP invoice', 1, 1, N'3Days', 3, N'Normal', N'Approved Memo & Relevant Supporting Documents', 1);
SET @pt = SCOPE_IDENTITY();
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Mohamed Arafath Zahir Hussain', 93, 1, 1);
INSERT INTO dbo.Finance_PredefinedTask (TaxonomyId, TaskName, IsMandatory, SeqNo, SlaText, SlaDays, Priority, AttachmentsHint, IsActive)
 VALUES (275, N'Utilities Invoice Booking', 1, 1, N'3Days', 3, N'Normal', N'Utility Bills', 1);
SET @pt = SCOPE_IDENTITY();
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Mohamed Arafath Zahir Hussain', 93, 1, 1);
INSERT INTO dbo.Finance_PredefinedTask (TaxonomyId, TaskName, IsMandatory, SeqNo, SlaText, SlaDays, Priority, AttachmentsHint, IsActive)
 VALUES (293, N'Vendor Reconciliation', 1, 1, N'3Days', 3, N'Normal', N'Approved Vendor Reconciliation, invoices copies', 1);
SET @pt = SCOPE_IDENTITY();
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Ghabreil Kourieh', 87, 1, 1);
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Suaad Ahmed Saleh Ali Almessabi', 102, 2, 1);
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Aysha Abdullah Al Menhali', 86, 3, 1);
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Ousha Almheiri', NULL, 4, 1);
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Mohammed Saleh Ahmed Al-Sharafi', 94, 5, 1);
INSERT INTO dbo.Finance_PredefinedTask (TaxonomyId, TaskName, IsMandatory, SeqNo, SlaText, SlaDays, Priority, AttachmentsHint, IsActive)
 VALUES (293, N'Regular Supplier Invoice Booking', 0, 2, N'1Day', 1, N'High', N'Approved Vendor Reconciliation, invoices copies', 1);
SET @pt = SCOPE_IDENTITY();
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Mohamed Arafath Zahir Hussain', 93, 1, 1);
INSERT INTO dbo.Finance_PredefinedTask (TaxonomyId, TaskName, IsMandatory, SeqNo, SlaText, SlaDays, Priority, AttachmentsHint, IsActive)
 VALUES (297, N'Internal Memo Invoice Booking', 1, 1, N'1Day', 1, N'High', N'Internal Memo Copy with Relevant Documents', 1);
SET @pt = SCOPE_IDENTITY();
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Mohamed Arafath Zahir Hussain', 93, 1, 1);
INSERT INTO dbo.Finance_PredefinedTask (TaxonomyId, TaskName, IsMandatory, SeqNo, SlaText, SlaDays, Priority, AttachmentsHint, IsActive)
 VALUES (298, N'Booking of Insurance Refund AP invoice', 1, 1, N'3Days', 3, N'Normal', N'Approved Memo & Relevant Supporting Documents', 1);
SET @pt = SCOPE_IDENTITY();
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Mohamed Arafath Zahir Hussain', 93, 1, 1);
INSERT INTO dbo.Finance_PredefinedTask (TaxonomyId, TaskName, IsMandatory, SeqNo, SlaText, SlaDays, Priority, AttachmentsHint, IsActive)
 VALUES (299, N'Booking of Customer Refund AP invoice', 1, 1, N'3Days', 3, N'Normal', N'Approved Memo & Relevant Supporting Documents', 1);
SET @pt = SCOPE_IDENTITY();
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Mohamed Arafath Zahir Hussain', 93, 1, 1);
INSERT INTO dbo.Finance_PredefinedTask (TaxonomyId, TaskName, IsMandatory, SeqNo, SlaText, SlaDays, Priority, AttachmentsHint, IsActive)
 VALUES (301, N'Utilities Invoice Booking', 1, 1, N'3Days', 3, N'Normal', N'Utility Bills', 1);
SET @pt = SCOPE_IDENTITY();
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Mohamed Arafath Zahir Hussain', 93, 1, 1);
INSERT INTO dbo.Finance_PredefinedTask (TaxonomyId, TaskName, IsMandatory, SeqNo, SlaText, SlaDays, Priority, AttachmentsHint, IsActive)
 VALUES (319, N'Vendor Reconciliation', 1, 1, N'3Days', 3, N'Normal', N'Approved Vendor Reconciliation, invoices copies', 1);
SET @pt = SCOPE_IDENTITY();
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Lijin Punhen', 90, 1, 1);
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Fahim Moinuddin Parkar', NULL, 2, 1);
INSERT INTO dbo.Finance_PredefinedTask (TaxonomyId, TaskName, IsMandatory, SeqNo, SlaText, SlaDays, Priority, AttachmentsHint, IsActive)
 VALUES (319, N'Regular Supplier Invoice Booking', 0, 2, N'1Day', 1, N'High', N'Approved Vendor Reconciliation, invoices copies', 1);
SET @pt = SCOPE_IDENTITY();
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Lijin Punhen', 90, 1, 1);
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Fahim Moinuddin Parkar', NULL, 2, 1);
INSERT INTO dbo.Finance_PredefinedTask (TaxonomyId, TaskName, IsMandatory, SeqNo, SlaText, SlaDays, Priority, AttachmentsHint, IsActive)
 VALUES (323, N'Internal Memo Invoice Booking', 1, 1, N'1Day', 1, N'High', N'Internal Memo Copy with Relevant Documents', 1);
SET @pt = SCOPE_IDENTITY();
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Lijin Punhen', 90, 1, 1);
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Fahim Moinuddin Parkar', NULL, 2, 1);
INSERT INTO dbo.Finance_PredefinedTask (TaxonomyId, TaskName, IsMandatory, SeqNo, SlaText, SlaDays, Priority, AttachmentsHint, IsActive)
 VALUES (324, N'Booking of Insurance Refund AP invoice', 1, 1, N'3Days', 3, N'Normal', N'Approved Memo & Relevant Supporting Documents', 1);
SET @pt = SCOPE_IDENTITY();
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Lijin Punhen', 90, 1, 1);
INSERT INTO dbo.Finance_PredefinedTask (TaxonomyId, TaskName, IsMandatory, SeqNo, SlaText, SlaDays, Priority, AttachmentsHint, IsActive)
 VALUES (325, N'Booking of Customer Refund AP invoice', 1, 1, N'3Days', 3, N'Normal', N'Approved Memo & Relevant Supporting Documents', 1);
SET @pt = SCOPE_IDENTITY();
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Lijin Punhen', 90, 1, 1);
INSERT INTO dbo.Finance_PredefinedTask (TaxonomyId, TaskName, IsMandatory, SeqNo, SlaText, SlaDays, Priority, AttachmentsHint, IsActive)
 VALUES (327, N'Utilities Invoice Booking', 1, 1, N'3Days', 3, N'Normal', N'Utility Bills', 1);
SET @pt = SCOPE_IDENTITY();
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Lijin Punhen', 90, 1, 1);
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Fahim Moinuddin Parkar', NULL, 2, 1);
INSERT INTO dbo.Finance_PredefinedTask (TaxonomyId, TaskName, IsMandatory, SeqNo, SlaText, SlaDays, Priority, AttachmentsHint, IsActive)
 VALUES (345, N'Vendor Reconciliation', 1, 1, N'3Days', 3, N'Normal', N'Approved Vendor Reconciliation, invoices copies', 1);
SET @pt = SCOPE_IDENTITY();
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Manoj Adhikari', 91, 1, 1);
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Diane Novesteras', NULL, 2, 1);
INSERT INTO dbo.Finance_PredefinedTask (TaxonomyId, TaskName, IsMandatory, SeqNo, SlaText, SlaDays, Priority, AttachmentsHint, IsActive)
 VALUES (345, N'Regular Supplier Invoice Booking', 0, 2, N'1Day', 1, N'High', N'Approved Vendor Reconciliation, invoices copies', 1);
SET @pt = SCOPE_IDENTITY();
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Danica Rose Juarez', NULL, 1, 1);
INSERT INTO dbo.Finance_PredefinedTask (TaxonomyId, TaskName, IsMandatory, SeqNo, SlaText, SlaDays, Priority, AttachmentsHint, IsActive)
 VALUES (349, N'Internal Memo Invoice Booking', 1, 1, N'1Day', 1, N'High', N'Internal Memo Copy with Relevant Documents', 1);
SET @pt = SCOPE_IDENTITY();
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Danica Rose Juarez', NULL, 1, 1);
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Diane Novesteras', NULL, 2, 1);
INSERT INTO dbo.Finance_PredefinedTask (TaxonomyId, TaskName, IsMandatory, SeqNo, SlaText, SlaDays, Priority, AttachmentsHint, IsActive)
 VALUES (350, N'Booking of Insurance Refund AP invoice', 1, 1, N'3Days', 3, N'Normal', N'Insurance Credit Note', 1);
SET @pt = SCOPE_IDENTITY();
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Alexandria Nicole Ebrada', NULL, 1, 1);
INSERT INTO dbo.Finance_PredefinedTask (TaxonomyId, TaskName, IsMandatory, SeqNo, SlaText, SlaDays, Priority, AttachmentsHint, IsActive)
 VALUES (351, N'Booking of Customer Refund AP invoice', 1, 1, N'3Days', 3, N'Normal', N'Approved Memo & Relevant Supporting Documents', 1);
SET @pt = SCOPE_IDENTITY();
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Omar Al Saoudi', 79, 1, 1);
INSERT INTO dbo.Finance_PredefinedTask (TaxonomyId, TaskName, IsMandatory, SeqNo, SlaText, SlaDays, Priority, AttachmentsHint, IsActive)
 VALUES (353, N'Utilities Invoice Booking', 1, 1, N'3Days', 3, N'Normal', N'Utility Bills', 1);
SET @pt = SCOPE_IDENTITY();
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Manoj Adhikari', 91, 1, 1);
INSERT INTO dbo.Finance_PredefinedTask (TaxonomyId, TaskName, IsMandatory, SeqNo, SlaText, SlaDays, Priority, AttachmentsHint, IsActive)
 VALUES (371, N'Vendor Reconciliation', 1, 1, N'3Days', 3, N'Normal', N'Approved Vendor Reconciliation, invoices copies', 1);
SET @pt = SCOPE_IDENTITY();
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Manoj Adhikari', 91, 1, 1);
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Diane Novesteras', NULL, 2, 1);
INSERT INTO dbo.Finance_PredefinedTask (TaxonomyId, TaskName, IsMandatory, SeqNo, SlaText, SlaDays, Priority, AttachmentsHint, IsActive)
 VALUES (371, N'Regular Supplier Invoice Booking', 0, 2, N'1Day', 1, N'High', N'Approved Vendor Reconciliation, invoices copies', 1);
SET @pt = SCOPE_IDENTITY();
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Danica Rose Juarez', NULL, 1, 1);
INSERT INTO dbo.Finance_PredefinedTask (TaxonomyId, TaskName, IsMandatory, SeqNo, SlaText, SlaDays, Priority, AttachmentsHint, IsActive)
 VALUES (375, N'Internal Memo Invoice Booking', 1, 1, N'1Day', 1, N'High', N'Internal Memo Copy with Relevant Documents', 1);
SET @pt = SCOPE_IDENTITY();
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Danica Rose Juarez', NULL, 1, 1);
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Diane Novesteras', NULL, 2, 1);
INSERT INTO dbo.Finance_PredefinedTask (TaxonomyId, TaskName, IsMandatory, SeqNo, SlaText, SlaDays, Priority, AttachmentsHint, IsActive)
 VALUES (376, N'Booking of Insurance Refund AP invoice', 1, 1, N'3Days', 3, N'Normal', N'Insurance Credit Note', 1);
SET @pt = SCOPE_IDENTITY();
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Alexandria Nicole Ebrada', NULL, 1, 1);
INSERT INTO dbo.Finance_PredefinedTask (TaxonomyId, TaskName, IsMandatory, SeqNo, SlaText, SlaDays, Priority, AttachmentsHint, IsActive)
 VALUES (377, N'Booking of Customer Refund AP invoice', 1, 1, N'3Days', 3, N'Normal', N'Approved Memo & Relevant Supporting Documents', 1);
SET @pt = SCOPE_IDENTITY();
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Omar Al Saoudi', 79, 1, 1);
INSERT INTO dbo.Finance_PredefinedTask (TaxonomyId, TaskName, IsMandatory, SeqNo, SlaText, SlaDays, Priority, AttachmentsHint, IsActive)
 VALUES (379, N'Utilities Invoice Booking', 1, 1, N'3Days', 3, N'Normal', N'Utility Bills', 1);
SET @pt = SCOPE_IDENTITY();
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Manoj Adhikari', 91, 1, 1);
INSERT INTO dbo.Finance_PredefinedTask (TaxonomyId, TaskName, IsMandatory, SeqNo, SlaText, SlaDays, Priority, AttachmentsHint, IsActive)
 VALUES (397, N'Vendor Reconciliation', 1, 1, N'3Days', 3, N'Normal', N'Approved Vendor Reconciliation, invoices copies', 1);
SET @pt = SCOPE_IDENTITY();
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Manoj Adhikari', 91, 1, 1);
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Diane Novesteras', NULL, 2, 1);
INSERT INTO dbo.Finance_PredefinedTask (TaxonomyId, TaskName, IsMandatory, SeqNo, SlaText, SlaDays, Priority, AttachmentsHint, IsActive)
 VALUES (397, N'Regular Supplier Invoice Booking', 0, 2, N'1Day', 1, N'High', N'Approved Vendor Reconciliation, invoices copies', 1);
SET @pt = SCOPE_IDENTITY();
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Danica Rose Juarez', NULL, 1, 1);
INSERT INTO dbo.Finance_PredefinedTask (TaxonomyId, TaskName, IsMandatory, SeqNo, SlaText, SlaDays, Priority, AttachmentsHint, IsActive)
 VALUES (401, N'Internal Memo Invoice Booking', 1, 1, N'1Day', 1, N'High', N'Internal Memo Copy with Relevant Documents', 1);
SET @pt = SCOPE_IDENTITY();
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Danica Rose Juarez', NULL, 1, 1);
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Diane Novesteras', NULL, 2, 1);
INSERT INTO dbo.Finance_PredefinedTask (TaxonomyId, TaskName, IsMandatory, SeqNo, SlaText, SlaDays, Priority, AttachmentsHint, IsActive)
 VALUES (402, N'Booking of Insurance Refund AP invoice', 1, 1, N'3Days', 3, N'Normal', N'Insurance Credit Note', 1);
SET @pt = SCOPE_IDENTITY();
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Alexandria Nicole Ebrada', NULL, 1, 1);
INSERT INTO dbo.Finance_PredefinedTask (TaxonomyId, TaskName, IsMandatory, SeqNo, SlaText, SlaDays, Priority, AttachmentsHint, IsActive)
 VALUES (403, N'Booking of Customer Refund AP invoice', 1, 1, N'3Days', 3, N'Normal', N'Approved Memo & Relevant Supporting Documents', 1);
SET @pt = SCOPE_IDENTITY();
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Omar Al Saoudi', 79, 1, 1);
INSERT INTO dbo.Finance_PredefinedTask (TaxonomyId, TaskName, IsMandatory, SeqNo, SlaText, SlaDays, Priority, AttachmentsHint, IsActive)
 VALUES (405, N'Utilities Invoice Booking', 1, 1, N'3Days', 3, N'Normal', N'Utility Bills', 1);
SET @pt = SCOPE_IDENTITY();
INSERT INTO dbo.Finance_PredefinedTaskAssignee (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive) VALUES (@pt, N'Diane Novesteras', NULL, 1, 1);
GO
-- tasks inserted: 96; assignee rows: 196
