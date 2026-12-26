-- =============================================================================
-- 69 · What hospitals and doctors ask (MARKETING-35, phase 3 of the lead funnel MARKETING-32)
--
--   LeadAsked   the questions and objections in leads' WhatsApp, Facebook and Instagram messages, sorted into topics
--               (price, ABDM, moving old data, training, hardware and internet, Hindi and other languages, demo time,
--               features, support, data safety, already using another system, trial, timing, Doctor Dekho listing,
--               other questions). One row per message and topic. The text has names, phone numbers, emails and links
--               taken out. Read by Marketing → Leads → Asked and by Claude's Monday report.
-- Needs script 68. Safe to run more than once. Run BEFORE deploying the CMS API.
-- =============================================================================

USE CMSDatabase;
GO

SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

IF OBJECT_ID('dbo.LeadAsked', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.LeadAsked (
        AskedId   UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_LeadAsked PRIMARY KEY,
        LeadId    UNIQUEIDENTIFIER NOT NULL CONSTRAINT FK_LeadAsked_Lead REFERENCES dbo.CmsSalesLeads(LeadId) ON DELETE CASCADE,
        Channel   NVARCHAR(40)     NOT NULL,   -- the touch's channel: whatsapp.ad, whatsapp.direct, instagram.dm …
        Topic     NVARCHAR(30)     NOT NULL,   -- price, abdm, migration, training, hardware, language, demo, features …
        Question  NVARCHAR(400)    NOT NULL,   -- the message, cleaned
        RefType   NVARCHAR(20)     NOT NULL,   -- wa or social
        RefId     UNIQUEIDENTIFIER NOT NULL,   -- the message
        At        DATETIME2        NOT NULL
    );
    CREATE UNIQUE INDEX UX_LeadAsked_Ref ON dbo.LeadAsked (RefType, RefId, Topic);
    CREATE INDEX IX_LeadAsked_At ON dbo.LeadAsked (At) INCLUDE (Topic, Channel, LeadId);
END
GO

PRINT '69: LeadAsked ready.';
GO
