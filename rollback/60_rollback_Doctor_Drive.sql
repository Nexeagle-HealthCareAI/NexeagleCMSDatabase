-- Rollback of 60_CMSDatabase_Doctor_Drive.sql. Leads made from joins stay in CmsSalesLeads.
USE CMSDatabase;
GO
IF COL_LENGTH('dbo.WaAutoRules', 'DriveText') IS NOT NULL ALTER TABLE dbo.WaAutoRules DROP COLUMN DriveText;
GO
IF OBJECT_ID('dbo.DriveJoins', 'U') IS NOT NULL DROP TABLE dbo.DriveJoins;
IF OBJECT_ID('dbo.DriveLinks', 'U') IS NOT NULL DROP TABLE dbo.DriveLinks;
IF OBJECT_ID('dbo.DriveSettings', 'U') IS NOT NULL DROP TABLE dbo.DriveSettings;
GO
