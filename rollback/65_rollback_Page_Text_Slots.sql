-- Rollback of 65_CMSDatabase_Page_Text_Slots.sql (drops the new slots and anything written in them).
USE CMSDatabase;
GO
IF COL_LENGTH('dbo.SitePageTexts', 'SectionsJson') IS NOT NULL
    ALTER TABLE dbo.SitePageTexts DROP COLUMN SectionsJson, LinksJson, IntroHi, AboutJson, DraftSectionsJson, DraftLinksJson, DraftIntroHi, DraftAboutJson;
GO
