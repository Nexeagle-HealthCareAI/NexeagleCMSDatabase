-- =============================================================================
-- 53 · Doctors found on Google: a call list for adding doctors to Doctor Dekho
--
--   GooglePlaceLeads  one row per Google Maps place found by searching each speciality in each town (Purnia,
--                     Kishanganj, Katihar first). Only Google's place ID is kept, as Google's terms allow; the name,
--                     address, phone and hours are read from Google each time the list is opened and never stored.
--                     The rest is the team's own: the town and speciality searched, whether the place has been
--                     called and what came of it, and a note. Details the clinic confirms on the phone go into
--                     Add a doctor, never copied from Google.
-- Uses website.view to see and website.edit to search and record. Needs Google:PlacesApiKey in the API settings.
-- Safe to run more than once. Run BEFORE deploying the CMS API.
-- =============================================================================

USE CMSDatabase;
GO

-- sqlcmd starts with QUOTED_IDENTIFIER OFF; filtered indexes and computed columns need it ON.
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

IF OBJECT_ID('dbo.GooglePlaceLeads', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.GooglePlaceLeads (
        PlaceId        NVARCHAR(300)  NOT NULL CONSTRAINT PK_GooglePlaceLeads PRIMARY KEY,
        Town           NVARCHAR(60)   NOT NULL,
        Speciality     NVARCHAR(60)   NOT NULL,     -- the search that found it first, e.g. "Gynaecologist"
        Status         NVARCHAR(20)   NOT NULL CONSTRAINT DF_GooglePlaceLeads_Status DEFAULT ('ToCall'),
                                                    -- ToCall / NoAnswer / CallBack / Added / Declined / NotADoctor / Closed
        Note           NVARCHAR(500)  NULL,
        DoctorsAdded   INT            NOT NULL CONSTRAINT DF_GooglePlaceLeads_DoctorsAdded DEFAULT (0),
        UpdatedByName  NVARCHAR(200)  NULL,
        ViaClaude      BIT            NOT NULL CONSTRAINT DF_GooglePlaceLeads_ViaClaude DEFAULT (0),
        UpdatedAt      DATETIME2(0)   NULL,
        FoundAt        DATETIME2(0)   NOT NULL,
        CONSTRAINT CK_GooglePlaceLeads_Status CHECK (Status IN ('ToCall', 'NoAnswer', 'CallBack', 'Added', 'Declined', 'NotADoctor', 'Closed'))
    );
    CREATE INDEX IX_GooglePlaceLeads_Town ON dbo.GooglePlaceLeads (Town, Status);
END
GO

PRINT '53_CMSDatabase_Google_Doctor_Leads: ready';
GO
