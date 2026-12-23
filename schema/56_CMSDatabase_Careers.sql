-- =============================================================================
-- 56 · Careers on nexeagle.com: jobs and internships, applications and the team's notes
--      (Marketing → Manage Website → nexeagle.com → Careers and Applications)
--
--   CareerJobs               a job or internship. Status Draft (not on the site), Open (on nexeagle.com/careers and
--                            taking applications) or Closed (off the site; its applications stay). AsksJson says what
--                            applicants send for this job: Resume, Letter, Links, Education and Notice, each Required,
--                            Optional or Off. QuestionsJson holds extra questions for this job only.
--   CareerApplications       one application from the site's form. The résumé and an uploaded letter are kept in the
--                            CMS file store (MinIO); only their keys, names, types and sizes are here. JobId is NULL for
--                            a general application. Stage: New, Shortlisted, Interview, Offer, Hired or NotAFit.
--                            Applications are removed 12 months after their job closes (the privacy policy says so).
--   CareerApplicationNotes   notes only the team sees.
--   Permission careers.applications: open applications (personal data). Jobs use website.edit (write) and
--   website.publish (open or close on the site).
-- The two roles nexeagle.com showed before this script are added as open jobs, so the site does not change.
-- Safe to run more than once. Run BEFORE deploying the CMS API.
-- =============================================================================

USE CMSDatabase;
GO

-- sqlcmd starts with QUOTED_IDENTIFIER OFF; filtered indexes and computed columns need it ON.
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

