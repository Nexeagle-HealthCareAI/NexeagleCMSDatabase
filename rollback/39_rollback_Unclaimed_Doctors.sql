-- Rollback for schema/39_CMSDatabase_Unclaimed_Doctors.sql: removes the four permissions and their grants.
-- The unclaimed doctors themselves are in the 1HMS database and are not touched.
USE CMSDatabase;
GO

DELETE rp FROM dbo.CmsRolePermissions rp
JOIN dbo.CmsPermissions p ON p.PermissionId = rp.PermissionId
WHERE p.[Key] IN ('unclaimed.view', 'unclaimed.edit', 'unclaimed.publish', 'requests.handle');

DELETE up FROM dbo.CmsUserPermissions up
JOIN dbo.CmsPermissions p ON p.PermissionId = up.PermissionId
WHERE p.[Key] IN ('unclaimed.view', 'unclaimed.edit', 'unclaimed.publish', 'requests.handle');

DELETE FROM dbo.CmsPermissions WHERE [Key] IN ('unclaimed.view', 'unclaimed.edit', 'unclaimed.publish', 'requests.handle');
GO
