-- Rollback for 49_CMSDatabase_Google_Review_Link.sql
USE CMSDatabase;
GO

-- sqlcmd starts with QUOTED_IDENTIFIER OFF; filtered indexes and computed columns need it ON.
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

IF COL_LENGTH('dbo.BrandProfiles', 'ReviewUrl') IS NOT NULL
    ALTER TABLE dbo.BrandProfiles DROP COLUMN ReviewUrl;
GO
