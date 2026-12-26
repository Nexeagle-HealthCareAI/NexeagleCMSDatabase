-- =============================================================================
-- 70 · Results back to Meta (MARKETING-36, phase 4 of the lead funnel MARKETING-32)
--
--   MetaResultSettings      one row: whether the CMS sends lead results to Meta, for click-to-WhatsApp ad leads
--                           (WhatsApp's dataset, found from the WhatsApp Business Account) and for Facebook and
--                           Instagram lead-form leads (the CRM dataset id entered in Leads → Channels), and the last
--                           error.
--   MetaConversionUploads   one row per lead, path and stage sent (or skipped, or failed with the reason), so nothing
--                           is sent twice: Meta does not remove duplicates for these events.
-- Only hospital and doctor leads that came from a Meta ad or form are sent, and only the click id or Meta's lead id,
-- hashed phone and email, the stage and, for Paying, the deal value. Never anything about patients or health.
-- Needs script 68. Safe to run more than once. Run BEFORE deploying the CMS API.
-- =============================================================================

USE CMSDatabase;
GO

SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

IF OBJECT_ID('dbo.MetaResultSettings', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.MetaResultSettings (
        SettingsId      INT              NOT NULL CONSTRAINT PK_MetaResultSettings PRIMARY KEY,
        WhatsAppOn      BIT              NOT NULL CONSTRAINT DF_MetaResultSettings_Wa DEFAULT 0,
        FormsOn         BIT              NOT NULL CONSTRAINT DF_MetaResultSettings_Forms DEFAULT 0,
        WaDatasetId     NVARCHAR(40)     NULL,   -- from GET/POST /{waba-id}/dataset
        CrmDatasetId    NVARCHAR(40)     NULL,   -- the CRM dataset for Conversion Leads, from Events Manager
        LastSentAt      DATETIME2        NULL,
        LastError       NVARCHAR(1000)   NULL,
        LastErrorAt     DATETIME2        NULL,
        UpdatedByUserId UNIQUEIDENTIFIER NULL,
        UpdatedAt       DATETIME2        NOT NULL
    );
    INSERT INTO dbo.MetaResultSettings (SettingsId, UpdatedAt) VALUES (1, SYSUTCDATETIME());
END
GO

IF OBJECT_ID('dbo.MetaConversionUploads', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.MetaConversionUploads (
        UploadId   UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_MetaConversionUploads PRIMARY KEY,
        LeadId     UNIQUEIDENTIFIER NOT NULL CONSTRAINT FK_MetaConversionUploads_Lead REFERENCES dbo.CmsSalesLeads(LeadId) ON DELETE CASCADE,
        Path       NVARCHAR(20)     NOT NULL,   -- whatsapp or form
        Stage      NVARCHAR(30)     NOT NULL,   -- the lead stage it reports
        EventName  NVARCHAR(40)     NOT NULL,   -- what Meta was sent: LeadSubmitted, QualifiedLead, Purchase, or the stage name
        EventTime  DATETIME2        NOT NULL,   -- when the lead reached the stage
        Status     NVARCHAR(20)     NOT NULL,   -- sent, failed, skipped
        Attempts   INT              NOT NULL CONSTRAINT DF_MetaConversionUploads_Attempts DEFAULT 1,
        Error      NVARCHAR(1000)   NULL,
        TraceId    NVARCHAR(100)    NULL,       -- Meta's fbtrace_id, to look it up with Meta
        SentAt     DATETIME2        NOT NULL
    );
    CREATE UNIQUE INDEX UX_MetaConversionUploads ON dbo.MetaConversionUploads (LeadId, Path, Stage);
    CREATE INDEX IX_MetaConversionUploads_SentAt ON dbo.MetaConversionUploads (SentAt) INCLUDE (Status, Path, Stage);
END
GO

PRINT '70: MetaResultSettings and MetaConversionUploads ready (sending is off until it is turned on in Leads → Channels).';
GO
