-- Undo 40_CMSDatabase_Claude_Connector.sql: drops the Claude connection tables, the Via columns and the
-- work.claude permission. Every Claude connection ends; board history loses its "via Claude" marks.
USE CMSDatabase;
GO
IF OBJECT_ID('dbo.CmsAppConnections', 'U') IS NOT NULL DROP TABLE dbo.CmsAppConnections;
IF OBJECT_ID('dbo.CmsOAuthCodes', 'U') IS NOT NULL DROP TABLE dbo.CmsOAuthCodes;
IF OBJECT_ID('dbo.CmsOAuthClients', 'U') IS NOT NULL DROP TABLE dbo.CmsOAuthClients;
GO
IF COL_LENGTH('dbo.WorkItemHistory', 'Via') IS NOT NULL ALTER TABLE dbo.WorkItemHistory DROP COLUMN Via;
IF COL_LENGTH('dbo.WorkItemComments', 'Via') IS NOT NULL ALTER TABLE dbo.WorkItemComments DROP COLUMN Via;
GO
DELETE rp FROM dbo.CmsRolePermissions rp JOIN dbo.CmsPermissions p ON p.PermissionId = rp.PermissionId WHERE p.[Key] = 'work.claude';
IF OBJECT_ID('dbo.CmsUserPermissions', 'U') IS NOT NULL
    DELETE up FROM dbo.CmsUserPermissions up JOIN dbo.CmsPermissions p ON p.PermissionId = up.PermissionId WHERE p.[Key] = 'work.claude';
DELETE FROM dbo.CmsPermissions WHERE [Key] = 'work.claude';
GO
PRINT '40_rollback_Claude_Connector: done';
GO
