-- Rollback of 61_CMSDatabase_Content_Ops.sql.
USE CMSDatabase;
GO
IF OBJECT_ID('dbo.ContentConsents', 'U') IS NOT NULL DROP TABLE dbo.ContentConsents;
GO
IF COL_LENGTH('dbo.ContentChannels', 'SocialDraftId') IS NOT NULL
BEGIN
    ALTER TABLE dbo.ContentChannels DROP COLUMN SocialDraftId, Views, Likes, Comments, Shares, Clicks, DoctorComments, ResultsAt, ResultsBy;
END
GO
