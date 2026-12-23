-- =============================================================================
-- 57 · Site content for nexeagle.com, written in the CMS and published by a person
--      (Marketing → Manage Website → nexeagle.com → Site content)
--
--   SiteContentSections   one row per site and section: numbers (homepage figures), customers, contact (phone,
--                         WhatsApp, email, office), faqs (questions and answers) and notice (the bar at the top of
--                         every page). DraftJson is what the team is working on; PublishedJson is what the site
--                         shows. Editing needs website.edit; publishing needs website.publish. A section with no
--                         published copy keeps the text written in the site's code, so nothing changes on
--                         nexeagle.com until someone publishes.
-- No new permission. Safe to run more than once. Run BEFORE deploying the CMS API.
-- =============================================================================

USE CMSDatabase;
GO

SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

IF OBJECT_ID('dbo.SiteContentSections', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.SiteContentSections (
        Site             NVARCHAR(20)     NOT NULL,
        SectionKey       NVARCHAR(30)     NOT NULL,
        DraftJson        NVARCHAR(MAX)    NULL,
        DraftByName      NVARCHAR(150)    NULL,
        DraftAt          DATETIME2        NULL,
        PublishedJson    NVARCHAR(MAX)    NULL,
        PublishedByName  NVARCHAR(150)    NULL,
        PublishedAt      DATETIME2        NULL,
        CONSTRAINT PK_SiteContentSections PRIMARY KEY (Site, SectionKey)
    );
END
GO
