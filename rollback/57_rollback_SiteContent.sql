-- Rollback for 57_CMSDatabase_SiteContent.sql. nexeagle.com goes back to the text written in its code.
USE CMSDatabase;
GO
IF OBJECT_ID('dbo.SiteContentSections', 'U') IS NOT NULL DROP TABLE dbo.SiteContentSections;
GO
