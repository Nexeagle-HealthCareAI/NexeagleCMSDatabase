-- =============================================================================
-- CMSDatabase -- Unclaimed doctors on Doctor Dekho: permissions
-- =============================================================================
-- Run after scripts 01 to 38.
--
-- CMS → Doctors → Doctor Dekho gets the tabs Unclaimed doctors, Requests, Help calls and Follow-ups
-- (plan: claude/unclaimed-doctors-plan.md). The data lives in the 1HMS database and is reached through
-- 1HMSAPI's /internal/unclaimed routes, so this script only adds the permissions:
--
--   unclaimed.view     see unclaimed doctors, requests, help calls and follow-ups (patient numbers masked)
--   unclaimed.edit     add and change doctors and clinics, Quick add, Excel import
--   unclaimed.publish  publish and delist, mark the registration checked, link a claimed doctor
--   requests.handle    work the request, help-call and follow-up queues; see patient numbers
--
-- Administrator gets all; Manager gets all; Support agent gets view and requests.handle.
-- Safe to run more than once. People see new permissions when they next sign in.
-- =============================================================================

USE CMSDatabase;
GO

SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

MERGE dbo.CmsPermissions AS target
USING (VALUES
    ('unclaimed.view',    'unclaimed', 'view',    'See unclaimed doctors, requests, help calls and follow-ups',        150),
    ('unclaimed.edit',    'unclaimed', 'edit',    'Add and change unclaimed doctors and clinics, and import them',     151),
    ('unclaimed.publish', 'unclaimed', 'publish', 'Publish and delist unclaimed doctors on Doctor Dekho',              152),
    ('requests.handle',   'requests',  'handle',  'Answer appointment requests and help calls, and see patient numbers', 153)
) AS source ([Key], PageKey, Action, DisplayName, SortOrder)
ON target.[Key] = source.[Key]
WHEN NOT MATCHED THEN
    INSERT (PermissionId, [Key], PageKey, Action, DisplayName, Category, SortOrder)
    VALUES (NEWID(), source.[Key], source.PageKey, source.Action, source.DisplayName, 'Doctor Dekho & insights', source.SortOrder)
WHEN MATCHED THEN
    UPDATE SET DisplayName = source.DisplayName, Category = 'Doctor Dekho & insights', SortOrder = source.SortOrder;
PRINT CONCAT('Unclaimed doctor permissions added or updated: ', @@ROWCOUNT);
GO

DECLARE @Grants TABLE (RoleId UNIQUEIDENTIFIER, [Key] NVARCHAR(100));
INSERT @Grants SELECT 'B0000001-0000-0000-0000-000000000001', [Key] FROM dbo.CmsPermissions WHERE [Key] LIKE 'unclaimed.%' OR [Key] = 'requests.handle';  -- Administrator
INSERT @Grants SELECT 'B0000001-0000-0000-0000-000000000004', [Key] FROM dbo.CmsPermissions WHERE [Key] LIKE 'unclaimed.%' OR [Key] = 'requests.handle';  -- Manager
INSERT @Grants VALUES
    ('B0000001-0000-0000-0000-000000000002', 'unclaimed.view'),    -- Support agent
    ('B0000001-0000-0000-0000-000000000002', 'requests.handle');

INSERT INTO dbo.CmsRolePermissions (RoleId, PermissionId)
SELECT DISTINCT g.RoleId, p.PermissionId
FROM @Grants g
JOIN dbo.CmsPermissions p ON p.[Key] = g.[Key]
JOIN dbo.CmsRoles r ON r.RoleId = g.RoleId
WHERE NOT EXISTS (SELECT 1 FROM dbo.CmsRolePermissions rp WHERE rp.RoleId = g.RoleId AND rp.PermissionId = p.PermissionId);
PRINT CONCAT('Unclaimed doctor grants added: ', @@ROWCOUNT);
GO
