-- Rollback of 70_CMSDatabase_Meta_Results.sql: the CMS stops sending results to Meta and forgets what it sent.
-- Events already sent stay with Meta.
USE CMSDatabase;
GO

IF OBJECT_ID('dbo.MetaConversionUploads', 'U') IS NOT NULL DROP TABLE dbo.MetaConversionUploads;
IF OBJECT_ID('dbo.MetaResultSettings', 'U') IS NOT NULL DROP TABLE dbo.MetaResultSettings;
GO
