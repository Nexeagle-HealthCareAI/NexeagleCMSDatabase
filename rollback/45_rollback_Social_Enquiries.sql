-- Rollback for 45_CMSDatabase_Social_Enquiries.sql. Run only after the API that uses it has been rolled back.
USE CMSDatabase;
GO

-- sqlcmd starts with QUOTED_IDENTIFIER OFF; filtered indexes and computed columns need it ON.
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

IF OBJECT_ID('dbo.SocialAutoLog', 'U') IS NOT NULL DROP TABLE dbo.SocialAutoLog;
GO

IF COL_LENGTH('dbo.WaAutoRules', 'SocialIsOn') IS NOT NULL
BEGIN
    ALTER TABLE dbo.WaAutoRules DROP CONSTRAINT DF_WaAutoRules_SocialIsOn, DF_WaAutoRules_CommentRepliesOn;
    ALTER TABLE dbo.WaAutoRules DROP COLUMN SocialIsOn, SocialOnSince, CommentRepliesOn;
END
GO

IF EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_SocialComments_AutoPending' AND object_id = OBJECT_ID('dbo.SocialComments'))
    DROP INDEX IX_SocialComments_AutoPending ON dbo.SocialComments;
IF COL_LENGTH('dbo.SocialComments', 'AutoCheckedAt') IS NOT NULL
BEGIN
    ALTER TABLE dbo.SocialComments DROP CONSTRAINT DF_SocialComments_NeedsPerson, DF_SocialComments_NeedsPersonUrgent;
    ALTER TABLE dbo.SocialComments DROP COLUMN AutoCheckedAt, NeedsPerson, NeedsPersonReason, NeedsPersonUrgent;
END
GO

IF EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_SocialMessages_AutoPending' AND object_id = OBJECT_ID('dbo.SocialMessages'))
    DROP INDEX IX_SocialMessages_AutoPending ON dbo.SocialMessages;
IF COL_LENGTH('dbo.SocialMessages', 'IsAuto') IS NOT NULL
BEGIN
    ALTER TABLE dbo.SocialMessages DROP CONSTRAINT DF_SocialMessages_IsAuto;
    ALTER TABLE dbo.SocialMessages DROP COLUMN IsAuto, AutoCheckedAt;
END
GO

IF EXISTS (SELECT 1 FROM sys.check_constraints WHERE name = 'CK_SocialContacts_Stage')
    ALTER TABLE dbo.SocialContacts DROP CONSTRAINT CK_SocialContacts_Stage;
IF COL_LENGTH('dbo.SocialContacts', 'Stage') IS NOT NULL
BEGIN
    ALTER TABLE dbo.SocialContacts DROP CONSTRAINT DF_SocialContacts_NeedsPerson, DF_SocialContacts_NeedsPersonUrgent;
    ALTER TABLE dbo.SocialContacts DROP COLUMN Stage, StageAt, NeedsPerson, NeedsPersonReason, NeedsPersonUrgent, NeedsPersonAt, FollowUpSentAt;
END
GO
