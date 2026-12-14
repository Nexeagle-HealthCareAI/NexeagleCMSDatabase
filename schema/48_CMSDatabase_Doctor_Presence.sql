-- =============================================================================
-- 48 · Marketing → Manage Website → Doctors: each Doctor Dekho doctor's page and the links that lead to it
--
--   DoctorPresence  one row per doctor listed on Doctor Dekho (partner and request-only), refreshed daily from the
--                   site's /api/seo/doctors: what the page still lacks (photo, about, fee, …), how often Search shows
--                   it, whether the doctor's own Google listing links to it (asked, linked, no listing, declined;
--                   "linked" is also set when Analytics sees visits tagged doctor-listing), and where the
--                   "Find me on Doctor Dekho" badge is shown (reported by the badge itself).
-- Uses the Manage Website permissions (website.view to see, website.edit to change). Safe to run more than once.
-- =============================================================================

USE CMSDatabase;
GO

-- sqlcmd starts with QUOTED_IDENTIFIER OFF; filtered indexes and computed columns need it ON.
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

IF OBJECT_ID('dbo.DoctorPresence', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.DoctorPresence (
        DoctorKey        NVARCHAR(80)   NOT NULL CONSTRAINT PK_DoctorPresence PRIMARY KEY,   -- the id after "--" in the page address
        Slug             NVARCHAR(220)  NOT NULL,
        Name             NVARCHAR(200)  NOT NULL,
        Kind             NVARCHAR(20)   NOT NULL,     -- partner / unclaimed
        Specialty        NVARCHAR(120)  NULL,
        City             NVARCHAR(120)  NULL,
        Gaps             NVARCHAR(300)  NOT NULL CONSTRAINT DF_DoctorPresence_Gaps DEFAULT (''),
        Impressions      INT            NOT NULL CONSTRAINT DF_DoctorPresence_Impressions DEFAULT (0),   -- Search Console, 28 days
        Clicks           INT            NOT NULL CONSTRAINT DF_DoctorPresence_Clicks DEFAULT (0),
        ListingStatus    NVARCHAR(20)   NOT NULL CONSTRAINT DF_DoctorPresence_ListingStatus DEFAULT ('Unknown'),   -- Unknown / Asked / Linked / NoListing / Declined
        ListingVisits    INT            NOT NULL CONSTRAINT DF_DoctorPresence_ListingVisits DEFAULT (0),   -- 90 days, utm_campaign doctor-listing
        BadgeVisits      INT            NOT NULL CONSTRAINT DF_DoctorPresence_BadgeVisits DEFAULT (0),     -- 90 days, utm_campaign doctor-badge
        BadgePages       NVARCHAR(2000) NULL,         -- pages showing the badge, one per line
        BadgeSeenAt      DATETIME2(3)   NULL,
        AskedAt          DATETIME2(3)   NULL,
        AskedByName      NVARCHAR(200)  NULL,
        Note             NVARCHAR(500)  NULL,
        Listed           BIT            NOT NULL CONSTRAINT DF_DoctorPresence_Listed DEFAULT (1),   -- still on the site
        SeenAt           DATETIME2(3)   NOT NULL,
        UpdatedAt        DATETIME2(3)   NOT NULL
    );
    CREATE INDEX IX_DoctorPresence_Slug ON dbo.DoctorPresence (Slug);
    PRINT 'Created table: DoctorPresence';
END
GO
