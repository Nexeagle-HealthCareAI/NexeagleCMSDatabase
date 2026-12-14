-- Rollback for 47_CMSDatabase_Google_Reviews_Indexing.sql. Run only after the API that uses it has been rolled back.
USE CMSDatabase;
GO

-- sqlcmd starts with QUOTED_IDENTIFIER OFF; filtered indexes and computed columns need it ON.
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

DELETE rp FROM dbo.CmsRolePermissions rp JOIN dbo.CmsPermissions p ON p.PermissionId = rp.PermissionId WHERE p.[Key] = 'google.reviews';
DELETE up FROM dbo.CmsUserPermissions up JOIN dbo.CmsPermissions p ON p.PermissionId = up.PermissionId WHERE p.[Key] = 'google.reviews';
DELETE FROM dbo.CmsPermissions WHERE [Key] = 'google.reviews';
GO

IF OBJECT_ID('dbo.GoogleSitemaps', 'U') IS NOT NULL DROP TABLE dbo.GoogleSitemaps;
IF OBJECT_ID('dbo.GoogleIndexChecks', 'U') IS NOT NULL DROP TABLE dbo.GoogleIndexChecks;
IF OBJECT_ID('dbo.GoogleReviewSettings', 'U') IS NOT NULL DROP TABLE dbo.GoogleReviewSettings;
IF OBJECT_ID('dbo.GoogleReviews', 'U') IS NOT NULL DROP TABLE dbo.GoogleReviews;
GO
