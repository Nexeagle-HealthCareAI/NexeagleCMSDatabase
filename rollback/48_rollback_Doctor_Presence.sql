-- Rollback for 48_CMSDatabase_Doctor_Presence.sql. Run only after the API that uses it has been rolled back.
USE CMSDatabase;
GO
IF OBJECT_ID('dbo.DoctorPresence', 'U') IS NOT NULL DROP TABLE dbo.DoctorPresence;
GO
