-- =============================================================================
-- CMSDatabase -- Bot health page: bot-observability.view permission
-- =============================================================================
-- The CMS "Bot health" page shows how the WhatsApp bot's LLM calls are doing
-- (volume, speed, fallbacks, errors). It holds timings and error kinds only, no
-- message text and no phone numbers. The CMS API route is gated by
-- bot-observability.view, and the CMS web app uses the same key for the menu.
--
--   bot-observability.view   granted to the Administrator role here, to nobody
--                            else. Give it to others from Users & Access.
--                            People sign in again to pick up a new permission.
-- Idempotent and safe to re-run.
-- =============================================================================

USE CMSDatabase;
GO

SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
GO

IF NOT EXISTS (SELECT 1 FROM dbo.CmsPermissions WHERE [Key] = 'bot-observability.view')
BEGIN
    INSERT INTO dbo.CmsPermissions (PermissionId, [Key], PageKey, Action, DisplayName, Category, SortOrder)
    VALUES (NEWID(), 'bot-observability.view', 'bot-observability', 'view', 'See WhatsApp bot health', 'WhatsApp Bot', 120);
    PRINT 'Permission added: bot-observability.view';
END
ELSE PRINT 'Permission already exists: bot-observability.view';
GO

INSERT INTO dbo.CmsRolePermissions (RoleId, PermissionId)
SELECT 'B0000001-0000-0000-0000-000000000001', c.PermissionId
FROM dbo.CmsPermissions c
WHERE c.[Key] = 'bot-observability.view'
  AND NOT EXISTS (
      SELECT 1 FROM dbo.CmsRolePermissions rp
      WHERE rp.RoleId = 'B0000001-0000-0000-0000-000000000001' AND rp.PermissionId = c.PermissionId
  );

PRINT CONCAT('Administrator grants added: ', @@ROWCOUNT);
GO
