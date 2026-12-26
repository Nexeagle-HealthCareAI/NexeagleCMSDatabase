-- Rollback of 66_CMSDatabase_Site_Changes.sql.
USE CMSDatabase;
GO
IF OBJECT_ID('dbo.SiteChanges', 'U') IS NOT NULL DROP TABLE dbo.SiteChanges;
GO
