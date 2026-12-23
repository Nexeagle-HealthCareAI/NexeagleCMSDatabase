-- =============================================================================
-- Rollback for 56_CMSDatabase_Bot_Observability_Permission.sql
-- =============================================================================
-- Removes bot-observability.view. Nobody can open the Bot health page after this.
-- =============================================================================

USE CMSDatabase;
GO

DELETE rp FROM dbo.CmsRolePermissions rp
JOIN dbo.CmsPermissions p ON p.PermissionId = rp.PermissionId WHERE p.[Key] = 'bot-observability.view';
DELETE up FROM dbo.CmsUserPermissions up
JOIN dbo.CmsPermissions p ON p.PermissionId = up.PermissionId WHERE p.[Key] = 'bot-observability.view';
DELETE FROM dbo.CmsPermissions WHERE [Key] = 'bot-observability.view';
GO
