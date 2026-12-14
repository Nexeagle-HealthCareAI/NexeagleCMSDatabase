-- Rollback for 52_CMSDatabase_Doctor_Listings.sql. Run only after the API that uses it has been rolled back.
USE CMSDatabase;
GO

-- sqlcmd starts with QUOTED_IDENTIFIER OFF; filtered indexes and computed columns need it ON.
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO
IF OBJECT_ID('dbo.DoctorListings', 'U') IS NOT NULL DROP TABLE dbo.DoctorListings;
IF COL_LENGTH('dbo.DoctorPresence', 'Clinic') IS NOT NULL ALTER TABLE dbo.DoctorPresence DROP COLUMN Clinic, Address, Pincode, Phone;
GO
