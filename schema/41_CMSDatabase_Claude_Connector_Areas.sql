-- =============================================================================
-- 41 · Claude connector: from the Daily Work Board to the CMS areas
--
-- Claude can now work in the Health Wiki (drafts, SEO check, sending for review), Keywords and SEO,
-- Google figures, sales leads and WhatsApp broadcasts, each only as far as the person's role allows.
--   work.claude   renamed "Use the CMS from Claude".
--                 Roles that have any of those areas get it too (only where it is new to the role);
--                 an admin can take it away from a role or a person as before.
-- No tables change. Safe to run more than once.
-- =============================================================================

USE CMSDatabase;
GO

UPDATE dbo.CmsPermissions
SET DisplayName = 'Use the CMS from Claude'
WHERE [Key] = 'work.claude';
PRINT CONCAT('Claude permission renamed: ', @@ROWCOUNT);
GO

INSERT INTO dbo.CmsRolePermissions (RoleId, PermissionId)
SELECT DISTINCT rp.RoleId, c.PermissionId
FROM dbo.CmsRolePermissions rp
JOIN dbo.CmsPermissions area ON area.PermissionId = rp.PermissionId
    AND area.[Key] IN ('health-wiki.manage', 'keywords.view', 'google.view', 'marketing.view', 'whatsapp.view')
CROSS JOIN (SELECT PermissionId FROM dbo.CmsPermissions WHERE [Key] = 'work.claude') c
WHERE NOT EXISTS (SELECT 1 FROM dbo.CmsRolePermissions x WHERE x.RoleId = rp.RoleId AND x.PermissionId = c.PermissionId);
PRINT CONCAT('Claude grants added for the new areas: ', @@ROWCOUNT);
GO
