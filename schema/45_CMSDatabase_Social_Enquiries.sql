-- =============================================================================
-- 45 · Facebook & Instagram → Enquiries and auto-replies
--
-- The same way as WhatsApp (script 43):
--   SocialContacts  + Stage (New, Talking, Converted, Closed) and "needs a person" (reason, urgent)
--   SocialMessages  + IsAuto, AutoCheckedAt (messages already stored are marked as looked at)
--   SocialComments  + AutoCheckedAt and "needs a person" (comments already stored are marked as looked at)
--   WaAutoRules     + SocialIsOn (auto-replies to Messenger and Instagram messages) and CommentRepliesOn (one
--                   private message to a comment that asks for timings, the address or how to book). Both off by
--                   default. The texts are the ones the team writes in WhatsApp → Auto-replies.
--   SocialAutoLog   everything the auto-replies did or chose not to do, with the reason.
-- Nothing is ever posted publicly by the CMS on its own. Permissions: social.reply for stages and set answers,
-- whatsapp.settings or social.connect for the switches.
-- Safe to run more than once.
-- =============================================================================

USE CMSDatabase;
GO

-- sqlcmd starts with QUOTED_IDENTIFIER OFF; filtered indexes and computed columns need it ON.
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

IF COL_LENGTH('dbo.SocialContacts', 'Stage') IS NULL
BEGIN
    ALTER TABLE dbo.SocialContacts ADD
        Stage             NVARCHAR(20)  NULL,
        StageAt           DATETIME2(3)  NULL,
        NeedsPerson       BIT           NOT NULL CONSTRAINT DF_SocialContacts_NeedsPerson DEFAULT (0),
        NeedsPersonReason NVARCHAR(200) NULL,
        NeedsPersonUrgent BIT           NOT NULL CONSTRAINT DF_SocialContacts_NeedsPersonUrgent DEFAULT (0),
        NeedsPersonAt     DATETIME2(3)  NULL,
        FollowUpSentAt    DATETIME2(3)  NULL;
    PRINT 'Added enquiry columns to SocialContacts';
END
GO

IF NOT EXISTS (SELECT 1 FROM sys.check_constraints WHERE name = 'CK_SocialContacts_Stage')
    ALTER TABLE dbo.SocialContacts ADD CONSTRAINT CK_SocialContacts_Stage CHECK (Stage IS NULL OR Stage IN ('New', 'Talking', 'Converted', 'Closed'));
GO

UPDATE dbo.SocialContacts SET Stage = 'Talking', StageAt = SYSUTCDATETIME() WHERE Stage IS NULL AND LastInboundAt IS NOT NULL;
GO

IF COL_LENGTH('dbo.SocialMessages', 'IsAuto') IS NULL
BEGIN
    ALTER TABLE dbo.SocialMessages ADD
        IsAuto        BIT          NOT NULL CONSTRAINT DF_SocialMessages_IsAuto DEFAULT (0),
        AutoCheckedAt DATETIME2(3) NULL;
    PRINT 'Added auto-reply columns to SocialMessages';
END
GO

UPDATE dbo.SocialMessages SET AutoCheckedAt = CreatedAt WHERE Direction = 'In' AND AutoCheckedAt IS NULL;
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_SocialMessages_AutoPending' AND object_id = OBJECT_ID('dbo.SocialMessages'))
    CREATE INDEX IX_SocialMessages_AutoPending ON dbo.SocialMessages (Direction, AutoCheckedAt, CreatedAt);
GO

IF COL_LENGTH('dbo.SocialComments', 'AutoCheckedAt') IS NULL
BEGIN
    ALTER TABLE dbo.SocialComments ADD
        AutoCheckedAt     DATETIME2(3)  NULL,
        NeedsPerson       BIT           NOT NULL CONSTRAINT DF_SocialComments_NeedsPerson DEFAULT (0),
        NeedsPersonReason NVARCHAR(200) NULL,
        NeedsPersonUrgent BIT           NOT NULL CONSTRAINT DF_SocialComments_NeedsPersonUrgent DEFAULT (0);
    PRINT 'Added auto-reply columns to SocialComments';
END
GO

UPDATE dbo.SocialComments SET AutoCheckedAt = CreatedAt WHERE AutoCheckedAt IS NULL;
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_SocialComments_AutoPending' AND object_id = OBJECT_ID('dbo.SocialComments'))
    CREATE INDEX IX_SocialComments_AutoPending ON dbo.SocialComments (AutoCheckedAt, CreatedAt);
GO

IF COL_LENGTH('dbo.WaAutoRules', 'SocialIsOn') IS NULL
BEGIN
    ALTER TABLE dbo.WaAutoRules ADD
        SocialIsOn       BIT          NOT NULL CONSTRAINT DF_WaAutoRules_SocialIsOn DEFAULT (0),
        SocialOnSince    DATETIME2(3) NULL,
        CommentRepliesOn BIT          NOT NULL CONSTRAINT DF_WaAutoRules_CommentRepliesOn DEFAULT (0);
    PRINT 'Added Facebook & Instagram switches to WaAutoRules';
END
GO

IF OBJECT_ID('dbo.SocialAutoLog', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.SocialAutoLog (
        LogId         UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_SocialAutoLog PRIMARY KEY,
        AccountId     UNIQUEIDENTIFIER NOT NULL,
        Channel       NVARCHAR(20)     NOT NULL,   -- messenger / instagram (messages) or facebook / instagram (comments)
        ContactId     UNIQUEIDENTIFIER NULL,
        CommentId     UNIQUEIDENTIFIER NULL,
        Who           NVARCHAR(200)    NULL,
        Intent        NVARCHAR(40)     NOT NULL,
        Action        NVARCHAR(20)     NOT NULL,   -- Replied / HandedOver / FollowedUp / Skipped
        Reason        NVARCHAR(300)    NULL,
        ReplyText     NVARCHAR(2000)   NULL,
        Kinds         NVARCHAR(100)    NULL,
        CreatedAt     DATETIME2(3)     NOT NULL
    );
    CREATE INDEX IX_SocialAutoLog_Created ON dbo.SocialAutoLog (CreatedAt DESC);
    CREATE INDEX IX_SocialAutoLog_Contact ON dbo.SocialAutoLog (ContactId, CreatedAt DESC);
    PRINT 'Created table: SocialAutoLog';
END
GO
