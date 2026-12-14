-- Rollback for 44_CMSDatabase_Business_Profiles.sql. Run only after the API that uses it has been rolled back.
USE CMSDatabase;
GO

-- sqlcmd starts with QUOTED_IDENTIFIER OFF; filtered indexes and computed columns need it ON.
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

DELETE rp FROM dbo.CmsRolePermissions rp JOIN dbo.CmsPermissions p ON p.PermissionId = rp.PermissionId WHERE p.[Key] IN ('profiles.view', 'profiles.edit');
DELETE FROM dbo.CmsPermissions WHERE [Key] IN ('profiles.view', 'profiles.edit');
GO

IF COL_LENGTH('dbo.GoogleAccounts', 'BusinessLocationName') IS NOT NULL
    ALTER TABLE dbo.GoogleAccounts DROP COLUMN BusinessAccountName, BusinessLocationName, BusinessLocationTitle;
GO

IF OBJECT_ID('dbo.BrandChannels', 'U') IS NOT NULL DROP TABLE dbo.BrandChannels;
IF OBJECT_ID('dbo.BrandProfiles', 'U') IS NOT NULL DROP TABLE dbo.BrandProfiles;
GO
