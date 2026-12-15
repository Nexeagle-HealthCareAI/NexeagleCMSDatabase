-- Rollback for 54_CMSDatabase_SEO_Progress.sql: removes the daily health snapshots behind Manage Website → Progress.
USE CMSDatabase;
GO

-- sqlcmd starts with QUOTED_IDENTIFIER OFF; filtered indexes and computed columns need it ON.
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

IF OBJECT_ID('dbo.SeoProgressDays', 'U') IS NOT NULL DROP TABLE dbo.SeoProgressDays;
GO
