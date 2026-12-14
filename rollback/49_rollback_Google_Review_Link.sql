-- Rollback for 49_CMSDatabase_Google_Review_Link.sql
USE CMSDatabase;
GO

IF COL_LENGTH('dbo.BrandProfiles', 'ReviewUrl') IS NOT NULL
    ALTER TABLE dbo.BrandProfiles DROP COLUMN ReviewUrl;
GO
