-- =============================================================================
-- CMSDatabase -- Claude on the Daily Work Board
-- =============================================================================
-- Run after scripts 01 to 39.
--
-- A team member can connect Claude (claude.ai, the Claude apps) to the CMS and ask it to work on the
-- Daily Work Board as them: list their items, move an item along, comment, add a task. Claude reaches
-- the CMS API's /mcp endpoint with a token the person granted on the CMS "Connect Claude" page.
--
--   CmsOAuthClients     apps that registered themselves to ask for sign-in (Claude registers once)
--   CmsOAuthCodes       one-time codes handed back to the app after the person presses Allow (10 minutes)
--   CmsAppConnections   one row per connection: the person, the app, hashes of its tokens, when it
--                       was last used, when it ends. Disconnecting sets RevokedAt; the next call fails.
--   WorkItemHistory.Via, WorkItemComments.Via
--                       'claude' when the change or comment came through Claude, so the history shows it.
--   work.claude         permission to connect Claude at all. Roles that open the board get it; an
--                       admin can take it away from a role or a person.
--
-- Tokens are never stored, only their SHA-256 hashes. Safe to run more than once.
-- =============================================================================

USE CMSDatabase;
GO

SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- ── CmsOAuthClients ──────────────────────────────────────────────────────────
IF OBJECT_ID('dbo.CmsOAuthClients', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.CmsOAuthClients (
        ClientId      NVARCHAR(100)  NOT NULL,
        ClientName    NVARCHAR(200)  NOT NULL,
        RedirectUris  NVARCHAR(2000) NOT NULL,   -- JSON array of exact redirect addresses
        CreatedAt     DATETIME2      NOT NULL,
        CONSTRAINT PK_CmsOAuthClients PRIMARY KEY (ClientId)
    );
    PRINT 'Created table: CmsOAuthClients';
END
ELSE PRINT 'Table already exists: CmsOAuthClients';
GO

-- ── CmsOAuthCodes ────────────────────────────────────────────────────────────
IF OBJECT_ID('dbo.CmsOAuthCodes', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.CmsOAuthCodes (
        CodeHash       NVARCHAR(64)     NOT NULL,
        ClientId       NVARCHAR(100)    NOT NULL,
        UserId         UNIQUEIDENTIFIER NOT NULL,
        RedirectUri    NVARCHAR(500)    NOT NULL,
        CodeChallenge  NVARCHAR(128)    NOT NULL,   -- PKCE, S256 only
        ExpiresAt      DATETIME2        NOT NULL,
        UsedAt         DATETIME2        NULL,
        CreatedAt      DATETIME2        NOT NULL,
        CONSTRAINT PK_CmsOAuthCodes        PRIMARY KEY (CodeHash),
        CONSTRAINT FK_CmsOAuthCodes_Client FOREIGN KEY (ClientId) REFERENCES dbo.CmsOAuthClients (ClientId) ON DELETE CASCADE,
        CONSTRAINT FK_CmsOAuthCodes_User   FOREIGN KEY (UserId)   REFERENCES dbo.CmsUsers (UserId) ON DELETE CASCADE
    );
    PRINT 'Created table: CmsOAuthCodes';
END
ELSE PRINT 'Table already exists: CmsOAuthCodes';
GO

-- ── CmsAppConnections ────────────────────────────────────────────────────────
IF OBJECT_ID('dbo.CmsAppConnections', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.CmsAppConnections (
        ConnectionId      UNIQUEIDENTIFIER NOT NULL,
        UserId            UNIQUEIDENTIFIER NOT NULL,
        ClientId          NVARCHAR(100)    NOT NULL,
        AppName           NVARCHAR(200)    NOT NULL,
        AccessTokenHash   NVARCHAR(64)     NOT NULL,
        AccessExpiresAt   DATETIME2        NOT NULL,
        RefreshTokenHash  NVARCHAR(64)     NOT NULL,
        RefreshExpiresAt  DATETIME2        NOT NULL,
        CreatedAt         DATETIME2        NOT NULL,
        LastUsedAt        DATETIME2        NULL,
        RevokedAt         DATETIME2        NULL,
        RevokedByUserId   UNIQUEIDENTIFIER NULL,
        CONSTRAINT PK_CmsAppConnections        PRIMARY KEY (ConnectionId),
        CONSTRAINT FK_CmsAppConnections_User   FOREIGN KEY (UserId)   REFERENCES dbo.CmsUsers (UserId) ON DELETE CASCADE,
        CONSTRAINT FK_CmsAppConnections_Client FOREIGN KEY (ClientId) REFERENCES dbo.CmsOAuthClients (ClientId)
    );
    CREATE UNIQUE INDEX UX_CmsAppConnections_Access  ON dbo.CmsAppConnections (AccessTokenHash);
    CREATE UNIQUE INDEX UX_CmsAppConnections_Refresh ON dbo.CmsAppConnections (RefreshTokenHash);
    CREATE INDEX IX_CmsAppConnections_User ON dbo.CmsAppConnections (UserId, RevokedAt);
    PRINT 'Created table: CmsAppConnections';
END
ELSE PRINT 'Table already exists: CmsAppConnections';
GO

-- ── Via on history and comments ──────────────────────────────────────────────
IF COL_LENGTH('dbo.WorkItemHistory', 'Via') IS NULL
BEGIN
    ALTER TABLE dbo.WorkItemHistory ADD Via NVARCHAR(20) NULL;
    PRINT 'Added column: WorkItemHistory.Via';
END
GO
IF COL_LENGTH('dbo.WorkItemComments', 'Via') IS NULL
BEGIN
    ALTER TABLE dbo.WorkItemComments ADD Via NVARCHAR(20) NULL;
    PRINT 'Added column: WorkItemComments.Via';
END
GO

-- ── Permission ───────────────────────────────────────────────────────────────
MERGE dbo.CmsPermissions AS target
USING (VALUES
    ('work.claude', 'work', 'claude', 'Use the Daily Work Board from Claude', 95)
) AS source ([Key], PageKey, Action, DisplayName, SortOrder)
ON target.[Key] = source.[Key]
WHEN NOT MATCHED THEN
    INSERT (PermissionId, [Key], PageKey, Action, DisplayName, Category, SortOrder)
    VALUES (NEWID(), source.[Key], source.PageKey, source.Action, source.DisplayName, 'Daily Work Board', source.SortOrder)
WHEN MATCHED THEN
    UPDATE SET DisplayName = source.DisplayName, SortOrder = source.SortOrder;
PRINT CONCAT('Claude permission added or updated: ', @@ROWCOUNT);
GO

-- Every role that can open the board can connect Claude to it (only when the permission is new to that role).
INSERT INTO dbo.CmsRolePermissions (RoleId, PermissionId)
SELECT DISTINCT rp.RoleId, c.PermissionId
FROM dbo.CmsRolePermissions rp
JOIN dbo.CmsPermissions v ON v.PermissionId = rp.PermissionId AND v.[Key] = 'work.view'
CROSS JOIN (SELECT PermissionId FROM dbo.CmsPermissions WHERE [Key] = 'work.claude') c
WHERE NOT EXISTS (SELECT 1 FROM dbo.CmsRolePermissions x WHERE x.RoleId = rp.RoleId AND x.PermissionId = c.PermissionId);
PRINT CONCAT('Claude grants added: ', @@ROWCOUNT);
GO

PRINT '40_CMSDatabase_Claude_Connector: ready';
GO
