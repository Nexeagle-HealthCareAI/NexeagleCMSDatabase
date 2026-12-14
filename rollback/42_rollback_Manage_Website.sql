-- Rollback of 42 · Manage Website. Removes the tables and the website permissions (work.claude grants stay).
USE CMSDatabase;
GO

-- sqlcmd starts with QUOTED_IDENTIFIER OFF; filtered indexes and computed columns need it ON.
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

DELETE rp FROM dbo.CmsRolePermissions rp
JOIN dbo.CmsPermissions p ON p.PermissionId = rp.PermissionId
WHERE p.[Key] IN ('website.view', 'website.edit', 'website.publish');
DELETE dbo.CmsUserPermissions WHERE PermissionId IN (SELECT PermissionId FROM dbo.CmsPermissions WHERE [Key] IN ('website.view', 'website.edit', 'website.publish'));
DELETE dbo.CmsPermissions WHERE [Key] IN ('website.view', 'website.edit', 'website.publish');
GO

IF OBJECT_ID('dbo.SitePageTexts', 'U') IS NOT NULL DROP TABLE dbo.SitePageTexts;
IF OBJECT_ID('dbo.SitePlaces', 'U') IS NOT NULL DROP TABLE dbo.SitePlaces;
GO
