-- Rollback of 69_CMSDatabase_Lead_Asked.sql: the sorted questions are removed (the messages themselves stay).
USE CMSDatabase;
GO

IF OBJECT_ID('dbo.LeadAsked', 'U') IS NOT NULL DROP TABLE dbo.LeadAsked;
GO
