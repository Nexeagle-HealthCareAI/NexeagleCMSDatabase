-- =============================================================================
-- 50 · Marketing → Manage Website: SEO monitor for Doctor Dekho and nexeagle.com
--
--   SeoPages           each sitemap page as the CMS last read it: answer code, speed, title, canonical, noindex,
--                      structured data found and what is wrong with it, words, the site's own pages it links to,
--                      and a fingerprint of its text (to find near-copies). Read daily, oldest first.
--   SeoUptime          a check of each site's home page every 10 minutes (kept 30 days).
--   SeoVitals          Core Web Vitals from Google PageSpeed Insights (real-user data where Google has it) for the
--                      busiest pages, on phones, refreshed weekly.
--   SeoReports         the weekly report per site (plain text for the team, and the figures behind it).
--   SeoAiChecks        what an AI assistant answered to a question people ask (did it mention or cite the site),
--                      recorded by a person or by Claude through the connector. Never filled in by guesswork.
--   SiteConditionNames Hindi and Hinglish names for Doctor Dekho condition pages, added in the CMS; a condition
--                      gets Hindi pages once it has a Hindi name.
-- Rank tracking needs no table: it reads the Search Console figures Keywords already keeps (KeywordObservations).
-- Uses the Manage Website permissions (website.view to see, website.edit to change). Safe to run more than once.
-- Run BEFORE deploying the CMS API.
-- =============================================================================

USE CMSDatabase;
GO

-- sqlcmd starts with QUOTED_IDENTIFIER OFF; filtered indexes and computed columns need it ON.
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

IF OBJECT_ID('dbo.SeoPages', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.SeoPages (
        Site           NVARCHAR(20)   NOT NULL,
        Path           NVARCHAR(400)  NOT NULL,
        Status         INT            NOT NULL CONSTRAINT DF_SeoPages_Status DEFAULT (0),
        Ms             INT            NOT NULL CONSTRAINT DF_SeoPages_Ms DEFAULT (0),
        Title          NVARCHAR(300)  NULL,
        Canonical      NVARCHAR(500)  NULL,
        NoIndex        BIT            NOT NULL CONSTRAINT DF_SeoPages_NoIndex DEFAULT (0),
        SchemaTypes    NVARCHAR(300)  NULL,
        SchemaProblems NVARCHAR(1000) NULL,          -- one per line
        Words          INT            NOT NULL CONSTRAINT DF_SeoPages_Words DEFAULT (0),
        LinksOut       NVARCHAR(MAX)  NULL,          -- the site's own page paths it links to, one per line
        TextPrint      NVARCHAR(16)   NULL,          -- 64-bit fingerprint of the visible text, hex
        InSitemap      BIT            NOT NULL CONSTRAINT DF_SeoPages_InSitemap DEFAULT (1),
        Error          NVARCHAR(300)  NULL,
        CheckedAt      DATETIME2(0)   NOT NULL,
        CONSTRAINT PK_SeoPages PRIMARY KEY (Site, Path)
    );
    CREATE INDEX IX_SeoPages_Checked ON dbo.SeoPages (Site, CheckedAt);
END
GO

IF OBJECT_ID('dbo.SeoUptime', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.SeoUptime (
        UptimeId  BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT PK_SeoUptime PRIMARY KEY,
        Site      NVARCHAR(20)  NOT NULL,
        At        DATETIME2(0)  NOT NULL,
        Status    INT           NOT NULL,
        Ms        INT           NOT NULL,
        Ok        BIT           NOT NULL,
        Error     NVARCHAR(300) NULL
    );
    CREATE INDEX IX_SeoUptime_Site_At ON dbo.SeoUptime (Site, At);
END
GO

IF OBJECT_ID('dbo.SeoVitals', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.SeoVitals (
        Site       NVARCHAR(20)  NOT NULL,
        Path       NVARCHAR(400) NOT NULL,
        LcpMs      INT           NULL,
        InpMs      INT           NULL,
        Cls        DECIMAL(6,3)  NULL,
        Category   NVARCHAR(20)  NULL,       -- FAST / AVERAGE / SLOW (Google's own overall verdict), or null
        Source     NVARCHAR(10)  NULL,       -- page / origin (real users) or lab (test only)
        Score      INT           NULL,       -- Lighthouse performance score 0-100
        Error      NVARCHAR(300) NULL,
        CheckedAt  DATETIME2(0)  NOT NULL,
        CONSTRAINT PK_SeoVitals PRIMARY KEY (Site, Path)
    );
END
GO

IF OBJECT_ID('dbo.SeoReports', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.SeoReports (
        ReportId   UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_SeoReports PRIMARY KEY,
        Site       NVARCHAR(20)     NOT NULL,
        WeekEnd    DATE             NOT NULL,   -- the last day of Search Console data the report covers
        Text       NVARCHAR(MAX)    NOT NULL,
        DataJson   NVARCHAR(MAX)    NULL,
        CreatedAt  DATETIME2(0)     NOT NULL
    );
    CREATE UNIQUE INDEX UX_SeoReports_Site_Week ON dbo.SeoReports (Site, WeekEnd);
END
GO

IF OBJECT_ID('dbo.SeoAiChecks', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.SeoAiChecks (
        CheckId     UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_SeoAiChecks PRIMARY KEY,
        Site        NVARCHAR(20)     NOT NULL,
        Question    NVARCHAR(300)    NOT NULL,
        Engine      NVARCHAR(30)     NOT NULL,   -- chatgpt / gemini / perplexity / copilot / google-ai / claude / other
        Mentioned   BIT              NOT NULL,
        Cited       BIT              NOT NULL,
        CitedUrl    NVARCHAR(500)    NULL,
        Others      NVARCHAR(500)    NULL,        -- other sites the answer named or cited
        Note        NVARCHAR(1000)   NULL,
        CheckedBy   NVARCHAR(200)    NOT NULL,
        ViaClaude   BIT              NOT NULL CONSTRAINT DF_SeoAiChecks_ViaClaude DEFAULT (0),
        CheckedAt   DATETIME2(0)     NOT NULL
    );
    CREATE INDEX IX_SeoAiChecks_Site_At ON dbo.SeoAiChecks (Site, CheckedAt);
END
GO

IF OBJECT_ID('dbo.SiteConditionNames', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.SiteConditionNames (
        Site        NVARCHAR(20)  NOT NULL,
        Slug        NVARCHAR(120) NOT NULL,      -- the condition's address part, e.g. kidney-stones
        Hindi       NVARCHAR(120) NULL,
        Hinglish    NVARCHAR(300) NULL,          -- how people type it in Roman script, comma separated
        UpdatedBy   NVARCHAR(200) NULL,
        UpdatedAt   DATETIME2(0)  NOT NULL,
        CONSTRAINT PK_SiteConditionNames PRIMARY KEY (Site, Slug)
    );
END
GO

PRINT '50_CMSDatabase_SEO_Monitor: ready';
GO
