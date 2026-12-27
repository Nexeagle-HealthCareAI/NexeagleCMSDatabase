-- =============================================================================
-- 72 · Doctor records quality and call lists (MARKETING-11)
--
--   DoctorRecordAreas   the places the team calls: each with its usual spellings, the towns inside it, the PIN code
--                       starts that belong to it, and who calls there. Seeded with Purnia, Kishanganj, Katihar, Araria,
--                       Madhepura, Uttar Dinajpur, Malda and the rest of West Bengal; the team corrects them in
--                       Doctor records → Quality.
--   DoctorRecordCalls   each call made from a call list: the row, who called, what happened, a note.
--   DoctorRecordPairs   two rows a person said are different people, so the check stops showing them as duplicates.
-- Nothing is taken from Google, JustDial, Practo or any other directory: only what a clinic confirms on a call.
-- Safe to run more than once. Run BEFORE deploying the CMS API.
-- =============================================================================

USE CMSDatabase;
GO

SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

IF OBJECT_ID('dbo.DoctorRecordAreas', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.DoctorRecordAreas (
        AreaId       UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_DoctorRecordAreas PRIMARY KEY,
        Name         NVARCHAR(80)     NOT NULL,   -- as the sheet should spell it
        State        NVARCHAR(40)     NOT NULL,   -- Bihar or West Bengal
        Spellings    NVARCHAR(400)    NULL,       -- other ways the name is written, comma separated
        Places       NVARCHAR(800)    NULL,       -- towns inside the area, comma separated
        PinPrefixes  NVARCHAR(200)    NOT NULL,   -- starts of the area's PIN codes, comma separated (e.g. 8543,8542)
        IsRestOfState BIT             NOT NULL CONSTRAINT DF_DoctorRecordAreas_Rest DEFAULT 0,   -- every other town in the state
        CallerUserId UNIQUEIDENTIFIER NULL,
        SortOrder    INT              NOT NULL,
        UpdatedByName NVARCHAR(200)   NULL,
        UpdatedAt    DATETIME2        NOT NULL
    );
    CREATE UNIQUE INDEX UX_DoctorRecordAreas_Name ON dbo.DoctorRecordAreas (Name);
END
GO

-- The usual district ranges, and the first split of towns between the callers (Tasquil, 27 Dec 2026).
DECLARE @alisha UNIQUEIDENTIFIER = (SELECT TOP 1 UserId FROM dbo.CmsUsers WHERE FullName = N'Alisha');
DECLARE @aquib  UNIQUEIDENTIFIER = (SELECT TOP 1 UserId FROM dbo.CmsUsers WHERE FullName = N'Md Aquib');
DECLARE @tasquil UNIQUEIDENTIFIER = (SELECT TOP 1 UserId FROM dbo.CmsUsers WHERE FullName = N'Md Tasquil Noori');
DECLARE @seed TABLE (Name NVARCHAR(80), State NVARCHAR(40), Spellings NVARCHAR(400), Places NVARCHAR(800), Pins NVARCHAR(200), Rest BIT, Caller UNIQUEIDENTIFIER, Sort INT);
INSERT INTO @seed VALUES
 (N'Purnia',         N'Bihar',       N'Purnea, Purniya, Poornia, Purnea City', N'Banmankhi, Dhamdaha, Kasba, Baisi, Amour, Rupauli, Bhawanipur, Jalalgarh, Krityanand Nagar', N'8542,8543', 0, @alisha, 1),
 (N'Kishanganj',     N'Bihar',       N'Kisanganj, Kishangunj, Kishangan', N'Bahadurganj, Thakurganj, Kochadhaman, Pothia, Dighalbank, Terhagachh', N'8551', 0, @tasquil, 2),
 (N'Katihar',        N'Bihar',       N'Katiahar, Kathihar', N'Barsoi, Manihari, Kadwa, Azamnagar, Balrampur, Korha, Pranpur', N'8541,8543', 0, @alisha, 3),
 (N'Araria',         N'Bihar',       N'Ararya, Arariya', N'Forbesganj, Farbisganj, Jokihat, Raniganj, Narpatganj, Bhargama, Palasi, Sikti', N'8543', 0, @aquib, 4),
 (N'Madhepura',      N'Bihar',       N'Madhepur, Madhipura', N'Murliganj, Singheshwar, Uda Kishunganj, Bihariganj, Alamnagar, Gwalpara', N'8521,8522', 0, @alisha, 5),
 (N'Uttar Dinajpur', N'West Bengal', N'North Dinajpur, Uttar Dinajpore', N'Raiganj, Islampur, Dalkhola, Kaliaganj, Chopra, Goalpokhar, Karandighi, Itahar, Hemtabad', N'733', 0, @tasquil, 6),
 (N'Malda',          N'West Bengal', N'Maldah, English Bazar, Englishbazar, Old Malda', N'Chanchal, Harishchandrapur, Gazole, Manikchak, Kaliachak, Ratua, Habibpur', N'732', 0, @aquib, 7),
 (N'West Bengal (other towns)', N'West Bengal', NULL, NULL, N'70,71,72,73,74', 1, @aquib, 8);
INSERT INTO dbo.DoctorRecordAreas (AreaId, Name, State, Spellings, Places, PinPrefixes, IsRestOfState, CallerUserId, SortOrder, UpdatedByName, UpdatedAt)
SELECT NEWID(), s.Name, s.State, s.Spellings, s.Places, s.Pins, s.Rest, s.Caller, s.Sort, N'CMS (script 72)', SYSUTCDATETIME()
FROM @seed s WHERE NOT EXISTS (SELECT 1 FROM dbo.DoctorRecordAreas a WHERE a.Name = s.Name);
GO

IF OBJECT_ID('dbo.DoctorRecordCalls', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.DoctorRecordCalls (
        CallId     UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_DoctorRecordCalls PRIMARY KEY,
        RowKey     NVARCHAR(120)    NOT NULL,   -- the sheet's row id: rec:{guid} or dd:{doctorKey}
        Outcome    NVARCHAR(20)     NOT NULL CONSTRAINT CK_DoctorRecordCalls_Outcome
                       CHECK (Outcome IN (N'confirmed', N'not-reached', N'wrong-number', N'not-interested')),
        Note       NVARCHAR(1000)   NULL,
        ByUserId   UNIQUEIDENTIFIER NULL,
        ByName     NVARCHAR(200)    NOT NULL,
        At         DATETIME2        NOT NULL
    );
    CREATE INDEX IX_DoctorRecordCalls_Row ON dbo.DoctorRecordCalls (RowKey, At);
END
GO

IF OBJECT_ID('dbo.DoctorRecordPairs', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.DoctorRecordPairs (
        KeyA     NVARCHAR(120)  NOT NULL,   -- the smaller row id of the two
        KeyB     NVARCHAR(120)  NOT NULL,
        ByName   NVARCHAR(200)  NOT NULL,
        At       DATETIME2      NOT NULL,
        CONSTRAINT PK_DoctorRecordPairs PRIMARY KEY (KeyA, KeyB)
    );
END
GO

PRINT '72: Doctor records quality ready (areas seeded, call log, pairs).';
GO
