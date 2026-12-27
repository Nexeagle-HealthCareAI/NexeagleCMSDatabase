-- Rollback of 72_CMSDatabase_Doctor_Records_Quality.sql: the areas, the call log and the pair decisions are removed.
-- Doctor records themselves are not touched.
USE CMSDatabase;
GO

IF OBJECT_ID('dbo.DoctorRecordPairs', 'U') IS NOT NULL DROP TABLE dbo.DoctorRecordPairs;
IF OBJECT_ID('dbo.DoctorRecordCalls', 'U') IS NOT NULL DROP TABLE dbo.DoctorRecordCalls;
IF OBJECT_ID('dbo.DoctorRecordAreas', 'U') IS NOT NULL DROP TABLE dbo.DoctorRecordAreas;
GO
