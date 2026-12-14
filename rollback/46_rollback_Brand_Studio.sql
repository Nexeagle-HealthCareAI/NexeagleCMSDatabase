-- Rollback for 46_CMSDatabase_Brand_Studio.sql. Run only after the API that uses it has been rolled back.
USE CMSDatabase;
GO

-- sqlcmd starts with QUOTED_IDENTIFIER OFF; filtered indexes and computed columns need it ON.
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

DELETE rp FROM dbo.CmsRolePermissions rp JOIN dbo.CmsPermissions p ON p.PermissionId = rp.PermissionId
WHERE p.[Key] IN ('brand.view', 'brand.write', 'brand.approve', 'brand.health');
DELETE up FROM dbo.CmsUserPermissions up JOIN dbo.CmsPermissions p ON p.PermissionId = up.PermissionId
WHERE p.[Key] IN ('brand.view', 'brand.write', 'brand.approve', 'brand.health');
DELETE FROM dbo.CmsPermissions WHERE [Key] IN ('brand.view', 'brand.write', 'brand.approve', 'brand.health');
GO

IF OBJECT_ID('dbo.BrandPieces', 'U') IS NOT NULL DROP TABLE dbo.BrandPieces;
IF OBJECT_ID('dbo.BrandAnswers', 'U') IS NOT NULL DROP TABLE dbo.BrandAnswers;
IF OBJECT_ID('dbo.BrandQuestions', 'U') IS NOT NULL DROP TABLE dbo.BrandQuestions;
GO
