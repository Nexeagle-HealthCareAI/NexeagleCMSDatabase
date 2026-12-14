-- =============================================================================
-- 47 · Marketing → Google: Business Profile reviews, indexing checks
--
--   GoogleReviews         reviews of each brand's Google Business Profile, read every 30 minutes, with the reply on
--                         Google. Praise-only reviews of 4 or 5 stars can be answered by the CMS on its own (switch,
--                         off by default), in the reviewer's own language (Hindi, Hinglish or English) and simple
--                         words. Low ratings, complaints and anything about an illness, treatment, bill or price get
--                         a draft that waits for a person.
--   GoogleReviewSettings  one row: the switch, the lowest star rating answered on its own, a daily limit and the
--                         sign-off for each brand.
--   GoogleIndexChecks     Search Console URL Inspection of each brand's important and new pages: indexed or not and why.
--   GoogleSitemaps        each site's sitemaps as Search Console reports them (submitted, read, errors).
-- Permission google.reviews (reply to reviews, switch auto-replies): Administrator, Manager, Marketing team.
-- Submitting a sitemap needs google.connect. Safe to run more than once.
-- =============================================================================

USE CMSDatabase;
GO

-- sqlcmd starts with QUOTED_IDENTIFIER OFF; filtered indexes and computed columns need it ON.
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

