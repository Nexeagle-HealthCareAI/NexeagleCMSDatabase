-- =============================================================================
-- 62 · Video engine (Content Playbook phase 5, MARKETING-21)
--
--   Videos          one recording: uploaded in parts to object storage, its sound written out with word timings,
--                   Claude's cut plan (kept parts, captions, opening title, name strip, closing card, shapes), every
--                   rendered version (9:16, 16:9, 1:1), what the team asked to change, the texts for each platform,
--                   and which version a person approved. It can belong to a Content Planner piece, so Send to Compose
--                   puts the approved video on the Facebook or Instagram post.
--   VideoAssets     the logo put on the corner of each brand's videos, and music tracks to go underneath.
--   VideoWorkerBeat one row the render container updates every minute, so the CMS can say when it is not running.
--
-- The files live in the same object storage as Docs: the recording's parts under videos/source/, logos and music under
-- videos/assets/, finished versions under social/media/videos/ (where Compose reads them).
-- No new permission: keywords.view to see, keywords.edit to upload and edit, brand.approve to approve a version.
-- Safe to run more than once. Run BEFORE deploying the CMS API and the video worker.
-- =============================================================================

USE CMSDatabase;
GO

SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

IF OBJECT_ID('dbo.Videos', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.Videos (
        VideoId          UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_Videos PRIMARY KEY,
        Title            NVARCHAR(200)    NOT NULL,
        Brand            NVARCHAR(20)     NOT NULL CONSTRAINT CK_Videos_Brand CHECK (Brand IN ('nexeagle', 'doctordekho')),
        ContentId        UNIQUEIDENTIFIER NULL,     -- the Content Planner piece (KeywordContent); no foreign key
        Lang             NVARCHAR(10)     NOT NULL CONSTRAINT DF_Videos_Lang DEFAULT ('hi'),        -- hi, hinglish, en
        People           NVARCHAR(400)    NULL,     -- who is on camera or named, for the consent check
        Status           NVARCHAR(20)     NOT NULL CONSTRAINT CK_Videos_Status CHECK (Status IN
                             ('uploading', 'uploaded', 'transcribing', 'ready', 'rendering', 'review', 'approved', 'failed')),
        SourceName       NVARCHAR(200)    NOT NULL CONSTRAINT DF_Videos_SourceName DEFAULT (''),
        SourceBytes      BIGINT           NOT NULL CONSTRAINT DF_Videos_SourceBytes DEFAULT (0),
        PartsIn          INT              NOT NULL CONSTRAINT DF_Videos_PartsIn DEFAULT (0),
        Seconds          FLOAT            NOT NULL CONSTRAINT DF_Videos_Seconds DEFAULT (0),
        Width            INT              NOT NULL CONSTRAINT DF_Videos_Width DEFAULT (0),
        Height           INT              NOT NULL CONSTRAINT DF_Videos_Height DEFAULT (0),
        TranscriptJson   NVARCHAR(MAX)    NULL,     -- Whisper's answer: segments and words with start and end seconds
        PlanJson         NVARCHAR(MAX)    NULL,     -- the cut plan
        PlanVersion      INT              NOT NULL CONSTRAINT DF_Videos_PlanVersion DEFAULT (0),
        VersionsJson     NVARCHAR(MAX)    NULL,     -- rendered versions: number, shape, file key, poster key, seconds, size
        FeedbackJson     NVARCHAR(MAX)    NULL,     -- changes asked for: who, when, text, done
        TextsJson        NVARCHAR(MAX)    NULL,     -- YouTube title and description, caption, tags
        ApprovedVersion  INT              NULL,
        ApprovedByName   NVARCHAR(200)    NULL,
        ApprovedAt       DATETIME2(3)     NULL,
        Error            NVARCHAR(600)    NULL,
        WorkStartedAt    DATETIME2(3)     NULL,     -- when the worker took it, so a crash part-way is picked up again
        Attempts         INT              NOT NULL CONSTRAINT DF_Videos_Attempts DEFAULT (0),
        CreatedByUserId  UNIQUEIDENTIFIER NULL,
        CreatedByName    NVARCHAR(200)    NULL,
        CreatedAt        DATETIME2(3)     NOT NULL CONSTRAINT DF_Videos_CreatedAt DEFAULT (SYSUTCDATETIME()),
        UpdatedAt        DATETIME2(3)     NOT NULL CONSTRAINT DF_Videos_UpdatedAt DEFAULT (SYSUTCDATETIME())
    );
    CREATE INDEX IX_Videos_Status ON dbo.Videos (Status, UpdatedAt);
    CREATE INDEX IX_Videos_ContentId ON dbo.Videos (ContentId) WHERE ContentId IS NOT NULL;
    PRINT 'Created table: Videos';
END
GO

IF OBJECT_ID('dbo.VideoAssets', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.VideoAssets (
        AssetId    UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_VideoAssets PRIMARY KEY,
        Kind       NVARCHAR(10)     NOT NULL CONSTRAINT CK_VideoAssets_Kind CHECK (Kind IN ('logo', 'music')),
        Brand      NVARCHAR(20)     NULL,          -- the brand a logo is for; music is for both
        Name       NVARCHAR(200)    NOT NULL,
        FileKey    NVARCHAR(400)    NOT NULL,
        Bytes      BIGINT           NOT NULL CONSTRAINT DF_VideoAssets_Bytes DEFAULT (0),
        CreatedByName NVARCHAR(200) NULL,
        CreatedAt  DATETIME2(3)     NOT NULL CONSTRAINT DF_VideoAssets_CreatedAt DEFAULT (SYSUTCDATETIME())
    );
    PRINT 'Created table: VideoAssets';
END
GO

IF OBJECT_ID('dbo.VideoWorkerBeat', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.VideoWorkerBeat (
        BeatId     INT              NOT NULL CONSTRAINT PK_VideoWorkerBeat PRIMARY KEY,   -- always 1
        SeenAt     DATETIME2(3)     NOT NULL,
        Info       NVARCHAR(400)    NULL,     -- ffmpeg version, speech to text on or off, the job it is on
        CONSTRAINT CK_VideoWorkerBeat_One CHECK (BeatId = 1)
    );
    PRINT 'Created table: VideoWorkerBeat';
END
GO

PRINT '62 Video engine: done.';
GO
