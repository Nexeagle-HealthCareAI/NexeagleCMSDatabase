-- =============================================================================
-- 55 · Doctor records: one sheet of every doctor and hospital the team knows (Doctor Dekho → Doctor records)
--
--   DoctorRecords        rows the team types in: a doctor or hospital confirmed on a call, imported from a
--                        spreadsheet, or added by hand. Name, degree, speciality, hospital or clinic, address,
--                        town, PIN, phone, status and a note. PlaceId links a row to the Google place it was
--                        called from (only Google's ID: nothing Google shows is kept). DoctorKey is set once the
--                        doctor is on Doctor Dekho.
--   DoctorPresence       gains Qualifications: the degree each Doctor Dekho page shows, from the site's feed.
-- Doctor Dekho and unclaimed doctors are not copied here: the sheet reads them from DoctorPresence.
-- Safe to run more than once. Run BEFORE deploying the CMS API.
-- =============================================================================

USE CMSDatabase;
GO

-- sqlcmd starts with QUOTED_IDENTIFIER OFF; filtered indexes and computed columns need it ON.
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

IF COL_LENGTH('dbo.DoctorPresence', 'Qualifications') IS NULL
    ALTER TABLE dbo.DoctorPresence ADD Qualifications NVARCHAR(300) NULL;
GO

IF OBJECT_ID('dbo.DoctorRecords', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.DoctorRecords (
        RecordId        UNIQUEIDENTIFIER NOT NULL CONSTRAINT DF_DoctorRecords_Id DEFAULT (NEWID()),
        Kind            NVARCHAR(20)     NOT NULL CONSTRAINT DF_DoctorRecords_Kind DEFAULT (N'Doctor'),     -- Doctor or Hospital
        Name            NVARCHAR(200)    NOT NULL,
        Qualifications  NVARCHAR(300)    NULL,
        Speciality      NVARCHAR(120)    NULL,
        Clinic          NVARCHAR(200)    NULL,
        Address         NVARCHAR(400)    NULL,
        Town            NVARCHAR(80)     NULL,
        Pincode         NVARCHAR(10)     NULL,
        Phone           NVARCHAR(30)     NULL,
        PlaceId         NVARCHAR(300)    NULL,
        Source          NVARCHAR(20)     NOT NULL CONSTRAINT DF_DoctorRecords_Source DEFAULT (N'Manual'),   -- Call, Import or Manual
        Status          NVARCHAR(20)     NOT NULL CONSTRAINT DF_DoctorRecords_Status DEFAULT (N'Confirmed'),
        DoctorKey       NVARCHAR(80)     NULL,
        Note            NVARCHAR(500)    NULL,
        ViaClaude       BIT              NOT NULL CONSTRAINT DF_DoctorRecords_Claude DEFAULT (0),
        CreatedByName   NVARCHAR(200)    NOT NULL,
        CreatedAt       DATETIME2(0)     NOT NULL,
        UpdatedByName   NVARCHAR(200)    NOT NULL,
        UpdatedAt       DATETIME2(0)     NOT NULL,
        CONSTRAINT PK_DoctorRecords PRIMARY KEY (RecordId),
        CONSTRAINT CK_DoctorRecords_Kind CHECK (Kind IN (N'Doctor', N'Hospital')),
        CONSTRAINT CK_DoctorRecords_Source CHECK (Source IN (N'Call', N'Import', N'Manual')),
        CONSTRAINT CK_DoctorRecords_Status CHECK (Status IN (N'Confirmed', N'ToCheck', N'Added', N'NotListing', N'Archived'))
    );
    CREATE INDEX IX_DoctorRecords_Town ON dbo.DoctorRecords (Town, Speciality);
END
GO

PRINT '55_CMSDatabase_Doctor_Records: ready';
GO
