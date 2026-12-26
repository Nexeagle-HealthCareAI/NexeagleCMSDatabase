-- =============================================================================
-- 64 · Websites → Changes (MARKETING-28): pull requests on nexeagle.com and Doctor Dekho, from the CMS
--
--   SitePulls  every pull request the CMS opened, merged or closed on the two website repos: who asked for it (a person,
--              or a person through Claude), the branch and files, the CMS's own content check, and how it ended.
--              Open pull requests themselves are read live from GitHub; this table is the CMS's record of its part.
--
-- Pull requests always go into dev (Dev site). Prod only ever gets code through Promote (script 63), after Dev runs it
-- and passes the CMS's check. Opening, merging and closing need website.deploy. The NexEagle CMS GitHub App needs the
-- extra permission "Pull requests: Read and write".
-- Safe to run more than once. Run BEFORE deploying the CMS API.
-- =============================================================================

USE CMSDatabase;
GO

SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

IF OBJECT_ID('dbo.SitePulls', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.SitePulls (
        PullId      UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_SitePulls PRIMARY KEY,
        Site        NVARCHAR(20)     NOT NULL,
        Number      INT              NOT NULL,
        Branch      NVARCHAR(120)    NOT NULL,
        BaseBranch  NVARCHAR(100)    NOT NULL,
        Title       NVARCHAR(300)    NOT NULL,
        Files       NVARCHAR(MAX)    NULL,      -- changed paths, one per line
        HeadSha     NVARCHAR(40)     NULL,
        HtmlUrl     NVARCHAR(300)    NULL,
        State       NVARCHAR(10)     NOT NULL CONSTRAINT CK_SitePulls_State CHECK (State IN ('open', 'merged', 'closed')),
        OpenedBy    NVARCHAR(200)    NULL,      -- "Name" or "Name (via Claude)"; NULL when opened outside the CMS
        GuardNote   NVARCHAR(1000)   NULL,      -- what the content check asked the reader to look at
        MergedBy    NVARCHAR(200)    NULL,
        MergeSha    NVARCHAR(40)     NULL,
        ClosedBy    NVARCHAR(200)    NULL,
        CreatedAt   DATETIME2(3)     NOT NULL,
        FinishedAt  DATETIME2(3)     NULL,
        UpdatedAt   DATETIME2(3)     NOT NULL CONSTRAINT DF_SitePulls_UpdatedAt DEFAULT (SYSUTCDATETIME())
    );
    CREATE UNIQUE INDEX UX_SitePulls_Number ON dbo.SitePulls (Site, Number);
    CREATE INDEX IX_SitePulls_Created ON dbo.SitePulls (Site, CreatedAt DESC);
    PRINT 'Created table: SitePulls';
END
GO

PRINT '64 Site pull requests: done.';
GO
