-- =============================================================================
-- 58 · Content Planner (Marketing → Content): the Content Playbook's pieces by week, platform and pillar
--
--   KeywordContent    gains Pillar, SeriesId, Voice, WeekStart, MainText and RecordingNote. A piece is a content-plan
--                     record, so Keywords → Content plan shows the same pieces.
--   ContentChannels   one row per piece and platform: India time stored as UTC, direct or by hand, its status, and
--                     once posted the post's link.
--   ContentSlots      the playbook's weekly rhythm (Mon 10:30 LinkedIn story post…): a day with no piece on that
--                     platform shows the empty slot.
--   ContentSeries     A day with Vita, Your specialty simplified, The 1,000 counter, Live in your city, Ask Tasquil.
--   ContentWeeks      each week's theme and recording session, keyed by its Monday.
--
-- No new permission: keywords.view to read, keywords.edit to change. Safe to run more than once.
-- Run BEFORE deploying the CMS API.
-- =============================================================================

USE CMSDatabase;
GO

SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- ── Series (before the column that points to it) ─────────────────────────────

IF OBJECT_ID('dbo.ContentSeries', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.ContentSeries (
        SeriesId    UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_ContentSeries PRIMARY KEY,
        Name        NVARCHAR(120)    NOT NULL CONSTRAINT UQ_ContentSeries_Name UNIQUE,
        Pillar      NVARCHAR(20)     NULL,
        Platforms   NVARCHAR(300)    NULL,
        Rhythm      NVARCHAR(60)     NULL,
        IsActive    BIT              NOT NULL CONSTRAINT DF_ContentSeries_IsActive DEFAULT (1),
        SortOrder   INT              NOT NULL CONSTRAINT DF_ContentSeries_SortOrder DEFAULT (0),
        CreatedAt   DATETIME2(0)     NOT NULL,
        UpdatedAt   DATETIME2(0)     NOT NULL
    );
    PRINT 'Created table: ContentSeries';
END
GO

-- ── The piece's new fields ───────────────────────────────────────────────────

IF COL_LENGTH('dbo.KeywordContent', 'Pillar') IS NULL
    ALTER TABLE dbo.KeywordContent ADD
        Pillar        NVARCHAR(20)     NULL CONSTRAINT CK_KeywordContent_Pillar CHECK (Pillar IN ('proof', 'vita', 'doctors', 'patients', 'founder', 'data')),
        SeriesId      UNIQUEIDENTIFIER NULL CONSTRAINT FK_KeywordContent_Series REFERENCES dbo.ContentSeries(SeriesId) ON DELETE SET NULL,
        Voice         NVARCHAR(20)     NULL CONSTRAINT CK_KeywordContent_Voice CHECK (Voice IN ('founder', 'nexeagle', 'doctordekho')),
        WeekStart     DATE             NULL,
        MainText      NVARCHAR(MAX)    NULL,
        RecordingNote NVARCHAR(300)    NULL;
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_KeywordContent_WeekStart')
    CREATE INDEX IX_KeywordContent_WeekStart ON dbo.KeywordContent (WeekStart) WHERE WeekStart IS NOT NULL;
GO

-- ── Platforms of a piece ─────────────────────────────────────────────────────

IF OBJECT_ID('dbo.ContentChannels', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.ContentChannels (
        ChannelId       UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_ContentChannels PRIMARY KEY,
        ContentId       UNIQUEIDENTIFIER NOT NULL CONSTRAINT FK_ContentChannels_Content REFERENCES dbo.KeywordContent(ContentId) ON DELETE CASCADE,
        Platform        NVARCHAR(20)     NOT NULL CONSTRAINT CK_ContentChannels_Platform CHECK (Platform IN ('linkedin', 'instagram', 'facebook', 'youtube', 'wachannel', 'quora', 'x', 'reddit', 'substack', 'gbp')),
        ScheduledAt     DATETIME2(0)     NULL,       -- UTC; the screens show India time
        Mode            NVARCHAR(10)     NOT NULL CONSTRAINT CK_ContentChannels_Mode CHECK (Mode IN ('direct', 'hand')),
        Status          NVARCHAR(20)     NOT NULL CONSTRAINT CK_ContentChannels_Status CHECK (Status IN ('draft', 'review', 'approved', 'scheduled', 'posted', 'skipped')),
        PostUrl         NVARCHAR(500)    NULL,
        PostedAt        DATETIME2(0)     NULL,
        PostedByUserId  UNIQUEIDENTIFIER NULL,
        UpdatedAt       DATETIME2(0)     NOT NULL,
        CONSTRAINT UQ_ContentChannels_Piece_Platform UNIQUE (ContentId, Platform)
    );
    CREATE INDEX IX_ContentChannels_ScheduledAt ON dbo.ContentChannels (ScheduledAt);
    PRINT 'Created table: ContentChannels';
END
GO

-- ── The weekly rhythm ────────────────────────────────────────────────────────

IF OBJECT_ID('dbo.ContentSlots', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.ContentSlots (
        SlotId      UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_ContentSlots PRIMARY KEY,
        DayOfWeek   INT              NOT NULL CONSTRAINT CK_ContentSlots_Day CHECK (DayOfWeek BETWEEN 1 AND 7),  -- 1 = Monday
        [Time]      TIME(0)          NOT NULL,   -- India time
        Platform    NVARCHAR(20)     NOT NULL,
        Format      NVARCHAR(60)     NOT NULL,
        Voice       NVARCHAR(20)     NULL,
        IsActive    BIT              NOT NULL CONSTRAINT DF_ContentSlots_IsActive DEFAULT (1),
        SortOrder   INT              NOT NULL CONSTRAINT DF_ContentSlots_SortOrder DEFAULT (0),
        UpdatedAt   DATETIME2(0)     NOT NULL
    );
    PRINT 'Created table: ContentSlots';
END
GO

-- ── Week themes ──────────────────────────────────────────────────────────────

IF OBJECT_ID('dbo.ContentWeeks', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.ContentWeeks (
        WeekStart       DATE             NOT NULL CONSTRAINT PK_ContentWeeks PRIMARY KEY,  -- a Monday
        Theme           NVARCHAR(200)    NULL,
        RecordingAt     DATETIME2(0)     NULL,   -- UTC
        RecordingNote   NVARCHAR(300)    NULL,
        UpdatedByUserId UNIQUEIDENTIFIER NULL,
        UpdatedAt       DATETIME2(0)     NOT NULL
    );
    PRINT 'Created table: ContentWeeks';
END
GO

-- ── Seeds from the Content Playbook (only into empty tables) ─────────────────

IF NOT EXISTS (SELECT 1 FROM dbo.ContentSlots)
BEGIN
    INSERT dbo.ContentSlots (SlotId, DayOfWeek, [Time], Platform, Format, Voice, SortOrder, UpdatedAt) VALUES
        (NEWID(), 1, '09:00', 'quora',     'Answer',            'founder',     1,  SYSUTCDATETIME()),
        (NEWID(), 1, '10:30', 'linkedin',  'Story post',        'founder',     2,  SYSUTCDATETIME()),
        (NEWID(), 1, '10:30', 'x',         'Thread',            'founder',     3,  SYSUTCDATETIME()),
        (NEWID(), 2, '19:00', 'instagram', 'Reel',              'nexeagle',    4,  SYSUTCDATETIME()),
        (NEWID(), 2, '19:00', 'facebook',  'Reel',              'nexeagle',    5,  SYSUTCDATETIME()),
        (NEWID(), 2, '19:00', 'youtube',   'Short',             'founder',     6,  SYSUTCDATETIME()),
        (NEWID(), 2, '19:30', 'wachannel', 'Update',            'nexeagle',    7,  SYSUTCDATETIME()),
        (NEWID(), 3, '09:00', 'quora',     'Answer',            'founder',     8,  SYSUTCDATETIME()),
        (NEWID(), 3, '11:00', 'linkedin',  'Carousel',          'founder',     9,  SYSUTCDATETIME()),
        (NEWID(), 3, '11:00', 'instagram', 'Carousel',          'nexeagle',    10, SYSUTCDATETIME()),
        (NEWID(), 4, '12:00', 'linkedin',  'Demo clip',         'founder',     11, SYSUTCDATETIME()),
        (NEWID(), 4, '12:00', 'instagram', 'Demo clip',         'nexeagle',    12, SYSUTCDATETIME()),
        (NEWID(), 4, '12:00', 'facebook',  'Doctor groups',     'nexeagle',    13, SYSUTCDATETIME()),
        (NEWID(), 4, '12:00', 'youtube',   'Short',             'founder',     14, SYSUTCDATETIME()),
        (NEWID(), 5, '09:00', 'quora',     'Answer',            'founder',     15, SYSUTCDATETIME()),
        (NEWID(), 5, '12:00', 'gbp',       'Update',            'doctordekho', 16, SYSUTCDATETIME()),
        (NEWID(), 5, '19:00', 'instagram', 'Reel for patients', 'doctordekho', 17, SYSUTCDATETIME()),
        (NEWID(), 5, '19:00', 'facebook',  'Reel for patients', 'doctordekho', 18, SYSUTCDATETIME()),
        (NEWID(), 6, '10:00', 'youtube',   'Long video',        'founder',     19, SYSUTCDATETIME()),
        (NEWID(), 6, '10:00', 'linkedin',  'Long-video cut',    'founder',     20, SYSUTCDATETIME());
    PRINT 'Seeded the weekly rhythm (20 slots)';
END
GO

IF NOT EXISTS (SELECT 1 FROM dbo.ContentSeries)
BEGIN
    INSERT dbo.ContentSeries (SeriesId, Name, Pillar, Platforms, Rhythm, SortOrder, CreatedAt, UpdatedAt) VALUES
        (NEWID(), N'A day with Vita',            'vita',     N'Reels, Shorts, LinkedIn',                     N'Weekly',            1, SYSUTCDATETIME(), SYSUTCDATETIME()),
        (NEWID(), N'Your specialty, simplified', 'doctors',  N'LinkedIn, Facebook groups',                   N'Weekly',            2, SYSUTCDATETIME(), SYSUTCDATETIME()),
        (NEWID(), N'The 1,000 counter',          'proof',    N'LinkedIn, WhatsApp Channel',                  N'Monthly',           3, SYSUTCDATETIME(), SYSUTCDATETIME()),
        (NEWID(), N'Live in your city',          'patients', N'Instagram, Facebook, Google Business Profile', N'When a town opens', 4, SYSUTCDATETIME(), SYSUTCDATETIME()),
        (NEWID(), N'Ask Tasquil',                'founder',  N'YouTube, Instagram Live',                     N'Monthly',           5, SYSUTCDATETIME(), SYSUTCDATETIME());
    PRINT 'Seeded 5 series';
END
GO

IF NOT EXISTS (SELECT 1 FROM dbo.ContentWeeks)
BEGIN
    INSERT dbo.ContentWeeks (WeekStart, Theme, RecordingAt, RecordingNote, UpdatedAt) VALUES
        ('2026-12-28', N'Year one in numbers',       NULL,                  NULL,                                                              SYSUTCDATETIME()),
        ('2027-01-04', N'Meet Vita',                 '2027-01-02 04:30:00', N'Long video, 5 talking clips, 3 Vita screen recordings (test patients)', SYSUTCDATETIME()),
        ('2027-01-11', N'1,000 doctors',             NULL,                  NULL,                                                              SYSUTCDATETIME()),
        ('2027-01-18', N'Patients and Doctor Dekho', '2027-01-16 04:30:00', N'Long video and Hindi Reels for Doctor Dekho',                     SYSUTCDATETIME());
    PRINT 'Seeded 4 week themes';
END
GO
