-- =============================================================================
-- 43 · WhatsApp → Enquiries and Auto-replies
--
-- Everyone who writes to the marketing number becomes an enquiry the team can follow, and the CMS can
-- answer simple questions by itself, within rules the team sets:
--   WaContacts   + Stage (New, Talking, Converted, Closed), when it changed, and whether the chat needs
--                  a person (and why: a medical, price or complaint message, an emergency, a question no
--                  rule covers). A person replying clears it.
--   WaMessages   + IsAuto (sent by the auto-replies) and AutoCheckedAt (the auto-replies looked at this
--                  incoming message). Messages already stored are marked as looked at, so nothing old is
--                  answered.
--   WaAutoRules  one row: the on/off switch and the texts the team writes (welcome, timings, address,
--                booking, hand-over, emergency, follow-up). Only these texts are ever sent automatically,
--                and only inside WhatsApp's 24-hour window. Off by default.
--   WaAutoLog    one row for everything the auto-replies did or chose not to do, with the reason.
-- Settings use the existing whatsapp.settings permission; changing a stage uses whatsapp.reply.
-- Safe to run more than once.
-- =============================================================================

USE CMSDatabase;
GO

-- sqlcmd starts with QUOTED_IDENTIFIER OFF; filtered indexes and computed columns need it ON.
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

IF COL_LENGTH('dbo.WaContacts', 'Stage') IS NULL
BEGIN
    ALTER TABLE dbo.WaContacts ADD
        Stage             NVARCHAR(20)     NULL,       -- New / Talking / Converted / Closed; NULL: never wrote to us
        StageAt           DATETIME2(3)     NULL,
        NeedsPerson       BIT              NOT NULL CONSTRAINT DF_WaContacts_NeedsPerson DEFAULT (0),
        NeedsPersonReason NVARCHAR(200)    NULL,
        NeedsPersonUrgent BIT              NOT NULL CONSTRAINT DF_WaContacts_NeedsPersonUrgent DEFAULT (0),
        NeedsPersonAt     DATETIME2(3)     NULL,
        FollowUpSentAt    DATETIME2(3)     NULL;
    PRINT 'Added enquiry columns to WaContacts';
END
GO

IF NOT EXISTS (SELECT 1 FROM sys.check_constraints WHERE name = 'CK_WaContacts_Stage')
    ALTER TABLE dbo.WaContacts ADD CONSTRAINT CK_WaContacts_Stage CHECK (Stage IS NULL OR Stage IN ('New', 'Talking', 'Converted', 'Closed'));
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_WaContacts_Enquiries' AND object_id = OBJECT_ID('dbo.WaContacts'))
    CREATE INDEX IX_WaContacts_Enquiries ON dbo.WaContacts (NeedsPerson, Stage, LastMessageAt DESC);
GO

-- People who already wrote to the number start as enquiries in Talking (a person was already answering them).
UPDATE dbo.WaContacts SET Stage = 'Talking', StageAt = SYSUTCDATETIME()
WHERE Stage IS NULL AND LastInboundAt IS NOT NULL;
GO

IF COL_LENGTH('dbo.WaMessages', 'IsAuto') IS NULL
BEGIN
    ALTER TABLE dbo.WaMessages ADD
        IsAuto        BIT          NOT NULL CONSTRAINT DF_WaMessages_IsAuto DEFAULT (0),
        AutoCheckedAt DATETIME2(3) NULL;
    PRINT 'Added auto-reply columns to WaMessages';
END
GO

-- Nothing that arrived before this script is answered automatically.
UPDATE dbo.WaMessages SET AutoCheckedAt = CreatedAt WHERE Direction = 'In' AND AutoCheckedAt IS NULL;
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_WaMessages_AutoPending' AND object_id = OBJECT_ID('dbo.WaMessages'))
    CREATE INDEX IX_WaMessages_AutoPending ON dbo.WaMessages (Direction, AutoCheckedAt, CreatedAt);
GO

IF OBJECT_ID('dbo.WaAutoRules', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.WaAutoRules (
        RulesId            INT              NOT NULL CONSTRAINT PK_WaAutoRules PRIMARY KEY CONSTRAINT CK_WaAutoRules_One CHECK (RulesId = 1),
        IsOn               BIT              NOT NULL CONSTRAINT DF_WaAutoRules_IsOn DEFAULT (0),
        OnSince            DATETIME2(3)     NULL,
        WelcomeText        NVARCHAR(1000)   NULL,      -- first message from someone new
        HoursText          NVARCHAR(1000)   NULL,      -- timings
        AddressText        NVARCHAR(1000)   NULL,      -- address and how to reach
        BookingText        NVARCHAR(1000)   NULL,      -- how to book, with the link
        HandoverText       NVARCHAR(1000)   NULL,      -- "a person will reply": sent when a chat goes to a person
        EmergencyText      NVARCHAR(1000)   NULL,      -- sent when someone writes about an emergency
        FollowUpText       NVARCHAR(1000)   NULL,      -- one gentle follow-up when someone stops replying
        FollowUpAfterHours INT              NOT NULL CONSTRAINT DF_WaAutoRules_FollowUp DEFAULT (4),
        MaxPerDay          INT              NOT NULL CONSTRAINT DF_WaAutoRules_MaxPerDay DEFAULT (3),   -- automatic messages per person per day
        UpdatedByUserId    UNIQUEIDENTIFIER NULL CONSTRAINT FK_WaAutoRules_UpdatedBy REFERENCES dbo.CmsUsers(UserId),
        UpdatedAt          DATETIME2(3)     NOT NULL CONSTRAINT DF_WaAutoRules_UpdatedAt DEFAULT (SYSUTCDATETIME())
    );
    INSERT INTO dbo.WaAutoRules (RulesId) VALUES (1);
    PRINT 'Created table: WaAutoRules';
END
GO

IF OBJECT_ID('dbo.WaAutoLog', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.WaAutoLog (
        LogId             UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_WaAutoLog PRIMARY KEY,
        ContactId         UNIQUEIDENTIFIER NOT NULL CONSTRAINT FK_WaAutoLog_Contact REFERENCES dbo.WaContacts(ContactId) ON DELETE CASCADE,
        InboundMessageId  UNIQUEIDENTIFIER NULL,
        Intent            NVARCHAR(20)     NOT NULL,   -- what the message was about: hours, address, booking, medical, price ...
        Action            NVARCHAR(20)     NOT NULL,   -- Replied / HandedOver / FollowedUp / Skipped
        Reason            NVARCHAR(300)    NULL,
        ReplyMessageId    UNIQUEIDENTIFIER NULL,
        ReplyText         NVARCHAR(2000)   NULL,
        Kinds             NVARCHAR(100)    NULL,       -- which set texts were sent: welcome,hours,address,booking,handover,emergency,followup
        CreatedAt         DATETIME2(3)     NOT NULL
    );
    CREATE INDEX IX_WaAutoLog_Created ON dbo.WaAutoLog (CreatedAt DESC);
    CREATE INDEX IX_WaAutoLog_Contact ON dbo.WaAutoLog (ContactId, CreatedAt DESC);
    PRINT 'Created table: WaAutoLog';
END
GO
