-- =============================================================================
-- 51 · SEO monitor: telling Bing (IndexNow) when a page is new or has changed
--
--   SeoSites           one row per site: its IndexNow key (made by the CMS on first use; the site serves it at
--                      /indexnow-key.txt, read from the CMS), and the last send: when, how many addresses, Bing's
--                      answer and any error.
--   SeoPages.SentPrint / SentAt   what the page looked like when it was last sent, so only new or changed pages go.
-- IndexNow is read by Bing (and so Copilot and ChatGPT's web search), Yandex, Seznam and Naver; Google does not use it.
-- Safe to run more than once. Run BEFORE deploying the CMS API.
-- =============================================================================

USE CMSDatabase;
GO

-- sqlcmd starts with QUOTED_IDENTIFIER OFF; filtered indexes and computed columns need it ON.
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

IF OBJECT_ID('dbo.SeoSites', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.SeoSites (
        Site               NVARCHAR(20)  NOT NULL CONSTRAINT PK_SeoSites PRIMARY KEY,
        IndexNowKey        NVARCHAR(64)  NOT NULL,
        IndexNowSentAt     DATETIME2(0)  NULL,
        IndexNowLastStatus INT           NULL,
        IndexNowLastCount  INT           NULL,
        IndexNowError      NVARCHAR(300) NULL,
        IndexNowTotal      INT           NOT NULL CONSTRAINT DF_SeoSites_IndexNowTotal DEFAULT (0)
    );
END
GO

IF COL_LENGTH('dbo.SeoPages', 'SentPrint') IS NULL
    ALTER TABLE dbo.SeoPages ADD SentPrint NVARCHAR(40) NULL, SentAt DATETIME2(0) NULL;
GO

PRINT '51_CMSDatabase_IndexNow: ready';
GO
