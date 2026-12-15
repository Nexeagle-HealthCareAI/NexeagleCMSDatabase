-- Rollback for 55_CMSDatabase_Doctor_Records.sql: removes the team's doctor records and the degree column on DoctorPresence.
USE CMSDatabase;
GO

-- sqlcmd starts with QUOTED_IDENTIFIER OFF; filtered indexes and computed columns need it ON.
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

IF OBJECT_ID('dbo.DoctorRecords', 'U') IS NOT NULL DROP TABLE dbo.DoctorRecords;
GO
IF COL_LENGTH('dbo.DoctorPresence', 'Qualifications') IS NOT NULL
    ALTER TABLE dbo.DoctorPresence DROP COLUMN Qualifications;
GO
