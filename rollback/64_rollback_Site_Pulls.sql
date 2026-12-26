-- Rollback of 64_CMSDatabase_Site_Pulls.sql.
USE CMSDatabase;
GO
IF OBJECT_ID('dbo.SitePulls', 'U') IS NOT NULL DROP TABLE dbo.SitePulls;
GO
