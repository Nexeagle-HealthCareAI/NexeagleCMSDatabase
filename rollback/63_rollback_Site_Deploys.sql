-- Rollback of 63_CMSDatabase_Site_Deploys.sql.
USE CMSDatabase;
GO
DELETE rp FROM dbo.CmsRolePermissions rp JOIN dbo.CmsPermissions p ON p.PermissionId = rp.PermissionId WHERE p.[Key] = 'website.deploy';
DELETE FROM dbo.CmsPermissions WHERE [Key] = 'website.deploy';
GO
IF OBJECT_ID('dbo.SiteDeploys', 'U') IS NOT NULL DROP TABLE dbo.SiteDeploys;
GO
IF OBJECT_ID('dbo.SiteRepos', 'U') IS NOT NULL DROP TABLE dbo.SiteRepos;
GO
