-- =============================================================================
-- 46 · Marketing → Brand Studio
--
-- What people ask, answered once and written for each channel:
--   BrandQuestions  the Question Bank for each brand (doctordekho, nexeagle): questions found in the searches
--                   Keywords collects (with demand), how often WhatsApp and Facebook & Instagram enquiries asked
--                   about the same thing (a count only: no message text is copied), and questions added by hand.
--   BrandAnswers    one answer per question: written (by a person, or by Claude through the connector as a draft),
--                   sent for review, approved. Doctor Dekho health answers need brand.health (a doctor or a Health
--                   Wiki editor); other answers need brand.approve.
--   BrandPieces     the answer written for each channel: Facebook, Instagram (sent to Social → Compose), Google
--                   Business Profile (posted through Google), Reddit, Quora, LinkedIn, Substack, YouTube script and
--                   Google Ads text (copied and posted by hand, the link pasted back).
-- Nothing is posted before its answer is approved. Safe to run more than once.
-- =============================================================================

USE CMSDatabase;
GO

-- sqlcmd starts with QUOTED_IDENTIFIER OFF; filtered indexes and computed columns need it ON.
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

IF OBJECT_ID('dbo.BrandQuestions', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.BrandQuestions (
        QuestionId     UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_BrandQuestions PRIMARY KEY,
        Brand          NVARCHAR(30)     NOT NULL,
        Question       NVARCHAR(300)    NOT NULL,
        Normalized     NVARCHAR(300)    NOT NULL,
        Language       NVARCHAR(10)     NOT NULL CONSTRAINT DF_BrandQuestions_Language DEFAULT ('en'),
        IsHealth       BIT              NOT NULL CONSTRAINT DF_BrandQuestions_IsHealth DEFAULT (0),
        TopicId        UNIQUEIDENTIFIER NULL,
        KeywordId      UNIQUEIDENTIFIER NULL,
        Sources        NVARCHAR(100)    NOT NULL CONSTRAINT DF_BrandQuestions_Sources DEFAULT (''),   -- searches,enquiries,manual
        Searches       BIGINT           NULL,     -- monthly searches (Keyword Planner) or Search Console impressions a month
        Asked          INT              NOT NULL CONSTRAINT DF_BrandQuestions_Asked DEFAULT (0),     -- enquiries in 30 days about the same thing
        Score          INT              NOT NULL CONSTRAINT DF_BrandQuestions_Score DEFAULT (0),
        LinkPath       NVARCHAR(400)    NULL,     -- the page answers link to
        Status         NVARCHAR(20)     NOT NULL CONSTRAINT DF_BrandQuestions_Status DEFAULT ('New'),   -- New / Writing / Review / Approved / Done / Skipped
        SkipReason     NVARCHAR(200)    NULL,
        AddedByName    NVARCHAR(200)    NULL,
        CreatedAt      DATETIME2(3)     NOT NULL,
        UpdatedAt      DATETIME2(3)     NOT NULL,
        CONSTRAINT CK_BrandQuestions_Status CHECK (Status IN ('New', 'Writing', 'Review', 'Approved', 'Done', 'Skipped'))
    );
    CREATE UNIQUE INDEX UX_BrandQuestions_Normalized ON dbo.BrandQuestions (Brand, Normalized);
    CREATE INDEX IX_BrandQuestions_Status ON dbo.BrandQuestions (Brand, Status, Score DESC);
    PRINT 'Created table: BrandQuestions';
END
GO

IF OBJECT_ID('dbo.BrandAnswers', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.BrandAnswers (
        AnswerId         UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_BrandAnswers PRIMARY KEY,
        QuestionId       UNIQUEIDENTIFIER NOT NULL CONSTRAINT FK_BrandAnswers_Question REFERENCES dbo.BrandQuestions(QuestionId) ON DELETE CASCADE,
        Body             NVARCHAR(4000)   NOT NULL,
        SourcesText      NVARCHAR(1000)   NULL,   -- where the facts come from (health answers)
        Status           NVARCHAR(20)     NOT NULL CONSTRAINT DF_BrandAnswers_Status DEFAULT ('Draft'),   -- Draft / Review / Approved / SentBack
        WrittenByUserId  UNIQUEIDENTIFIER NULL,
        WrittenByName    NVARCHAR(200)    NULL,
        ReviewNote       NVARCHAR(1000)   NULL,
        ApprovedByUserId UNIQUEIDENTIFIER NULL,
        ApprovedByName   NVARCHAR(200)    NULL,
        ApprovedAt       DATETIME2(3)     NULL,
        CreatedAt        DATETIME2(3)     NOT NULL,
        UpdatedAt        DATETIME2(3)     NOT NULL,
        CONSTRAINT CK_BrandAnswers_Status CHECK (Status IN ('Draft', 'Review', 'Approved', 'SentBack'))
    );
    CREATE UNIQUE INDEX UX_BrandAnswers_Question ON dbo.BrandAnswers (QuestionId);
    PRINT 'Created table: BrandAnswers';
END
GO

IF OBJECT_ID('dbo.BrandPieces', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.BrandPieces (
        PieceId        UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_BrandPieces PRIMARY KEY,
        QuestionId     UNIQUEIDENTIFIER NOT NULL CONSTRAINT FK_BrandPieces_Question REFERENCES dbo.BrandQuestions(QuestionId) ON DELETE CASCADE,
        Channel        NVARCHAR(20)     NOT NULL,   -- facebook / instagram / gbp / reddit / quora / linkedin / substack / youtube / googleads
        Title          NVARCHAR(300)    NULL,
        Body           NVARCHAR(4000)   NOT NULL,
        ExtraJson      NVARCHAR(2000)   NULL,       -- Google Ads headlines and descriptions
        Status         NVARCHAR(20)     NOT NULL CONSTRAINT DF_BrandPieces_Status DEFAULT ('Draft'),   -- Draft / InCompose / Posted / Skipped / Failed
        SocialDraftId  UNIQUEIDENTIFIER NULL,
        ExternalId     NVARCHAR(300)    NULL,       -- Google's post name
        PostedUrl      NVARCHAR(500)    NULL,
        PostedAt       DATETIME2(3)     NULL,
        PostedByName   NVARCHAR(200)    NULL,
        Error          NVARCHAR(500)    NULL,
        WrittenByName  NVARCHAR(200)    NULL,
        CreatedAt      DATETIME2(3)     NOT NULL,
        UpdatedAt      DATETIME2(3)     NOT NULL,
        CONSTRAINT CK_BrandPieces_Status CHECK (Status IN ('Draft', 'InCompose', 'Posted', 'Skipped', 'Failed'))
    );
    CREATE UNIQUE INDEX UX_BrandPieces_Channel ON dbo.BrandPieces (QuestionId, Channel);
    PRINT 'Created table: BrandPieces';
END
GO

MERGE dbo.CmsPermissions AS target
USING (VALUES
    ('brand.view',    'brand', 'view',    'See Brand Studio: the Question Bank, answers and channel posts', 170),
    ('brand.write',   'brand', 'write',   'Write answers and channel posts, and send them for review',     171),
    ('brand.approve', 'brand', 'approve', 'Approve NexEagle and general answers, and post them',            172),
    ('brand.health',  'brand', 'health',  'Approve Doctor Dekho health answers (doctors and Health Wiki editors)', 173)
) AS source ([Key], PageKey, Action, DisplayName, SortOrder)
ON target.[Key] = source.[Key]
WHEN NOT MATCHED THEN
    INSERT (PermissionId, [Key], PageKey, Action, DisplayName, Category, SortOrder)
    VALUES (NEWID(), source.[Key], source.PageKey, source.Action, source.DisplayName, 'Marketing', source.SortOrder)
WHEN MATCHED THEN
    UPDATE SET DisplayName = source.DisplayName, Category = 'Marketing', SortOrder = source.SortOrder;
GO

-- Doctors and Health Wiki editors are given brand.health one by one (Users → permissions); Administrators have it.
DECLARE @Grants TABLE (RoleId UNIQUEIDENTIFIER, [Key] NVARCHAR(100));
INSERT @Grants VALUES
    ('B0000001-0000-0000-0000-000000000001', 'brand.view'),      -- Administrator
    ('B0000001-0000-0000-0000-000000000001', 'brand.write'),
    ('B0000001-0000-0000-0000-000000000001', 'brand.approve'),
    ('B0000001-0000-0000-0000-000000000001', 'brand.health'),
    ('B0000001-0000-0000-0000-000000000004', 'brand.view'),      -- Manager
    ('B0000001-0000-0000-0000-000000000004', 'brand.write'),
    ('B0000001-0000-0000-0000-000000000004', 'brand.approve'),
    ('B0000001-0000-0000-0000-000000000007', 'brand.view'),      -- Marketing team
    ('B0000001-0000-0000-0000-000000000007', 'brand.write');

INSERT INTO dbo.CmsRolePermissions (RoleId, PermissionId)
SELECT DISTINCT g.RoleId, p.PermissionId
FROM @Grants g
JOIN dbo.CmsPermissions p ON p.[Key] = g.[Key]
JOIN dbo.CmsRoles r ON r.RoleId = g.RoleId
WHERE NOT EXISTS (SELECT 1 FROM dbo.CmsRolePermissions rp WHERE rp.RoleId = g.RoleId AND rp.PermissionId = p.PermissionId);
PRINT CONCAT('Brand Studio grants added: ', @@ROWCOUNT);
GO
