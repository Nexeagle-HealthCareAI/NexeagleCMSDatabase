-- =============================================================================
-- 52 · Manage Website → Doctors: the doctor's listings on other sites (Google Maps, JustDial, Practo, Bing, Lybrate)
--
--   DoctorPresence gets the clinic name, address, PIN code and clinic phone the Doctor Dekho page shows (from the
--   site's /api/seo/doctors), so they can be compared with other listings.
--   DoctorListings  one row per doctor and site: the listing's address, what it shows (name, phone, address) as a
--                   person or Claude saw it, whether it is listed at all, and what disagrees with Doctor Dekho.
--                   Nothing is read from those sites automatically: their terms do not allow it.
-- Uses website.view to see and website.edit to record. Safe to run more than once. Run BEFORE deploying the CMS API.
-- =============================================================================

USE CMSDatabase;
GO

-- sqlcmd starts with QUOTED_IDENTIFIER OFF; filtered indexes and computed columns need it ON.
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

IF COL_LENGTH('dbo.DoctorPresence', 'Clinic') IS NULL
    ALTER TABLE dbo.DoctorPresence ADD Clinic NVARCHAR(200) NULL, Address NVARCHAR(400) NULL, Pincode NVARCHAR(10) NULL, Phone NVARCHAR(30) NULL;
GO

IF OBJECT_ID('dbo.DoctorListings', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.DoctorListings (
        DoctorKey    NVARCHAR(80)   NOT NULL,
        Directory    NVARCHAR(20)   NOT NULL,     -- google / justdial / practo / bing / lybrate
        Status       NVARCHAR(20)   NOT NULL,     -- Listed / NotListed
        Url          NVARCHAR(500)  NULL,
        FoundName    NVARCHAR(200)  NULL,
        FoundPhone   NVARCHAR(60)   NULL,
        FoundAddress NVARCHAR(400)  NULL,
        Problems     NVARCHAR(500)  NULL,         -- what disagrees with Doctor Dekho, one per line
        Note         NVARCHAR(500)  NULL,
        CheckedBy    NVARCHAR(200)  NOT NULL,
        ViaClaude    BIT            NOT NULL CONSTRAINT DF_DoctorListings_ViaClaude DEFAULT (0),
        CheckedAt    DATETIME2(0)   NOT NULL,
        CONSTRAINT PK_DoctorListings PRIMARY KEY (DoctorKey, Directory)
    );
END
GO

PRINT '52_CMSDatabase_Doctor_Listings: ready';
GO
