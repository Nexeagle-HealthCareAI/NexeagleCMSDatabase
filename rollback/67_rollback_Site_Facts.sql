-- Rollback of 67_CMSDatabase_Site_Facts.sql.
USE CMSDatabase;
GO
IF OBJECT_ID('dbo.SiteFactSources', 'U') IS NOT NULL DROP TABLE dbo.SiteFactSources;
GO
IF OBJECT_ID('dbo.SiteFacts', 'U') IS NOT NULL DROP TABLE dbo.SiteFacts;
GO
