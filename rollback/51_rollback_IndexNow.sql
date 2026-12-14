-- Rollback for 51_CMSDatabase_IndexNow.sql. Run only after the API that uses it has been rolled back.
USE CMSDatabase;
GO

-- sqlcmd starts with QUOTED_IDENTIFIER OFF; filtered indexes and computed columns need it ON.
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO
IF COL_LENGTH('dbo.SeoPages', 'SentPrint') IS NOT NULL ALTER TABLE dbo.SeoPages DROP COLUMN SentPrint, SentAt;
IF OBJECT_ID('dbo.SeoSites', 'U') IS NOT NULL DROP TABLE dbo.SeoSites;
GO
