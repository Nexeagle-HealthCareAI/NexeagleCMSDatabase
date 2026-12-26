-- =============================================================================
-- 68 · Lead funnel for hospitals and doctors (MARKETING-33, phase 1 of MARKETING-32)
--
--   CmsSalesLeads     new stages Enquiry → Talking → Demo booked → Demo done → Onboarding → Live → Paying, and Lost
--                     (old stages renamed once below); what kind of place it is and what it wants; where it first came
--                     from and what made it act last (first and last touch); the hospital or doctor it became in the
--                     product database, or the diagnostic centre on 1Rad; the demo time and the next step; when it went
--                     quiet.
--   LeadStageEvents   every stage move: from, to, when, who or which rule, and why.
--   LeadTouches       every contact with a lead across channels (messages in and out, forms, calls, drive joins), one row
--                     each, so a lead's timeline and its first and last touch can be read in one place.
--   WaContacts,       "Who is this": a patient, a hospital or doctor, or other, on each chat; only hospital or doctor
--   SocialContacts    chats become leads. WhoIsSuggested is what the CMS guessed from the first messages.
--   WaMessages        ReferralJson: the click-to-WhatsApp ad a chat came from (Meta's referral on the first message).
--   Google            the stage names in each account's results settings and in past uploads, so nothing is sent twice.
-- Safe to run more than once. Run BEFORE deploying the CMS API.
-- =============================================================================

USE CMSDatabase;
GO

SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- ── CmsSalesLeads: new columns ───────────────────────────────────────────────

IF COL_LENGTH('dbo.CmsSalesLeads', 'Kind') IS NULL
    ALTER TABLE dbo.CmsSalesLeads ADD
        Kind               NVARCHAR(20)     NULL,   -- hospital, clinic, diagnostic, doctor
        Products           NVARCHAR(100)    NULL,   -- comma separated: 1HMS, 1Rad, Doctor Dekho
        FirstTouchChannel  NVARCHAR(40)     NULL,   -- e.g. whatsapp.ad, whatsapp.drive, website.search
        FirstTouchDetail   NVARCHAR(300)    NULL,   -- campaign, ad, link code or page
        FirstTouchAt       DATETIME2(0)     NULL,
        LastTouchChannel   NVARCHAR(40)     NULL,
        LastTouchDetail    NVARCHAR(300)    NULL,
        LastTouchAt        DATETIME2(0)     NULL,
        LastContactAt      DATETIME2(0)     NULL,   -- last message or call either way (for Gone quiet)
        HospitalId         UNIQUEIDENTIFIER NULL,   -- product database Hospitals.HospitalID
        DoctorId           UNIQUEIDENTIFIER NULL,   -- product database Doctors.DoctorID
        DemoAt             DATETIME2(0)     NULL,
        StageAt            DATETIME2(0)     NULL,
        NextStep           NVARCHAR(300)    NULL,
        NextStepAt         DATETIME2(0)     NULL,
        GoneQuietAt        DATETIME2(0)     NULL;
GO
IF COL_LENGTH('dbo.CmsSalesLeads', 'RadCentreId') IS NULL
    ALTER TABLE dbo.CmsSalesLeads ADD RadCentreId UNIQUEIDENTIFIER NULL;   -- 1Rad's diagnostic centre (HospitalId in 1RadAPI)
GO

-- ── Stage history and touches ────────────────────────────────────────────────

IF OBJECT_ID('dbo.LeadStageEvents', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.LeadStageEvents (
        EventId    UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_LeadStageEvents PRIMARY KEY,
        LeadId     UNIQUEIDENTIFIER NOT NULL CONSTRAINT FK_LeadStageEvents_Lead REFERENCES dbo.CmsSalesLeads(LeadId) ON DELETE CASCADE,
        FromStage  NVARCHAR(50)     NULL,
        ToStage    NVARCHAR(50)     NOT NULL,
        At         DATETIME2(0)     NOT NULL,
        ByName     NVARCHAR(200)    NOT NULL,
        [Rule]     NVARCHAR(40)     NULL,       -- set when the CMS moved it by itself, e.g. replied, linked, first-patient, paid
        Reason     NVARCHAR(500)    NULL
    );
    CREATE INDEX IX_LeadStageEvents_Lead ON dbo.LeadStageEvents (LeadId, At);
    CREATE INDEX IX_LeadStageEvents_At ON dbo.LeadStageEvents (At) INCLUDE (ToStage);
    PRINT 'Created table: LeadStageEvents';
END
GO

IF OBJECT_ID('dbo.LeadTouches', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.LeadTouches (
        TouchId    UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_LeadTouches PRIMARY KEY,
        LeadId     UNIQUEIDENTIFIER NOT NULL CONSTRAINT FK_LeadTouches_Lead REFERENCES dbo.CmsSalesLeads(LeadId) ON DELETE CASCADE,
        Channel    NVARCHAR(40)     NOT NULL,   -- whatsapp.ad, whatsapp.broadcast, instagram.dm, facebook.form, website.ads, field.call …
        Kind       NVARCHAR(20)     NOT NULL CONSTRAINT CK_LeadTouches_Kind CHECK (Kind IN ('in', 'out', 'auto', 'form', 'call', 'visit', 'join', 'created')),
        Detail     NVARCHAR(500)    NULL,       -- a short line: the message's start, the form or campaign, the call note
        RefType    NVARCHAR(20)     NOT NULL,   -- wa, social, google, sociallead, drive, followup, lead
        RefId      UNIQUEIDENTIFIER NOT NULL,
        At         DATETIME2(0)     NOT NULL
    );
    CREATE UNIQUE INDEX UX_LeadTouches_Ref ON dbo.LeadTouches (RefType, RefId);
    CREATE INDEX IX_LeadTouches_Lead ON dbo.LeadTouches (LeadId, At);
    PRINT 'Created table: LeadTouches';
END
GO

-- ── Who is this, on chats ────────────────────────────────────────────────────

IF COL_LENGTH('dbo.WaContacts', 'WhoIs') IS NULL
    ALTER TABLE dbo.WaContacts ADD
        WhoIs          NVARCHAR(10)  NULL CONSTRAINT CK_WaContacts_WhoIs CHECK (WhoIs IS NULL OR WhoIs IN ('patient', 'hospital', 'other')),
        WhoIsBy        NVARCHAR(200) NULL,
        WhoIsAt        DATETIME2(0)  NULL,
        WhoIsSuggested NVARCHAR(10)  NULL;
GO
IF COL_LENGTH('dbo.SocialContacts', 'WhoIs') IS NULL
    ALTER TABLE dbo.SocialContacts ADD
        WhoIs          NVARCHAR(10)  NULL CONSTRAINT CK_SocialContacts_WhoIs CHECK (WhoIs IS NULL OR WhoIs IN ('patient', 'hospital', 'other')),
        WhoIsBy        NVARCHAR(200) NULL,
        WhoIsAt        DATETIME2(0)  NULL,
        WhoIsSuggested NVARCHAR(10)  NULL;
GO
IF COL_LENGTH('dbo.WaMessages', 'ReferralJson') IS NULL
    ALTER TABLE dbo.WaMessages ADD ReferralJson NVARCHAR(2000) NULL;
GO

-- Chats that already became leads, and drive joins, are hospitals or doctors.
UPDATE dbo.WaContacts SET WhoIs = 'hospital', WhoIsBy = 'CMS (already a lead)', WhoIsAt = SYSUTCDATETIME()
WHERE WhoIs IS NULL AND LeadId IS NOT NULL;
UPDATE dbo.SocialContacts SET WhoIs = 'hospital', WhoIsBy = 'CMS (already a lead)', WhoIsAt = SYSUTCDATETIME()
WHERE WhoIs IS NULL AND LeadId IS NOT NULL;
GO

-- ── Old stages renamed once ──────────────────────────────────────────────────
-- New → Enquiry, Contacted → Talking, Demo Scheduled → Demo booked, Demo Done and Negotiation → Demo done,
-- Closed Won → Onboarding (the CMS moves it on to Live or Paying when the product database shows it), Closed Lost → Lost.

IF EXISTS (SELECT 1 FROM dbo.CmsSalesLeads WHERE Stage IN ('New', 'Contacted', 'Demo Scheduled', 'Demo Done', 'Negotiation', 'Closed Won', 'Closed Lost'))
BEGIN
    INSERT INTO dbo.LeadStageEvents (EventId, LeadId, FromStage, ToStage, At, ByName, [Rule], Reason)
    SELECT NEWID(), LeadId, Stage,
           CASE Stage WHEN 'New' THEN 'Enquiry' WHEN 'Contacted' THEN 'Talking' WHEN 'Demo Scheduled' THEN 'Demo booked'
                      WHEN 'Demo Done' THEN 'Demo done' WHEN 'Negotiation' THEN 'Demo done' WHEN 'Closed Won' THEN 'Onboarding'
                      ELSE 'Lost' END,
           SYSUTCDATETIME(), 'CMS (new stages)', 'renamed', 'The lead funnel''s new stages (26 Dec 2026).'
    FROM dbo.CmsSalesLeads
    WHERE Stage IN ('New', 'Contacted', 'Demo Scheduled', 'Demo Done', 'Negotiation', 'Closed Won', 'Closed Lost');

    UPDATE dbo.CmsSalesLeads SET
        Stage = CASE Stage WHEN 'New' THEN 'Enquiry' WHEN 'Contacted' THEN 'Talking' WHEN 'Demo Scheduled' THEN 'Demo booked'
                           WHEN 'Demo Done' THEN 'Demo done' WHEN 'Negotiation' THEN 'Demo done' WHEN 'Closed Won' THEN 'Onboarding'
                           ELSE 'Lost' END,
        StageAt = COALESCE(StageAt, UpdatedAt)
    WHERE Stage IN ('New', 'Contacted', 'Demo Scheduled', 'Demo Done', 'Negotiation', 'Closed Won', 'Closed Lost');
    PRINT CONCAT('Leads moved to the new stages: ', @@ROWCOUNT);
END
GO
-- A new lead starts in Enquiry (the old default was 'New').
DECLARE @df SYSNAME, @def NVARCHAR(400);
SELECT @df = dc.name, @def = dc.definition
FROM sys.default_constraints dc
JOIN sys.columns c ON c.object_id = dc.parent_object_id AND c.column_id = dc.parent_column_id
WHERE dc.parent_object_id = OBJECT_ID('dbo.CmsSalesLeads') AND c.name = 'Stage';
IF @df IS NOT NULL AND @def NOT LIKE '%Enquiry%'
    EXEC('ALTER TABLE dbo.CmsSalesLeads DROP CONSTRAINT [' + @df + ']');
IF @df IS NULL OR @def NOT LIKE '%Enquiry%'
    ALTER TABLE dbo.CmsSalesLeads ADD CONSTRAINT DF_CmsSalesLeads_Stage DEFAULT ('Enquiry') FOR Stage;
GO

-- Google: the stages each account sends, and those already sent, by their new names.
IF EXISTS (SELECT 1 FROM dbo.GoogleConversionUploads WHERE Stage IN ('Contacted', 'Demo Scheduled', 'Demo Done', 'Negotiation', 'Closed Won'))
BEGIN
    DELETE n FROM dbo.GoogleConversionUploads n
    WHERE n.Stage = 'Negotiation'
      AND EXISTS (SELECT 1 FROM dbo.GoogleConversionUploads d WHERE d.GoogleLeadId = n.GoogleLeadId AND d.Stage = 'Demo Done');
    UPDATE dbo.GoogleConversionUploads SET Stage =
        CASE Stage WHEN 'Contacted' THEN 'Talking' WHEN 'Demo Scheduled' THEN 'Demo booked' WHEN 'Closed Won' THEN 'Onboarding' ELSE 'Demo done' END
    WHERE Stage IN ('Contacted', 'Demo Scheduled', 'Demo Done', 'Negotiation', 'Closed Won');
    PRINT CONCAT('Google uploads renamed: ', @@ROWCOUNT);
END
GO
UPDATE dbo.GoogleAccounts SET OutcomesJson =
    REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(OutcomesJson,
        '"Contacted"', '"Talking"'), '"Demo Scheduled"', '"Demo booked"'), '"Demo Done"', '"Demo done"'),
        '"Negotiation"', '"Demo done"'), '"Closed Won"', '"Onboarding"')
WHERE OutcomesJson LIKE '%"Contacted"%' OR OutcomesJson LIKE '%"Demo Scheduled"%' OR OutcomesJson LIKE '%"Demo Done"%'
   OR OutcomesJson LIKE '%"Negotiation"%' OR OutcomesJson LIKE '%"Closed Won"%';
PRINT CONCAT('Google result settings renamed: ', @@ROWCOUNT);
GO