IF OBJECT_ID('dbo.CareerJobs', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.CareerJobs (
        JobId            UNIQUEIDENTIFIER NOT NULL CONSTRAINT DF_CareerJobs_Id DEFAULT (NEWID()),
        Slug             NVARCHAR(100)    NOT NULL,
        Title            NVARCHAR(150)    NOT NULL,
        Team             NVARCHAR(60)     NULL,
        JobType          NVARCHAR(20)     NOT NULL CONSTRAINT DF_CareerJobs_Type DEFAULT (N'FullTime'),
        Location         NVARCHAR(120)    NULL,
        WorkMode         NVARCHAR(20)     NOT NULL CONSTRAINT DF_CareerJobs_Mode DEFAULT (N'OnSite'),
        Experience       NVARCHAR(80)     NULL,            -- "2–4 years" for a job, "6 months" for an internship
        Pay              NVARCHAR(120)    NULL,            -- shown only when filled
        StartsText       NVARCHAR(120)    NULL,
        Summary          NVARCHAR(400)    NOT NULL,
        Duties           NVARCHAR(MAX)    NULL,            -- one point per line
        Requirements     NVARCHAR(MAX)    NULL,            -- one point per line
        NiceToHave       NVARCHAR(MAX)    NULL,            -- one point per line
        Skills           NVARCHAR(400)    NULL,            -- comma-separated tags
        ClosesOn         DATE             NULL,
        Status           NVARCHAR(10)     NOT NULL CONSTRAINT DF_CareerJobs_Status DEFAULT (N'Draft'),
        AsksJson         NVARCHAR(400)    NULL,
        QuestionsJson    NVARCHAR(2000)   NULL,
        NotifyEmails     NVARCHAR(400)    NULL,
        SortOrder        INT              NOT NULL CONSTRAINT DF_CareerJobs_Sort DEFAULT (0),
        PublishedAt      DATETIME2(0)     NULL,
        ClosedAt         DATETIME2(0)     NULL,
        CreatedByName    NVARCHAR(200)    NOT NULL,
        CreatedAt        DATETIME2(0)     NOT NULL,
        UpdatedByName    NVARCHAR(200)    NOT NULL,
        UpdatedAt        DATETIME2(0)     NOT NULL,
        CONSTRAINT PK_CareerJobs PRIMARY KEY (JobId),
        CONSTRAINT UQ_CareerJobs_Slug UNIQUE (Slug),
        CONSTRAINT CK_CareerJobs_Type CHECK (JobType IN (N'FullTime', N'PartTime', N'Internship', N'Contract')),
        CONSTRAINT CK_CareerJobs_Mode CHECK (WorkMode IN (N'OnSite', N'Hybrid', N'Remote')),
        CONSTRAINT CK_CareerJobs_Status CHECK (Status IN (N'Draft', N'Open', N'Closed'))
    );
END
GO

IF OBJECT_ID('dbo.CareerApplications', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.CareerApplications (
        ApplicationId    UNIQUEIDENTIFIER NOT NULL CONSTRAINT DF_CareerApplications_Id DEFAULT (NEWID()),
        JobId            UNIQUEIDENTIFIER NULL,
        JobTitle         NVARCHAR(150)    NOT NULL,        -- kept as it was when they applied
        FullName         NVARCHAR(150)    NOT NULL,
        Email            NVARCHAR(200)    NOT NULL,
        Phone            NVARCHAR(30)     NOT NULL,
        City             NVARCHAR(100)    NULL,
        College          NVARCHAR(200)    NULL,
        GraduationYear   SMALLINT         NULL,
        Links            NVARCHAR(600)    NULL,            -- one per line
        NoticePeriod     NVARCHAR(100)    NULL,
        Letter           NVARCHAR(MAX)    NULL,
        LetterFileKey    NVARCHAR(300)    NULL,
        LetterFileName   NVARCHAR(200)    NULL,
        LetterFileType   NVARCHAR(100)    NULL,
        LetterFileSize   INT              NULL,
        ResumeKey        NVARCHAR(300)    NULL,
        ResumeName       NVARCHAR(200)    NULL,
        ResumeType       NVARCHAR(100)    NULL,
        ResumeSize       INT              NULL,
        AnswersJson      NVARCHAR(4000)   NULL,
        Stage            NVARCHAR(12)     NOT NULL CONSTRAINT DF_CareerApplications_Stage DEFAULT (N'New'),
        Consent          BIT              NOT NULL,
        SourcePage       NVARCHAR(300)    NULL,
        ReceivedAt       DATETIME2(0)     NOT NULL,
        SeenAt           DATETIME2(0)     NULL,
        UpdatedByName    NVARCHAR(200)    NULL,
        UpdatedAt        DATETIME2(0)     NULL,
        CONSTRAINT PK_CareerApplications PRIMARY KEY (ApplicationId),
        CONSTRAINT FK_CareerApplications_Job FOREIGN KEY (JobId) REFERENCES dbo.CareerJobs (JobId),
        CONSTRAINT CK_CareerApplications_Stage CHECK (Stage IN (N'New', N'Shortlisted', N'Interview', N'Offer', N'Hired', N'NotAFit'))
    );
    CREATE INDEX IX_CareerApplications_Job ON dbo.CareerApplications (JobId, Stage, ReceivedAt DESC);
    CREATE INDEX IX_CareerApplications_Received ON dbo.CareerApplications (ReceivedAt DESC);
END
GO

IF OBJECT_ID('dbo.CareerApplicationNotes', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.CareerApplicationNotes (
        NoteId           UNIQUEIDENTIFIER NOT NULL CONSTRAINT DF_CareerApplicationNotes_Id DEFAULT (NEWID()),
        ApplicationId    UNIQUEIDENTIFIER NOT NULL,
        Body             NVARCHAR(2000)   NOT NULL,
        ByName           NVARCHAR(200)    NOT NULL,
        CreatedAt        DATETIME2(0)     NOT NULL,
        CONSTRAINT PK_CareerApplicationNotes PRIMARY KEY (NoteId),
        CONSTRAINT FK_CareerApplicationNotes_App FOREIGN KEY (ApplicationId) REFERENCES dbo.CareerApplications (ApplicationId) ON DELETE CASCADE
    );
    CREATE INDEX IX_CareerApplicationNotes_App ON dbo.CareerApplicationNotes (ApplicationId, CreatedAt);
END
GO

-- ── The roles nexeagle.com showed before (app/careers/careers-client.tsx), as open jobs ─────────────────────────

IF NOT EXISTS (SELECT 1 FROM dbo.CareerJobs WHERE Slug = N'ai-engineer')
    INSERT dbo.CareerJobs (Slug, Title, Team, JobType, Location, WorkMode, Experience, Summary, Requirements, Skills, Status, AsksJson, SortOrder, PublishedAt, CreatedByName, CreatedAt, UpdatedByName, UpdatedAt)
    VALUES (N'ai-engineer', N'AI Engineer', N'Engineering', N'FullTime', N'Kolkata or remote', N'Hybrid', N'2–4 years',
        N'Build Vita, our AI agents: the scribe that drafts notes and prescriptions, workflow automation in 1HMS, and the models behind 1Rad''s report drafts.',
        N'Strong Python and experience with deep learning frameworks' + NCHAR(10) +
        N'Hands-on work with large language models, prompting and retrieval (RAG)' + NCHAR(10) +
        N'Experience deploying ML models to secure production cloud environments' + NCHAR(10) +
        N'Interest in healthcare IT standards is a big plus',
        N'Python, NLP, LLMs, RAG, Vector databases', N'Open',
        N'{"resume":"Required","letter":"Optional","links":"Optional","education":"Off","notice":"Optional"}', 10,
        SYSUTCDATETIME(), N'Script 56', SYSUTCDATETIME(), N'Script 56', SYSUTCDATETIME());
GO

IF NOT EXISTS (SELECT 1 FROM dbo.CareerJobs WHERE Slug = N'digital-marketing-specialist')
    INSERT dbo.CareerJobs (Slug, Title, Team, JobType, Location, WorkMode, Experience, Summary, Requirements, Skills, Status, AsksJson, SortOrder, PublishedAt, CreatedByName, CreatedAt, UpdatedByName, UpdatedAt)
    VALUES (N'digital-marketing-specialist', N'Digital Marketing Specialist', N'Growth', N'FullTime', N'Kolkata or remote', N'Hybrid', N'1–3 years',
        N'Help hospitals, nursing homes and diagnostic centres across India discover NexEagle, through search, content, LinkedIn and campaigns.',
        N'Experience in B2B SaaS growth, lead generation and performance marketing' + NCHAR(10) +
        N'Clear writing that doctors and hospital owners want to read' + NCHAR(10) +
        N'Comfortable with SEO tools, Google Analytics, LinkedIn and email campaigns' + NCHAR(10) +
        N'Understanding of healthtech in India is a strong plus',
        N'SEO, B2B growth, Content, Performance ads, Analytics', N'Open',
        N'{"resume":"Required","letter":"Optional","links":"Optional","education":"Off","notice":"Optional"}', 20,
        SYSUTCDATETIME(), N'Script 56', SYSUTCDATETIME(), N'Script 56', SYSUTCDATETIME());
GO

-- ── Permission ──────────────────────────────────────────────────────────────

MERGE dbo.CmsPermissions AS target
USING (VALUES
    ('careers.applications', 'careers', 'applications', 'See job and internship applications (names, contact details, résumés)', 153)
) AS source ([Key], PageKey, Action, DisplayName, SortOrder)
ON target.[Key] = source.[Key]
WHEN NOT MATCHED THEN
    INSERT (PermissionId, [Key], PageKey, Action, DisplayName, Category, SortOrder)
    VALUES (NEWID(), source.[Key], source.PageKey, source.Action, source.DisplayName, 'Website', source.SortOrder)
WHEN MATCHED THEN
    UPDATE SET DisplayName = source.DisplayName, Category = 'Website', SortOrder = source.SortOrder;
PRINT CONCAT('Careers permission added or updated: ', @@ROWCOUNT);
GO

-- Administrators only; give it to other roles in CMS → Users → Roles.
INSERT INTO dbo.CmsRolePermissions (RoleId, PermissionId)
SELECT r.RoleId, p.PermissionId
FROM dbo.CmsRoles r
JOIN dbo.CmsPermissions p ON p.[Key] = 'careers.applications'
WHERE r.RoleId = 'B0000001-0000-0000-0000-000000000001'
  AND NOT EXISTS (SELECT 1 FROM dbo.CmsRolePermissions rp WHERE rp.RoleId = r.RoleId AND rp.PermissionId = p.PermissionId);
PRINT CONCAT('Careers grants added: ', @@ROWCOUNT);
GO

PRINT '56_CMSDatabase_Careers: ready';
GO
