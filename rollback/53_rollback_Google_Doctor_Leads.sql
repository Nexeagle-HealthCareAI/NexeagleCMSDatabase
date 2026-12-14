-- Rollback for 53_CMSDatabase_Google_Doctor_Leads.sql: removes the call list of doctors found on Google.
USE CMSDatabase;
GO

-- sqlcmd starts with QUOTED_IDENTIFIER OFF; filtered indexes and computed columns need it ON.
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

IF OBJECT_ID('dbo.GooglePlaceLeads', 'U') IS NOT NULL DROP TABLE dbo.GooglePlaceLeads;
GO
