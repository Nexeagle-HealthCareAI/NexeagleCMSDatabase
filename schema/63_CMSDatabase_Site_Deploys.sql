-- =============================================================================
-- 63 · Websites → Deploys (MARKETING-27): nexeagle.com and Doctor Dekho deployed from the CMS
--
--   SiteRepos    one row per website: its GitHub repo, workflow and branches, the Dev and Prod addresses the CMS checks
--                after each deploy, and whether a Prod deploy that fails its check rolls back by itself.
--   SiteDeploys  every deploy the CMS sees or starts: a push, a Redeploy, a Promote (dev merged into main), a Rollback
--                to an earlier image, or an automatic rollback. The GitHub Actions run, the commit and image tag, its
--                state, and the CMS's own check of the site afterwards.
--
-- The CMS reaches GitHub through the "NexEagle CMS" GitHub App (GitHub__AppId and GitHub__PrivateKey on the server),
-- installed on the two repos only. New permission website.deploy (Administrator and Manager).
-- Safe to run more than once. Run BEFORE deploying the CMS API.
-- =============================================================================

USE CMSDatabase;
GO

SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

IF OBJECT_ID('dbo.SiteRepos', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.SiteRepos (
        Site          NVARCHAR(20)  NOT NULL CONSTRAINT PK_SiteRepos PRIMARY KEY,   -- nexeagle | doctordekho
        Owner         NVARCHAR(100) NOT NULL,
        Repo          NVARCHAR(100) NOT NULL,
        Workflow      NVARCHAR(100) NOT NULL CONSTRAINT DF_SiteRepos_Workflow DEFAULT ('deploy.yml'),
        DevBranch     NVARCHAR(100) NOT NULL CONSTRAINT DF_SiteRepos_DevBranch DEFAULT ('dev'),
        ProdBranch    NVARCHAR(100) NOT NULL CONSTRAINT DF_SiteRepos_ProdBranch DEFAULT ('main'),
        DevUrl        NVARCHAR(200) NOT NULL,
        ProdUrl       NVARCHAR(200) NOT NULL,
        CheckPaths    NVARCHAR(600) NULL,       -- extra pages to check after a deploy, comma separated
        AutoRollback  BIT           NOT NULL CONSTRAINT DF_SiteRepos_AutoRollback DEFAULT (1),
        UpdatedAt     DATETIME2(3)  NOT NULL CONSTRAINT DF_SiteRepos_UpdatedAt DEFAULT (SYSUTCDATETIME())
    );
    PRINT 'Created table: SiteRepos';
END
GO

MERGE dbo.SiteRepos AS t
USING (VALUES
    ('nexeagle',    'Nexeagle-HealthCareAI', 'NexEagleWebsite', 'https://nexeagle-dev.nexeagle.com',    'https://nexeagle.com',             '/solutions/1hms,/for/doctors,/1000-doctors'),
    ('doctordekho', 'Nexeagle-HealthCareAI', 'DoctorDekhoWeb',  'https://doctordekho-dev.nexeagle.com', 'https://doctordekho.nexeagle.com', '/specialties/urology/purnea-bihar,/about,/llms.txt')
) AS s (Site, Owner, Repo, DevUrl, ProdUrl, CheckPaths)
ON t.Site = s.Site
WHEN NOT MATCHED THEN
    INSERT (Site, Owner, Repo, DevUrl, ProdUrl, CheckPaths) VALUES (s.Site, s.Owner, s.Repo, s.DevUrl, s.ProdUrl, s.CheckPaths);
PRINT CONCAT('Site repos added: ', @@ROWCOUNT);
GO

IF OBJECT_ID('dbo.SiteDeploys', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.SiteDeploys (
        DeployId     UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_SiteDeploys PRIMARY KEY,
        Site         NVARCHAR(20)     NOT NULL,
        Env          NVARCHAR(10)     NOT NULL CONSTRAINT CK_SiteDeploys_Env CHECK (Env IN ('dev', 'prod')),
        Kind         NVARCHAR(20)     NOT NULL CONSTRAINT CK_SiteDeploys_Kind CHECK (Kind IN ('push', 'redeploy', 'promote', 'rollback', 'auto-rollback')),
        RunId        BIGINT           NULL,
        RunUrl       NVARCHAR(300)    NULL,
        Sha          NVARCHAR(40)     NULL,
        ImageTag     NVARCHAR(40)     NULL,
        CommitTitle  NVARCHAR(300)    NULL,
        Status       NVARCHAR(20)     NOT NULL CONSTRAINT CK_SiteDeploys_Status CHECK (Status IN ('starting', 'queued', 'running', 'waiting', 'success', 'failed', 'cancelled')),
        CheckStatus  NVARCHAR(10)     NULL CONSTRAINT CK_SiteDeploys_Check CHECK (CheckStatus IS NULL OR CheckStatus IN ('ok', 'retry', 'failed')),
        CheckNote    NVARCHAR(600)    NULL,
        CheckedAt    DATETIME2(3)     NULL,
        Note         NVARCHAR(600)    NULL,
        ByName       NVARCHAR(200)    NULL,     -- who started it from the CMS (or "GitHub" for a push)
        StartedAt    DATETIME2(3)     NOT NULL,
        FinishedAt   DATETIME2(3)     NULL,
        UpdatedAt    DATETIME2(3)     NOT NULL CONSTRAINT DF_SiteDeploys_UpdatedAt DEFAULT (SYSUTCDATETIME())
    );
    CREATE INDEX IX_SiteDeploys_Site ON dbo.SiteDeploys (Site, Env, StartedAt DESC);
    CREATE UNIQUE INDEX UX_SiteDeploys_Run ON dbo.SiteDeploys (Site, RunId) WHERE RunId IS NOT NULL;
    PRINT 'Created table: SiteDeploys';
END
GO

MERGE dbo.CmsPermissions AS target
USING (VALUES
    ('website.deploy', 'website', 'deploy', 'Deploy, promote and roll back nexeagle.com and Doctor Dekho', 153)
) AS source ([Key], PageKey, Action, DisplayName, SortOrder)
ON target.[Key] = source.[Key]
WHEN NOT MATCHED THEN
    INSERT (PermissionId, [Key], PageKey, Action, DisplayName, Category, SortOrder)
    VALUES (NEWID(), source.[Key], source.PageKey, source.Action, source.DisplayName, 'Website', source.SortOrder)
WHEN MATCHED THEN
    UPDATE SET DisplayName = source.DisplayName, Category = 'Website', SortOrder = source.SortOrder;
GO

DECLARE @Grants TABLE (RoleId UNIQUEIDENTIFIER, [Key] NVARCHAR(100));
INSERT @Grants VALUES
    ('B0000001-0000-0000-0000-000000000001', 'website.deploy'),   -- Administrator
    ('B0000001-0000-0000-0000-000000000004', 'website.deploy');   -- Manager

INSERT INTO dbo.CmsRolePermissions (RoleId, PermissionId)
SELECT DISTINCT g.RoleId, p.PermissionId
FROM @Grants g
JOIN dbo.CmsPermissions p ON p.[Key] = g.[Key]
JOIN dbo.CmsRoles r ON r.RoleId = g.RoleId
WHERE NOT EXISTS (SELECT 1 FROM dbo.CmsRolePermissions rp WHERE rp.RoleId = g.RoleId AND rp.PermissionId = p.PermissionId);
PRINT CONCAT('website.deploy granted: ', @@ROWCOUNT);
GO

PRINT '63 Site deploys: done.';
GO
