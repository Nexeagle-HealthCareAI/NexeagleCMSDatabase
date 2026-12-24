-- =============================================================================
-- 61 · Content Planner: publishing, results and consent (Content Playbook phases 3, 6, 7 and 8)
--
--   ContentChannels  gains SocialDraftId (a Facebook or Instagram platform sent to Social → Compose, which schedules,
--                    approves and posts it) and the post's results, typed in for platforms posted by hand: Views,
--                    Likes, Comments, Shares, Clicks, DoctorComments (comments from doctors or hospital owners),
--                    ResultsAt and ResultsBy. Facebook and Instagram results come from Social's own post stats.
--   ContentConsents  the consent register: which hospital, doctor or person agreed to be named or shown, to what
--                    (name, logo, photos, video, quote, numbers), until when, with the signed letter in Docs. The
--                    checks before approval stop a piece that names someone without consent on file.
--
-- No new permission: keywords.view to read, keywords.edit to change. Safe to run more than once. Needs script 58.
-- Run BEFORE deploying the CMS API.
-- =============================================================================

USE CMSDatabase;
GO

SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

IF COL_LENGTH('dbo.ContentChannels', 'SocialDraftId') IS NULL
    ALTER TABLE dbo.ContentChannels ADD
        SocialDraftId  UNIQUEIDENTIFIER NULL,     -- SocialDrafts; no foreign key, so a deleted draft just stops syncing
        Views          INT              NULL,
        Likes          INT              NULL,
        Comments       INT              NULL,
        Shares         INT              NULL,
        Clicks         INT              NULL,
        DoctorComments INT              NULL,
        ResultsAt      DATETIME2(3)     NULL,
        ResultsBy      NVARCHAR(200)    NULL;
GO

IF OBJECT_ID('dbo.ContentConsents', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.ContentConsents (
        ConsentId     UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_ContentConsents PRIMARY KEY,
        Name          NVARCHAR(200)    NOT NULL CONSTRAINT UQ_ContentConsents_Name UNIQUE,   -- as it would appear in a post
        OtherNames    NVARCHAR(400)    NULL,     -- other spellings or short names, comma separated
        Kind          NVARCHAR(20)     NOT NULL CONSTRAINT CK_ContentConsents_Kind CHECK (Kind IN ('hospital', 'centre', 'doctor', 'person')),
        Covers        NVARCHAR(200)    NOT NULL CONSTRAINT DF_ContentConsents_Covers DEFAULT ('name'),   -- name, logo, photos, video, quote, numbers
        Status        NVARCHAR(20)     NOT NULL CONSTRAINT CK_ContentConsents_Status CHECK (Status IN ('asked', 'agreed', 'refused', 'withdrawn')),
        Until         DATE             NULL,
        LetterDocId   UNIQUEIDENTIFIER NULL,     -- the signed letter in Docs
        Notes         NVARCHAR(1000)   NULL,
        UpdatedByName NVARCHAR(200)    NULL,
        CreatedAt     DATETIME2(3)     NOT NULL CONSTRAINT DF_ContentConsents_CreatedAt DEFAULT (SYSUTCDATETIME()),
        UpdatedAt     DATETIME2(3)     NOT NULL CONSTRAINT DF_ContentConsents_UpdatedAt DEFAULT (SYSUTCDATETIME())
    );
    PRINT 'Created table: ContentConsents';
END
GO

PRINT '61 Content Planner publishing, results and consent: done.';
GO
