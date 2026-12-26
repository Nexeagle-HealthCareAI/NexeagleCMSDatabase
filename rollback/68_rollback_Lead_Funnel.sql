-- Rollback of 68_CMSDatabase_Lead_Funnel.sql: the old stage names come back (Live and Paying go back to Closed Won,
-- Demo done to Demo Done), and the new tables and columns are removed. Stage history and touches are lost.
USE CMSDatabase;
GO

UPDATE dbo.CmsSalesLeads SET Stage =
    CASE Stage WHEN 'Enquiry' THEN 'New' WHEN 'Talking' THEN 'Contacted' WHEN 'Demo booked' THEN 'Demo Scheduled'
               WHEN 'Demo done' THEN 'Demo Done' WHEN 'Onboarding' THEN 'Closed Won' WHEN 'Live' THEN 'Closed Won'
               WHEN 'Paying' THEN 'Closed Won' ELSE 'Closed Lost' END
WHERE Stage IN ('Enquiry', 'Talking', 'Demo booked', 'Demo done', 'Onboarding', 'Live', 'Paying', 'Lost');
GO
DELETE n FROM dbo.GoogleConversionUploads n
WHERE n.Stage IN ('Live', 'Paying')
  AND EXISTS (SELECT 1 FROM dbo.GoogleConversionUploads d WHERE d.GoogleLeadId = n.GoogleLeadId AND d.Stage = 'Onboarding');
UPDATE dbo.GoogleConversionUploads SET Stage =
    CASE Stage WHEN 'Talking' THEN 'Contacted' WHEN 'Demo booked' THEN 'Demo Scheduled' WHEN 'Demo done' THEN 'Demo Done' ELSE 'Closed Won' END
WHERE Stage IN ('Talking', 'Demo booked', 'Demo done', 'Onboarding', 'Live', 'Paying');
UPDATE dbo.GoogleAccounts SET OutcomesJson =
    REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(OutcomesJson,
        '"Talking"', '"Contacted"'), '"Demo booked"', '"Demo Scheduled"'), '"Demo done"', '"Demo Done"'),
        '"Onboarding"', '"Closed Won"'), '"Live"', '"Closed Won"'), '"Paying"', '"Closed Won"')
WHERE OutcomesJson IS NOT NULL;
GO

DECLARE @df SYSNAME;
SELECT @df = dc.name FROM sys.default_constraints dc
JOIN sys.columns c ON c.object_id = dc.parent_object_id AND c.column_id = dc.parent_column_id
WHERE dc.parent_object_id = OBJECT_ID('dbo.CmsSalesLeads') AND c.name = 'Stage';
IF @df IS NOT NULL EXEC('ALTER TABLE dbo.CmsSalesLeads DROP CONSTRAINT [' + @df + ']');
ALTER TABLE dbo.CmsSalesLeads ADD CONSTRAINT DF_CmsSalesLeads_Stage DEFAULT ('New') FOR Stage;
GO

IF OBJECT_ID('dbo.LeadTouches', 'U') IS NOT NULL DROP TABLE dbo.LeadTouches;
IF OBJECT_ID('dbo.LeadStageEvents', 'U') IS NOT NULL DROP TABLE dbo.LeadStageEvents;
GO

IF COL_LENGTH('dbo.WaMessages', 'ReferralJson') IS NOT NULL ALTER TABLE dbo.WaMessages DROP COLUMN ReferralJson;
IF OBJECT_ID('CK_WaContacts_WhoIs', 'C') IS NOT NULL ALTER TABLE dbo.WaContacts DROP CONSTRAINT CK_WaContacts_WhoIs;
IF COL_LENGTH('dbo.WaContacts', 'WhoIs') IS NOT NULL ALTER TABLE dbo.WaContacts DROP COLUMN WhoIs, WhoIsBy, WhoIsAt, WhoIsSuggested;
IF OBJECT_ID('CK_SocialContacts_WhoIs', 'C') IS NOT NULL ALTER TABLE dbo.SocialContacts DROP CONSTRAINT CK_SocialContacts_WhoIs;
IF COL_LENGTH('dbo.SocialContacts', 'WhoIs') IS NOT NULL ALTER TABLE dbo.SocialContacts DROP COLUMN WhoIs, WhoIsBy, WhoIsAt, WhoIsSuggested;
IF COL_LENGTH('dbo.CmsSalesLeads', 'RadCentreId') IS NOT NULL ALTER TABLE dbo.CmsSalesLeads DROP COLUMN RadCentreId;
IF COL_LENGTH('dbo.CmsSalesLeads', 'Kind') IS NOT NULL
    ALTER TABLE dbo.CmsSalesLeads DROP COLUMN Kind, Products, FirstTouchChannel, FirstTouchDetail, FirstTouchAt, LastTouchChannel,
        LastTouchDetail, LastTouchAt, LastContactAt, HospitalId, DoctorId, DemoAt, StageAt, NextStep, NextStepAt, GoneQuietAt;
GO
