-- =============================================================================
-- 60 · The 1,000-doctor drive (Marketing → 1,000-doctor drive)
--
--   DriveSettings   one row: the WhatsApp number links open, the nexeagle.com page links go to, the target (1,000)
--                   and the day the drive starts.
--   DriveLinks      one link per platform and post: its code (LI-0111), the platform, the Content Planner piece it
--                   is for, and whether it opens a WhatsApp chat with "JOIN <code>" typed or the drive page with
--                   utm tags.
--   DriveJoins      one row per doctor who joined: through WhatsApp (a message starting with JOIN) or the website
--                   form sent with utm_campaign=1000-doctors; the code and platform it came from, the WhatsApp
--                   contact and the sales lead made for it. Demo booked and live are read from the lead's stage.
--   WaAutoRules     gains DriveText: the reply to JOIN. Nothing is sent while it is empty.
--
-- No new permission: keywords.view to read, keywords.edit to make links and change settings. Safe to run more than
-- once. Run BEFORE deploying the CMS API.
-- =============================================================================

USE CMSDatabase;
GO

SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

IF OBJECT_ID('dbo.DriveSettings', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.DriveSettings (
        SettingsId  INT              NOT NULL CONSTRAINT PK_DriveSettings PRIMARY KEY CONSTRAINT CK_DriveSettings_One CHECK (SettingsId = 1),
        WaNumber    NVARCHAR(20)     NULL,       -- digits with the country code, as wa.me takes them: 919876543210
        PageUrl     NVARCHAR(400)    NULL,       -- the drive page on nexeagle.com
        Target      INT              NOT NULL CONSTRAINT DF_DriveSettings_Target DEFAULT (1000),
        StartsOn    DATE             NULL,
        UpdatedByName NVARCHAR(200)  NULL,
        UpdatedAt   DATETIME2(3)     NOT NULL CONSTRAINT DF_DriveSettings_UpdatedAt DEFAULT (SYSUTCDATETIME())
    );
    INSERT INTO dbo.DriveSettings (SettingsId, StartsOn) VALUES (1, '2027-01-11');
    PRINT 'Created table: DriveSettings';
END
GO

IF OBJECT_ID('dbo.DriveLinks', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.DriveLinks (
        LinkId        UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_DriveLinks PRIMARY KEY,
        Code          NVARCHAR(20)     NOT NULL CONSTRAINT UQ_DriveLinks_Code UNIQUE,
        Platform      NVARCHAR(20)     NOT NULL,
        ContentId     UNIQUEIDENTIFIER NULL CONSTRAINT FK_DriveLinks_Content REFERENCES dbo.KeywordContent(ContentId) ON DELETE SET NULL,
        Label         NVARCHAR(200)    NULL,     -- "channel description", when it is not for one post
        Opens         NVARCHAR(10)     NOT NULL CONSTRAINT CK_DriveLinks_Opens CHECK (Opens IN ('whatsapp', 'page')),
        CreatedByName NVARCHAR(200)    NULL,
        CreatedAt     DATETIME2(3)     NOT NULL CONSTRAINT DF_DriveLinks_CreatedAt DEFAULT (SYSUTCDATETIME())
    );
    PRINT 'Created table: DriveLinks';
END
GO

IF OBJECT_ID('dbo.DriveJoins', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.DriveJoins (
        JoinId     UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_DriveJoins PRIMARY KEY,
        Via        NVARCHAR(10)     NOT NULL CONSTRAINT CK_DriveJoins_Via CHECK (Via IN ('whatsapp', 'form')),
        Code       NVARCHAR(20)     NULL,        -- as the doctor sent it; may name no link
        Platform   NVARCHAR(20)     NULL,        -- the link's platform, or null when the code is unknown
        ContactId  UNIQUEIDENTIFIER NULL CONSTRAINT FK_DriveJoins_Contact REFERENCES dbo.WaContacts(ContactId) ON DELETE SET NULL,
        LeadId     UNIQUEIDENTIFIER NULL,        -- CmsSalesLeads
        JoinedAt   DATETIME2(3)     NOT NULL
    );
    CREATE UNIQUE INDEX UX_DriveJoins_Contact ON dbo.DriveJoins (ContactId) WHERE ContactId IS NOT NULL;
    CREATE INDEX IX_DriveJoins_JoinedAt ON dbo.DriveJoins (JoinedAt);
    PRINT 'Created table: DriveJoins';
END
GO

IF COL_LENGTH('dbo.WaAutoRules', 'DriveText') IS NULL
    ALTER TABLE dbo.WaAutoRules ADD DriveText NVARCHAR(1000) NULL;   -- the reply to JOIN (1,000-doctor drive)
GO

PRINT '60 1,000-doctor drive: done.';
GO
