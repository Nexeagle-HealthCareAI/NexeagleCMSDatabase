-- =============================================================================
-- 54 · SEO progress: a daily snapshot of site health, for Manage Website → Progress
--
--   SeoProgressDays  one row per site and day (India time): pages in Google's index and not, index problems,
--                    site problems found by the nightly read (page errors, broken links, structured data, pages
--                    nothing links to, near-copies...), pages read and in the sitemap, and uptime over the last
--                    7 days. Search figures need no table: they come week by week from KeywordObservations.
-- Written each night by the SEO worker after it reads the pages, and when Progress is opened and today has no row.
-- Safe to run more than once. Run BEFORE deploying the CMS API.
-- =============================================================================

USE CMSDatabase;
GO

-- sqlcmd starts with QUOTED_IDENTIFIER OFF; filtered indexes and computed columns need it ON.
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

IF OBJECT_ID('dbo.SeoProgressDays', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.SeoProgressDays (
        Site            NVARCHAR(40)   NOT NULL,
        Day             DATE           NOT NULL,
        PagesInGoogle   INT            NULL,   -- null when Search Console is not connected for the site
        NotInGoogle     INT            NULL,
        IndexProblems   INT            NULL,
        HealthProblems  INT            NOT NULL CONSTRAINT DF_SeoProgressDays_Health DEFAULT (0),
        PagesRead       INT            NOT NULL CONSTRAINT DF_SeoProgressDays_Read DEFAULT (0),
        PagesInSitemap  INT            NOT NULL CONSTRAINT DF_SeoProgressDays_Sitemap DEFAULT (0),
        UpPercent       DECIMAL(5,2)   NULL,
        SavedAt         DATETIME2(0)   NOT NULL,
        CONSTRAINT PK_SeoProgressDays PRIMARY KEY (Site, Day)
    );
END
GO

PRINT '54_CMSDatabase_SEO_Progress: ready';
GO
