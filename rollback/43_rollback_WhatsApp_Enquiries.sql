-- Rollback for 43_CMSDatabase_WhatsApp_Enquiries.sql: removes the auto-reply tables and the enquiry columns.
-- Run only after the API that uses them has been rolled back.
USE CMSDatabase;
GO

-- sqlcmd starts with QUOTED_IDENTIFIER OFF; filtered indexes and computed columns need it ON.
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

IF OBJECT_ID('dbo.WaAutoLog', 'U') IS NOT NULL DROP TABLE dbo.WaAutoLog;
IF OBJECT_ID('dbo.WaAutoRules', 'U') IS NOT NULL DROP TABLE dbo.WaAutoRules;
GO

IF EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_WaMessages_AutoPending' AND object_id = OBJECT_ID('dbo.WaMessages'))
    DROP INDEX IX_WaMessages_AutoPending ON dbo.WaMessages;
IF COL_LENGTH('dbo.WaMessages', 'IsAuto') IS NOT NULL
BEGIN
    ALTER TABLE dbo.WaMessages DROP CONSTRAINT DF_WaMessages_IsAuto;
    ALTER TABLE dbo.WaMessages DROP COLUMN IsAuto, AutoCheckedAt;
END
GO

IF EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_WaContacts_Enquiries' AND object_id = OBJECT_ID('dbo.WaContacts'))
    DROP INDEX IX_WaContacts_Enquiries ON dbo.WaContacts;
IF EXISTS (SELECT 1 FROM sys.check_constraints WHERE name = 'CK_WaContacts_Stage')
    ALTER TABLE dbo.WaContacts DROP CONSTRAINT CK_WaContacts_Stage;
IF COL_LENGTH('dbo.WaContacts', 'Stage') IS NOT NULL
BEGIN
    ALTER TABLE dbo.WaContacts DROP CONSTRAINT DF_WaContacts_NeedsPerson, DF_WaContacts_NeedsPersonUrgent;
    ALTER TABLE dbo.WaContacts DROP COLUMN Stage, StageAt, NeedsPerson, NeedsPersonReason, NeedsPersonUrgent, NeedsPersonAt, FollowUpSentAt;
END
GO
