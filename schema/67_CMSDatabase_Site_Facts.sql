-- =============================================================================
-- 67 · Websites → AEO and GEO (MARKETING-31): the same facts everywhere
--
--   SiteFacts        the facts each site wants every page, listing and AI answer to give the same way: the name, phone,
--                    email, office and prices. Kind text (the words appear), phone (any other phone number shown is a
--                    clash) or price (a different amount beside the product is a clash). Only facts the live sites state.
--   SiteFactSources  where the facts are read from: the site's own key pages, its llms.txt and Markdown copy, and the
--                    directories and profiles it is (or should be) listed on, with each listing's state (not listed,
--                    submitted, live, wrong). The CMS reads each one with an address every week and keeps what it found.
-- Safe to run more than once. Run BEFORE deploying the CMS API.
-- =============================================================================

USE CMSDatabase;
GO

SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

IF OBJECT_ID('dbo.SiteFacts', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.SiteFacts (
        FactId      UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_SiteFacts PRIMARY KEY,
        Site        NVARCHAR(20)     NOT NULL,
        [Key]       NVARCHAR(40)     NOT NULL,
        Label       NVARCHAR(100)    NOT NULL,
        Kind        NVARCHAR(10)     NOT NULL CONSTRAINT CK_SiteFacts_Kind CHECK (Kind IN ('text', 'phone', 'price')),
        Value       NVARCHAR(400)    NOT NULL,     -- as it should read; for a price, the amount in rupees
        Product     NVARCHAR(60)     NULL,         -- for a price: the product it belongs to (1HMS, 1Rad)
        AlsoAccept  NVARCHAR(1000)   NULL,         -- other ways of writing it that are right, one per line
        IsActive    BIT              NOT NULL CONSTRAINT DF_SiteFacts_Active DEFAULT (1),
        SortOrder   INT              NOT NULL CONSTRAINT DF_SiteFacts_Sort DEFAULT (0),
        UpdatedBy   NVARCHAR(200)    NULL,
        UpdatedAt   DATETIME2(3)     NOT NULL CONSTRAINT DF_SiteFacts_Updated DEFAULT (SYSUTCDATETIME())
    );
    CREATE UNIQUE INDEX UX_SiteFacts_Key ON dbo.SiteFacts (Site, [Key]);
    PRINT 'Created table: SiteFacts';
END
GO

-- Facts as the live sites state them today (nexeagle.com/llms.txt and Doctor Dekho's pages); nothing invented.
MERGE dbo.SiteFacts AS t
USING (VALUES
    ('nexeagle',    'name',        'Name',                  'text',  'NexEagle',               NULL,   NULL,                                10),
    ('nexeagle',    'phone',       'Phone',                 'phone', '+91 80749 06808',        NULL,   NULL,                                20),
    ('nexeagle',    'email',       'Email',                 'text',  'info@nexeagle.com',      NULL,   NULL,                                30),
    ('nexeagle',    'office',      'Office',                'text',  'Kolkata',                NULL,   NULL,                                40),
    ('nexeagle',    'price-1hms',  '1HMS price (a year)',   'price', '12000',                  '1HMS', NULL,                                50),
    ('nexeagle',    'price-1rad',  '1Rad price (a year)',   'price', '25000',                  '1Rad', NULL,                                60),
    ('doctordekho', 'name',        'Name',                  'text',  'Doctor Dekho',           NULL,   'DoctorDekho',                       10),
    ('doctordekho', 'run-by',      'Run by',                'text',  'NexEagle',               NULL,   NULL,                                20),
    ('doctordekho', 'emergency',   'Emergency number',      'text',  '108',                    NULL,   NULL,                                30)
) AS s (Site, [Key], Label, Kind, Value, Product, AlsoAccept, SortOrder)
ON t.Site = s.Site AND t.[Key] = s.[Key]
WHEN NOT MATCHED THEN
    INSERT (FactId, Site, [Key], Label, Kind, Value, Product, AlsoAccept, SortOrder, UpdatedBy)
    VALUES (NEWID(), s.Site, s.[Key], s.Label, s.Kind, s.Value, s.Product, s.AlsoAccept, s.SortOrder, 'Script 67');
PRINT CONCAT('Facts added: ', @@ROWCOUNT);
GO

IF OBJECT_ID('dbo.SiteFactSources', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.SiteFactSources (
        SourceId       UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_SiteFactSources PRIMARY KEY,
        Site           NVARCHAR(20)     NOT NULL,
        Kind           NVARCHAR(12)     NOT NULL CONSTRAINT CK_SiteFactSources_Kind CHECK (Kind IN ('page', 'directory')),
        Name           NVARCHAR(100)    NOT NULL,
        Url            NVARCHAR(500)    NULL,
        Status         NVARCHAR(12)     NOT NULL CONSTRAINT CK_SiteFactSources_Status CHECK (Status IN ('live', 'not-listed', 'submitted', 'wrong')),
        Note           NVARCHAR(600)    NULL,
        CheckedAt      DATETIME2(3)     NULL,
        CheckHttp      INT              NULL,
        ClashCount     INT              NULL,
        ResultJson     NVARCHAR(MAX)    NULL,     -- each fact: found, missing or clash, and what was seen
        UpdatedBy      NVARCHAR(200)    NULL,
        UpdatedAt      DATETIME2(3)     NOT NULL CONSTRAINT DF_SiteFactSources_Updated DEFAULT (SYSUTCDATETIME())
    );
    CREATE UNIQUE INDEX UX_SiteFactSources_Name ON dbo.SiteFactSources (Site, Name);
    PRINT 'Created table: SiteFactSources';
END
GO

MERGE dbo.SiteFactSources AS t
USING (VALUES
    ('nexeagle',    'page',      'Home page',               'https://nexeagle.com/',                  'live'),
    ('nexeagle',    'page',      'Contact',                 'https://nexeagle.com/contact',           'live'),
    ('nexeagle',    'page',      '1HMS page',               'https://nexeagle.com/solutions/1hms',    'live'),
    ('nexeagle',    'page',      '1Rad page',               'https://nexeagle.com/solutions/1rad',    'live'),
    ('nexeagle',    'page',      'llms.txt',                'https://nexeagle.com/llms.txt',          'live'),
    ('nexeagle',    'page',      'Markdown home page',      'https://nexeagle.com/index.md',          'live'),
    ('nexeagle',    'directory', 'Google Business Profile', NULL,                                     'not-listed'),
    ('nexeagle',    'directory', 'Bing Places',             NULL,                                     'not-listed'),
    ('nexeagle',    'directory', 'LinkedIn company page',   NULL,                                     'not-listed'),
    ('nexeagle',    'directory', 'Crunchbase',              NULL,                                     'not-listed'),
    ('nexeagle',    'directory', 'G2',                      NULL,                                     'not-listed'),
    ('nexeagle',    'directory', 'Capterra',                NULL,                                     'not-listed'),
    ('nexeagle',    'directory', 'GetApp',                  NULL,                                     'not-listed'),
    ('nexeagle',    'directory', 'Software Advice',         NULL,                                     'not-listed'),
    ('nexeagle',    'directory', 'SoftwareSuggest',         NULL,                                     'not-listed'),
    ('nexeagle',    'directory', 'Techjockey',              NULL,                                     'not-listed'),
    ('nexeagle',    'directory', 'Product Hunt',            NULL,                                     'not-listed'),
    ('doctordekho', 'page',      'Home page',               'https://doctordekho.nexeagle.com/',      'live'),
    ('doctordekho', 'page',      'About',                   'https://doctordekho.nexeagle.com/about', 'live'),
    ('doctordekho', 'page',      'llms.txt',                'https://doctordekho.nexeagle.com/llms.txt', 'live'),
    ('doctordekho', 'page',      'Markdown home page',      'https://doctordekho.nexeagle.com/index.md', 'live'),
    ('doctordekho', 'directory', 'Google Business Profile', NULL,                                     'not-listed'),
    ('doctordekho', 'directory', 'Bing Places',             NULL,                                     'not-listed'),
    ('doctordekho', 'directory', 'Google Play',             NULL,                                     'not-listed'),
    ('doctordekho', 'directory', 'Crunchbase',              NULL,                                     'not-listed'),
    ('doctordekho', 'directory', 'Product Hunt',            NULL,                                     'not-listed')
) AS s (Site, Kind, Name, Url, Status)
ON t.Site = s.Site AND t.Name = s.Name
WHEN NOT MATCHED THEN
    INSERT (SourceId, Site, Kind, Name, Url, Status, UpdatedBy) VALUES (NEWID(), s.Site, s.Kind, s.Name, s.Url, s.Status, 'Script 67');
PRINT CONCAT('Sources added: ', @@ROWCOUNT);
GO

PRINT '67 Site facts: done.';
GO
