-- =============================================================================
-- 66 · Websites → daily improvement loop (MARKETING-30): the change log
--
--   SiteChanges  every change that went live on nexeagle.com or Doctor Dekho from the CMS: page text put live (with the
--                page's text before and after), a pull request merged into dev, and undos. Who and why, whether it was
--                automatic (Claude), when IndexNow was told, and about two weeks later the page's Search Console figures
--                for the week before and the week after, with a plain verdict (better, worse, about the same, too
--                little data). Automatic changes are limited to 10 per site per day (India time).
-- Safe to run more than once. Run BEFORE deploying the CMS API.
-- =============================================================================

USE CMSDatabase;
GO

SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

IF OBJECT_ID('dbo.SiteChanges', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.SiteChanges (
        ChangeId           UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_SiteChanges PRIMARY KEY,
        Site               NVARCHAR(20)     NOT NULL,
        Kind               NVARCHAR(20)     NOT NULL CONSTRAINT CK_SiteChanges_Kind CHECK (Kind IN ('page-text', 'pull-request', 'undo')),
        Path               NVARCHAR(400)    NULL,
        Title              NVARCHAR(300)    NOT NULL,     -- what changed, in words
        Why                NVARCHAR(1000)   NULL,         -- the draft's note: the searches it answers, what the figures showed
        ByName             NVARCHAR(200)    NOT NULL,
        Automatic          BIT              NOT NULL CONSTRAINT DF_SiteChanges_Automatic DEFAULT (0),
        BeforeJson         NVARCHAR(MAX)    NULL,         -- the page's text before (page text), for Undo
        AfterJson          NVARCHAR(MAX)    NULL,
        PullNumber         INT              NULL,
        UndoOf             UNIQUEIDENTIFIER NULL,         -- for an undo: the change it reversed
        UndoneAt           DATETIME2(3)     NULL,
        UndoneBy           NVARCHAR(200)    NULL,
        IndexNowAt         DATETIME2(3)     NULL,
        IndexNowNote       NVARCHAR(300)    NULL,
        BeforeImpressions  INT              NULL,
        BeforeClicks       INT              NULL,
        BeforePosition     DECIMAL(6,1)     NULL,
        AfterImpressions   INT              NULL,
        AfterClicks        INT              NULL,
        AfterPosition      DECIMAL(6,1)     NULL,
        Verdict            NVARCHAR(20)     NULL CONSTRAINT CK_SiteChanges_Verdict CHECK (Verdict IS NULL OR Verdict IN ('better', 'worse', 'same', 'too-little')),
        MeasuredAt         DATETIME2(3)     NULL,
        CreatedAt          DATETIME2(3)     NOT NULL
    );
    CREATE INDEX IX_SiteChanges_Site ON dbo.SiteChanges (Site, CreatedAt DESC);
    CREATE INDEX IX_SiteChanges_Path ON dbo.SiteChanges (Site, Path, CreatedAt DESC);
    PRINT 'Created table: SiteChanges';
END
GO

PRINT '66 Site changes: done.';
GO
