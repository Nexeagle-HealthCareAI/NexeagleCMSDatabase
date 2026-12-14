-- Rollback for 48_CMSDatabase_Doctor_Presence.sql. Run only after the API that uses it has been rolled back.
USE CMSDatabase;
GO

-- sqlcmd starts with QUOTED_IDENTIFIER OFF; filtered indexes and computed columns need it ON.
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO
IF OBJECT_ID('dbo.DoctorPresence', 'U') IS NOT NULL DROP TABLE dbo.DoctorPresence;
GO
