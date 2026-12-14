-- =============================================================================
-- 42 · Marketing → Manage Website
--
-- The places Doctor Dekho serves, and the text of its pages, move from the site's code into the CMS:
--   SitePlaces     towns and their neighbourhoods or markets. Doctor Dekho reads the active ones and
--                  adds them to its own list, so a new town needs no code change. Seeded with Seemanchal.
--   SitePageTexts  title, description, intro and questions for one page. The live text is what Doctor
--                  Dekho shows; a draft (from the team or from Claude) waits beside it until a person
--                  with website.publish applies it. Pages without a row keep the site's own templates.
--   website.view / website.edit / website.publish permissions, granted to Administrator, Manager and
--   Marketing team, and work.claude to roles that get website.view.
-- Safe to run more than once.
-- =============================================================================

USE CMSDatabase;
GO

IF OBJECT_ID('dbo.SitePlaces', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.SitePlaces (
        PlaceId         UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_SitePlaces PRIMARY KEY,
        Site            NVARCHAR(20)     NOT NULL CONSTRAINT CK_SitePlaces_Site CHECK (Site IN ('doctordekho', 'nexeagle')),
        City            NVARCHAR(100)    NOT NULL,      -- as the doctors' records spell it (Purnea)
        State           NVARCHAR(100)    NOT NULL,
        Area            NVARCHAR(100)    NULL,          -- a neighbourhood, market or block; NULL for the town itself
        AlsoKnownAs     NVARCHAR(200)    NULL,          -- how people search for it (Purnia), comma separated
        IsActive        BIT              NOT NULL CONSTRAINT DF_SitePlaces_IsActive DEFAULT (1),
        SortOrder       INT              NOT NULL CONSTRAINT DF_SitePlaces_SortOrder DEFAULT (0),
        UpdatedByUserId UNIQUEIDENTIFIER NULL,
        UpdatedByName   NVARCHAR(200)    NULL,
        CreatedAt       DATETIME2(0)     NOT NULL,
        UpdatedAt       DATETIME2(0)     NOT NULL
    );
    CREATE UNIQUE INDEX UX_SitePlaces_Place ON dbo.SitePlaces (Site, City, State, Area);
    PRINT 'Created table: SitePlaces';
END
GO

IF OBJECT_ID('dbo.SitePageTexts', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.SitePageTexts (
        PageTextId        UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_SitePageTexts PRIMARY KEY,
        Site              NVARCHAR(20)     NOT NULL CONSTRAINT CK_SitePageTexts_Site CHECK (Site IN ('doctordekho', 'nexeagle')),
        Path              NVARCHAR(400)    NOT NULL,    -- /specialties/urology/purnea-bihar, lower case, no trailing slash
        MainKeyword       NVARCHAR(200)    NULL,
        -- What the site shows (NULL fields keep the template)
        Title             NVARCHAR(200)    NULL,
        Description       NVARCHAR(400)    NULL,
        Intro             NVARCHAR(4000)   NULL,
        FaqJson           NVARCHAR(MAX)    NULL,        -- [{ "q": "...", "a": "..." }]
        LiveAt            DATETIME2(0)     NULL,
        LiveByName        NVARCHAR(200)    NULL,
        -- A change waiting to be applied
        DraftTitle        NVARCHAR(200)    NULL,
        DraftDescription  NVARCHAR(400)    NULL,
        DraftIntro        NVARCHAR(4000)   NULL,
        DraftFaqJson      NVARCHAR(MAX)    NULL,
        DraftNote         NVARCHAR(1000)   NULL,        -- why: the searches it answers
        DraftByName       NVARCHAR(200)    NULL,
        DraftAt           DATETIME2(0)     NULL,
        HasDraft          BIT              NOT NULL CONSTRAINT DF_SitePageTexts_HasDraft DEFAULT (0),
        CreatedAt         DATETIME2(0)     NOT NULL,
        UpdatedAt         DATETIME2(0)     NOT NULL
    );
    CREATE UNIQUE INDEX UX_SitePageTexts_Path ON dbo.SitePageTexts (Site, Path);
    PRINT 'Created table: SitePageTexts';
END
GO

-- ── Seemanchal places (Tasquil, 14 Dec 2026) ─────────────────────────────────────

DECLARE @Now DATETIME2(0) = SYSUTCDATETIME();
DECLARE @Seed TABLE (City NVARCHAR(100), Area NVARCHAR(100) NULL, AlsoKnownAs NVARCHAR(200) NULL, SortOrder INT);
INSERT @Seed VALUES
    ('Purnea', NULL, 'Purnia', 10),
    ('Purnea', 'Line Bazar', NULL, 11),
    ('Purnea', 'Bhatta Bazar', NULL, 12),
    ('Purnea', 'Khazanchi Haat', NULL, 13),
    ('Purnea', 'Madhubani', NULL, 14),
    ('Purnea', 'Gulabbagh', 'Gulab Bagh', 15),
    ('Kishanganj', NULL, NULL, 20),
    ('Kishanganj', 'Thana Chowk', NULL, 21),
    ('Kishanganj', 'Bahadurganj', NULL, 22),
    ('Kishanganj', 'Thakurganj', NULL, 23),
    ('Araria', NULL, NULL, 30),
    ('Forbesganj', NULL, 'Forbesganj, Farbisganj', 40),
    ('Katihar', NULL, NULL, 50);

INSERT INTO dbo.SitePlaces (PlaceId, Site, City, State, Area, AlsoKnownAs, IsActive, SortOrder, UpdatedByName, CreatedAt, UpdatedAt)
SELECT NEWID(), 'doctordekho', s.City, 'Bihar', s.Area, s.AlsoKnownAs, 1, s.SortOrder, 'Set up', @Now, @Now
FROM @Seed s
WHERE NOT EXISTS (SELECT 1 FROM dbo.SitePlaces p
                  WHERE p.Site = 'doctordekho' AND p.City = s.City AND p.State = 'Bihar'
                    AND ((p.Area IS NULL AND s.Area IS NULL) OR p.Area = s.Area));
PRINT CONCAT('Seemanchal places added: ', @@ROWCOUNT);
GO

-- ── Permissions ──────────────────────────────────────────────────────────────

MERGE dbo.CmsPermissions AS target
USING (VALUES
    ('website.view',    'website', 'view',    'See Manage Website: coverage, pages and the fix list', 150),
    ('website.edit',    'website', 'edit',    'Draft page text and check pages',                      151),
    ('website.publish', 'website', 'publish', 'Put page text live and change the places served',      152)
) AS source ([Key], PageKey, Action, DisplayName, SortOrder)
ON target.[Key] = source.[Key]
WHEN NOT MATCHED THEN
    INSERT (PermissionId, [Key], PageKey, Action, DisplayName, Category, SortOrder)
    VALUES (NEWID(), source.[Key], source.PageKey, source.Action, source.DisplayName, 'Website', source.SortOrder)
WHEN MATCHED THEN
    UPDATE SET DisplayName = source.DisplayName, Category = 'Website', SortOrder = source.SortOrder;
PRINT CONCAT('Website permissions added or updated: ', @@ROWCOUNT);
GO

DECLARE @Grants TABLE (RoleId UNIQUEIDENTIFIER, [Key] NVARCHAR(100));
INSERT @Grants VALUES
    ('B0000001-0000-0000-0000-000000000001', 'website.view'),     -- Administrator
    ('B0000001-0000-0000-0000-000000000001', 'website.edit'),
    ('B0000001-0000-0000-0000-000000000001', 'website.publish'),
    ('B0000001-0000-0000-0000-000000000004', 'website.view'),     -- Manager
    ('B0000001-0000-0000-0000-000000000004', 'website.edit'),
    ('B0000001-0000-0000-0000-000000000004', 'website.publish'),
    ('B0000001-0000-0000-0000-000000000007', 'website.view'),     -- Marketing team
    ('B0000001-0000-0000-0000-000000000007', 'website.edit');

INSERT INTO dbo.CmsRolePermissions (RoleId, PermissionId)
SELECT DISTINCT g.RoleId, p.PermissionId
FROM @Grants g
JOIN dbo.CmsPermissions p ON p.[Key] = g.[Key]
JOIN dbo.CmsRoles r ON r.RoleId = g.RoleId
WHERE NOT EXISTS (SELECT 1 FROM dbo.CmsRolePermissions rp WHERE rp.RoleId = g.RoleId AND rp.PermissionId = p.PermissionId);
PRINT CONCAT('Website grants added: ', @@ROWCOUNT);
GO

-- Claude works on the website for anyone who can see it.
INSERT INTO dbo.CmsRolePermissions (RoleId, PermissionId)
SELECT DISTINCT rp.RoleId, c.PermissionId
FROM dbo.CmsRolePermissions rp
JOIN dbo.CmsPermissions area ON area.PermissionId = rp.PermissionId AND area.[Key] = 'website.view'
CROSS JOIN (SELECT PermissionId FROM dbo.CmsPermissions WHERE [Key] = 'work.claude') c
WHERE NOT EXISTS (SELECT 1 FROM dbo.CmsRolePermissions x WHERE x.RoleId = rp.RoleId AND x.PermissionId = c.PermissionId);
PRINT CONCAT('Claude grants added for Manage Website: ', @@ROWCOUNT);
GO
