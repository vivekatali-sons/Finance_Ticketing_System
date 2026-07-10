SET NOCOUNT ON; SET XACT_ABORT ON;
BEGIN TRAN;
-- 1. Users.BusinessUnit text column
IF NOT EXISTS (SELECT 1 FROM sys.columns WHERE object_id=OBJECT_ID('dbo.Users') AND name='BusinessUnit') ALTER TABLE dbo.Users ADD BusinessUnit NVARCHAR(150) NULL;

-- 2. staging map of the matched finance staff
IF OBJECT_ID('tempdb..#map') IS NOT NULL DROP TABLE #map;
CREATE TABLE #map (AssigneeName NVARCHAR(200), FullName NVARCHAR(200), Email NVARCHAR(200), EmpId NVARCHAR(50), BU NVARCHAR(150));
INSERT INTO #map (AssigneeName,FullName,Email,EmpId,BU) VALUES
(N'Abdallah Moustafa Abdalla Farahat',N'Abdallah Moustafa Abdallah Farahat',N'ABDALLAH.FARAHAT@IEM.AE',N'00800316',N'50001569'),
(N'Ahmad Basil Salah Babaa',N'Ahmad Basil Salah Babaa',N'AHMAD.BASIL@ALI-SONS.COM',N'00300126',N'50050080'),
(N'Arwa Mohsen Mohammed Harhara',N'Arwa Harhara',N'arwa.harhara@ali-sons.com',N'103771',N'69011'),
(N'Aysha Abdullah Al Menhali',N'Aysha Abdullah Al Menhali',N'aysha.menhali@ali-sons.com',N'103716',N'69011'),
(N'Ghabreil Kourieh',N'Ghabreil Kourieh',N'ghabreil.kourieh@ali-sons.com',N'103739',N'69011'),
(N'HUDA MOHAMED MOHAMED NASRALLA KISHTA',N'Huda Mohamed Mohamed Nasralla Kishta',N'huda.kishta@ali-sons.com',N'103760',N'69011'),
(N'Jeanar Malabanan Galicia',N'Jeanar Malabanan Galicia',N'JEANAR.MALABANAN@ALI-SONS.COM',N'00300200',N'50050082'),
(N'Joyanne Paguia Zuela',N'Joyanne Zuela',N'joyanne.zuela@ali-sons.com',N'103645',N'69011'),
(N'Lijin Punhen',N'Lijin Punhen',N'lijin.punhen@ali-sons.com',N'103773',N'69011'),
(N'Manoj Adhikari',N'Manoj Adhikari',N'manoj.adhikari@ali-sons.com',N'103687',N'69011'),
(N'Moaatz Mohamed Fathi Elbadrawi Elmoghazi',N'MOAATZ MOHAMED FATHI ELBADRAWI ELMOGHAZI',N'moaatz.elmoghazi@emarataloula.com',N'0045863',N'NULL'),
(N'Mohamed Arafath Zahir Hussain',N'Mohamed Arafath Zahir Hussain',N'mohamed.arafath@ali-sons.com',N'00000325',N'69011'),
(N'Mohammed Saleh Ahmed Al-Sharafi',N'Mohammed Saleh Ahmed Al-Sharafi',N'mohammed.alsharafi@ali-sons.com',N'00000309',N'69011'),
(N'Muhammed Musamil',N'Muhammed Musamil Vadakkepurath',N'muhammed.vadakkepurath@ali-sons.com',N'103774',N'69011'),
(N'Najibudheen Tharakath',N'Najibudheen Tharakath',N'najibudheen.tharakath@ali-sons.com',N'00000310',N'69011'),
(N'Noor Mohamed Bahurutheen Noor Mohamed',N'Noor Mohamed Bahurutheen Noor Mohamed',N'BAHURUTHEEN.NOOR@ALI-SONS.COM',N'00202435',N'50000839'),
(N'Omar Al saoudi',N'Omar Al Saoudi',N'omar.alsaoudi@ali-sons.com',N'103743',N'69011'),
(N'Rehan Shahid Muhammad Shahid',N'Rehan Shahid Muhammad Shahid',N'REHAN.SHAHID@ALI-SONS.COM',N'00200776',N'50000839'),
(N'Renuka Kaushal',N'Renuka Kaushal',N'renuka.kaushal@ali-sons.com',N'103610',N'69011'),
(N'Salman Farsi Ibralebbe Aliyar',N'Salman Farsi Ibralebbe Aliyar',N'salman.aliyar@ali-sons.com',N'00000302',N'69011'),
(N'Sarfaraz Hussain Muhammad Hussain',N'Sarfaraz Hussain Muhammad Hussain',N'NULL',N'00203960',N'50000829'),
(N'Sharfudeen Abdul Hameed',N'Sharfudeen Abdul Hameed',N'sharfudeen.hameed@ali-sons.com',N'00400007',N'69011'),
(N'Suaad Ahmed Saleh Ali Almessabi',N'Suaad Ahmed Saleh Ali Almessabi',N'SUAAD.ALMESSABI@ALI-SONS.COM',N'00203869',N'50000829'),
(N'Walid Ahmed Abdelshafie Abdelrahman',N'Walid Ahmed Abdelshafie Abdelrahman',N'WALID.ABDELRAHMAN@ALI-SONS.COM',N'00021084',N'50050011');

-- 3. Technicians upsert (by email)
INSERT INTO dbo.Technicians (TECHNICIAN_NAME, Emp_EmailID, TECHNICIAN_EMPID, ISDELETED)
SELECT m.FullName, m.Email, m.EmpId, 0 FROM #map m
WHERE NOT EXISTS (SELECT 1 FROM dbo.Technicians t WHERE t.Emp_EmailID = m.Email);

-- 4. Users upsert (by email); role 4 = Assignee, SSO-only password
INSERT INTO dbo.Users (Username, PasswordHash, Email, FullName, Role, RoleId, IsActive, CreatedDate, BusinessUnit)
SELECT m.Email, N'$2a$11$bPd1FQqtXAf0NchuKY6Vy.AaOg2SZLwt5srbbkaeLaK5pcjZaHOk.', m.Email, m.FullName, N'Assignee', 4, 1, GETDATE(), m.BU FROM #map m
WHERE NOT EXISTS (SELECT 1 FROM dbo.Users u WHERE u.Email = m.Email OR u.Username = m.Email);
UPDATE u SET u.BusinessUnit = m.BU FROM dbo.Users u JOIN #map m ON m.Email = u.Email WHERE u.BusinessUnit IS NULL;

-- 5. Re-point round-robin keys to Technicians.TECHNICIANID (fix wrong Users.UserId values)
UPDATE dbo.Finance_TaxonomyAssignee SET TechnicianId = NULL;
UPDATE a SET a.TechnicianId = t.TECHNICIANID
FROM dbo.Finance_TaxonomyAssignee a
JOIN #map m ON m.AssigneeName = a.AssigneeName
JOIN dbo.Technicians t ON t.Emp_EmailID = m.Email;

COMMIT;
SELECT 'matched_provisioned' k, COUNT(*) v FROM #map
UNION ALL SELECT 'assignee_rows_linked', COUNT(*) FROM dbo.Finance_TaxonomyAssignee WHERE TechnicianId IS NOT NULL
UNION ALL SELECT 'assignee_rows_unlinked', COUNT(*) FROM dbo.Finance_TaxonomyAssignee WHERE TechnicianId IS NULL;