-- =============================================================================
-- 49 · Business profile: each brand's Google "write a review" link
--
--   BrandProfiles.ReviewUrl   the link that opens Google's review box for the brand's own Business Profile. Filled
--                             from Google (Business Information API, metadata.newReviewUri) when the CMS reads the
--                             profile, or pasted by a person in Marketing → Business profile. Doctor Dekho reads it
--                             (website/public/doctordekho/review-link) to ask every patient after a visit.
-- Safe to run more than once. Run BEFORE deploying the CMS API.
-- =============================================================================

USE CMSDatabase;
GO

-- sqlcmd starts with QUOTED_IDENTIFIER OFF; filtered indexes and computed columns need it ON.
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

IF COL_LENGTH('dbo.BrandProfiles', 'ReviewUrl') IS NULL
    ALTER TABLE dbo.BrandProfiles ADD ReviewUrl NVARCHAR(500) NULL;
GO

PRINT '49_CMSDatabase_Google_Review_Link: ready';
GO
