-- =============================================================================
-- 65 · Websites → more content live from the CMS (MARKETING-29)
--
-- SitePageTexts gains slots beyond the title, description, intro and questions, each with its draft beside it. The
-- sites show them in a fixed place on the page, so the layout stays the developer's and a page with nothing set keeps
-- its own text:
--   SectionsJson    up to 4 extra sections, [{ "heading": "...", "body": "..." }] (plain text, paragraphs by blank line)
--   LinksJson       up to 8 links to other pages of the same site, [{ "text": "...", "path": "/..." }]
--   IntroHi         a short intro in Hindi (Devanagari), shown with lang="hi"
--   AboutJson       structured-data extras: { "about": ["Kidney stones", ...], "alternateNames": ["पथरी का डॉक्टर", ...] }
-- The page with the address /llms.txt holds the team's own lines for the site's llms.txt, in its intro.
-- Nothing else changes: Apply still puts a draft live, now after the content check (NMC words, prices, partner consent).
-- Safe to run more than once. Run BEFORE deploying the CMS API.
-- =============================================================================

USE CMSDatabase;
GO

IF COL_LENGTH('dbo.SitePageTexts', 'SectionsJson') IS NULL
BEGIN
    ALTER TABLE dbo.SitePageTexts ADD
        SectionsJson       NVARCHAR(MAX) NULL,
        LinksJson          NVARCHAR(MAX) NULL,
        IntroHi            NVARCHAR(2000) NULL,
        AboutJson          NVARCHAR(2000) NULL,
        DraftSectionsJson  NVARCHAR(MAX) NULL,
        DraftLinksJson     NVARCHAR(MAX) NULL,
        DraftIntroHi       NVARCHAR(2000) NULL,
        DraftAboutJson     NVARCHAR(2000) NULL;
    PRINT 'SitePageTexts: added sections, links, Hindi intro and about, with their drafts.';
END
GO

PRINT '65 Page text slots: done.';
GO
