-- Rollback for 56_CMSDatabase_Careers.sql: removes jobs, applications, the team's notes and the careers permission.
-- Résumés and letters stay in the CMS file store under careers/; remove that folder there if you need them gone too.
USE CMSDatabase;
GO

SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

IF OBJECT_ID('dbo.CareerApplicationNotes', 'U') IS NOT NULL DROP TABLE dbo.CareerApplicationNotes;
GO
IF OBJECT_ID('dbo.CareerApplications', 'U') IS NOT NULL DROP TABLE dbo.CareerApplications;
GO
IF OBJECT_ID('dbo.CareerJobs', 'U') IS NOT NULL DROP TABLE dbo.CareerJobs;
GO
DELETE rp FROM dbo.CmsRolePermissions rp JOIN dbo.CmsPermissions p ON p.PermissionId = rp.PermissionId WHERE p.[Key] = 'careers.applications';
DELETE FROM dbo.CmsPermissions WHERE [Key] = 'careers.applications';
GO