IF OBJECT_ID('dbo.GoogleReviews', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.GoogleReviews (
        ReviewId           UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_GoogleReviews PRIMARY KEY,
        AccountId          UNIQUEIDENTIFIER NOT NULL,
        Brand              NVARCHAR(30)     NOT NULL,
        ReviewName         NVARCHAR(300)    NOT NULL,     -- accounts/…/locations/…/reviews/…
        ReviewerName       NVARCHAR(200)    NULL,
        Stars              TINYINT          NOT NULL CONSTRAINT DF_GoogleReviews_Stars DEFAULT (0),
        Comment            NVARCHAR(4000)   NULL,
        Language           NVARCHAR(10)     NOT NULL CONSTRAINT DF_GoogleReviews_Language DEFAULT ('en'),   -- en / hi / hinglish
        WrittenAt          DATETIME2(3)     NOT NULL,
        EditedAt           DATETIME2(3)     NOT NULL,
        ReplyText          NVARCHAR(4000)   NULL,     -- the reply on Google
        ReplyAt            DATETIME2(3)     NULL,
        RepliedBy          NVARCHAR(200)    NULL,
        IsAutoReply        BIT              NOT NULL CONSTRAINT DF_GoogleReviews_IsAutoReply DEFAULT (0),
        Status             NVARCHAR(20)     NOT NULL CONSTRAINT DF_GoogleReviews_Status DEFAULT ('New'),   -- New / Draft / NeedsPerson / Replied / Skipped
        NeedsPersonReason  NVARCHAR(200)    NULL,
        Urgent             BIT              NOT NULL CONSTRAINT DF_GoogleReviews_Urgent DEFAULT (0),
        DraftText          NVARCHAR(4000)   NULL,
        DraftBy            NVARCHAR(200)    NULL,
        DraftAt            DATETIME2(3)     NULL,
        Error              NVARCHAR(500)    NULL,
        CheckedAt          DATETIME2(3)     NULL,
        FirstSeenAt        DATETIME2(3)     NOT NULL,
        UpdatedAt          DATETIME2(3)     NOT NULL
    );
    CREATE UNIQUE INDEX UX_GoogleReviews_Name ON dbo.GoogleReviews (ReviewName);
    CREATE INDEX IX_GoogleReviews_Brand ON dbo.GoogleReviews (Brand, Status, WrittenAt DESC);
    PRINT 'Created table: GoogleReviews';
END
GO

IF OBJECT_ID('dbo.GoogleReviewSettings', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.GoogleReviewSettings (
        SettingsId          INT            NOT NULL CONSTRAINT PK_GoogleReviewSettings PRIMARY KEY,
        AutoOn              BIT            NOT NULL CONSTRAINT DF_GoogleReviewSettings_AutoOn DEFAULT (0),
        OnSince             DATETIME2(3)   NULL,     -- only reviews written after this are answered on their own
        MinStars            TINYINT        NOT NULL CONSTRAINT DF_GoogleReviewSettings_MinStars DEFAULT (4),
        MaxPerDay           INT            NOT NULL CONSTRAINT DF_GoogleReviewSettings_MaxPerDay DEFAULT (20),
        SignOffDoctorDekho  NVARCHAR(100)  NULL,
        SignOffNexEagle     NVARCHAR(100)  NULL,
        UpdatedByName       NVARCHAR(200)  NULL,
        UpdatedAt           DATETIME2(3)   NOT NULL
    );
    INSERT INTO dbo.GoogleReviewSettings (SettingsId, AutoOn, MinStars, MaxPerDay, SignOffDoctorDekho, SignOffNexEagle, UpdatedAt)
    VALUES (1, 0, 4, 20, N'Team Doctor Dekho', N'Team NexEagle', SYSUTCDATETIME());
    PRINT 'Created table: GoogleReviewSettings';
END
GO

IF OBJECT_ID('dbo.GoogleIndexChecks', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.GoogleIndexChecks (
        CheckId          UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_GoogleIndexChecks PRIMARY KEY,
        AccountId        UNIQUEIDENTIFIER NOT NULL,
        Site             NVARCHAR(300)    NOT NULL,     -- the Search Console property
        Url              NVARCHAR(800)    NOT NULL,
        Why              NVARCHAR(30)     NOT NULL CONSTRAINT DF_GoogleIndexChecks_Why DEFAULT ('sitemap'),   -- new / busy / sitemap / asked
        Verdict          NVARCHAR(30)     NULL,         -- PASS / PARTIAL / FAIL / NEUTRAL
        CoverageState    NVARCHAR(200)    NULL,         -- e.g. "Crawled - currently not indexed"
        IndexingState    NVARCHAR(60)     NULL,
        RobotsState      NVARCHAR(60)     NULL,
        FetchState       NVARCHAR(60)     NULL,
        GoogleCanonical  NVARCHAR(800)    NULL,
        UserCanonical    NVARCHAR(800)    NULL,
        LastCrawlAt      DATETIME2(3)     NULL,
        Impressions      INT              NOT NULL CONSTRAINT DF_GoogleIndexChecks_Impressions DEFAULT (0),   -- Search Console, 28 days
        CheckedAt        DATETIME2(3)     NULL,
        Error            NVARCHAR(500)    NULL,
        FirstSeenAt      DATETIME2(3)     NOT NULL
    );
    CREATE UNIQUE INDEX UX_GoogleIndexChecks_Url ON dbo.GoogleIndexChecks (Site, Url);
    PRINT 'Created table: GoogleIndexChecks';
END
GO

IF OBJECT_ID('dbo.GoogleSitemaps', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.GoogleSitemaps (
        SitemapId      UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_GoogleSitemaps PRIMARY KEY,
        AccountId      UNIQUEIDENTIFIER NOT NULL,
        Site           NVARCHAR(300)    NOT NULL,
        Path           NVARCHAR(800)    NOT NULL,
        LastSubmitted  DATETIME2(3)     NULL,
        LastRead       DATETIME2(3)     NULL,
        IsPending      BIT              NOT NULL CONSTRAINT DF_GoogleSitemaps_IsPending DEFAULT (0),
        Errors         INT              NOT NULL CONSTRAINT DF_GoogleSitemaps_Errors DEFAULT (0),
        Warnings       INT              NOT NULL CONSTRAINT DF_GoogleSitemaps_Warnings DEFAULT (0),
        Submitted      BIGINT           NULL,
        CheckedAt      DATETIME2(3)     NOT NULL
    );
    CREATE UNIQUE INDEX UX_GoogleSitemaps_Path ON dbo.GoogleSitemaps (Site, Path);
    PRINT 'Created table: GoogleSitemaps';
END
GO

MERGE dbo.CmsPermissions AS target
USING (VALUES
    ('google.reviews', 'google', 'reviews', 'Reply to Google reviews and switch review auto-replies', 143)
) AS source ([Key], PageKey, Action, DisplayName, SortOrder)
ON target.[Key] = source.[Key]
WHEN NOT MATCHED THEN
    INSERT (PermissionId, [Key], PageKey, Action, DisplayName, Category, SortOrder)
    VALUES (NEWID(), source.[Key], source.PageKey, source.Action, source.DisplayName, 'Google', source.SortOrder)
WHEN MATCHED THEN
    UPDATE SET DisplayName = source.DisplayName, Category = 'Google', SortOrder = source.SortOrder;
GO

DECLARE @Grants TABLE (RoleId UNIQUEIDENTIFIER, [Key] NVARCHAR(100));
INSERT @Grants VALUES
    ('B0000001-0000-0000-0000-000000000001', 'google.reviews'),   -- Administrator
    ('B0000001-0000-0000-0000-000000000004', 'google.reviews'),   -- Manager
    ('B0000001-0000-0000-0000-000000000007', 'google.reviews');   -- Marketing team

INSERT INTO dbo.CmsRolePermissions (RoleId, PermissionId)
SELECT DISTINCT g.RoleId, p.PermissionId
FROM @Grants g
JOIN dbo.CmsPermissions p ON p.[Key] = g.[Key]
JOIN dbo.CmsRoles r ON r.RoleId = g.RoleId
WHERE NOT EXISTS (SELECT 1 FROM dbo.CmsRolePermissions rp WHERE rp.RoleId = g.RoleId AND rp.PermissionId = p.PermissionId);
PRINT CONCAT('Google review grants added: ', @@ROWCOUNT);
GO
