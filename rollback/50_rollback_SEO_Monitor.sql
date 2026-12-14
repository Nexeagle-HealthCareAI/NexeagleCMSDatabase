-- Rollback for 50_CMSDatabase_SEO_Monitor.sql. Run only after the API that uses it has been rolled back.
USE CMSDatabase;
GO
IF OBJECT_ID('dbo.SiteConditionNames', 'U') IS NOT NULL DROP TABLE dbo.SiteConditionNames;
IF OBJECT_ID('dbo.SeoAiChecks', 'U') IS NOT NULL DROP TABLE dbo.SeoAiChecks;
IF OBJECT_ID('dbo.SeoReports', 'U') IS NOT NULL DROP TABLE dbo.SeoReports;
IF OBJECT_ID('dbo.SeoVitals', 'U') IS NOT NULL DROP TABLE dbo.SeoVitals;
IF OBJECT_ID('dbo.SeoUptime', 'U') IS NOT NULL DROP TABLE dbo.SeoUptime;
IF OBJECT_ID('dbo.SeoPages', 'U') IS NOT NULL DROP TABLE dbo.SeoPages;
GO
