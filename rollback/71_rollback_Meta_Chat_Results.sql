-- Rollback of 71_CMSDatabase_Meta_Chat_Results.sql.
USE CMSDatabase;
GO

IF COL_LENGTH('dbo.MetaResultSettings', 'ChatsOn') IS NOT NULL
BEGIN
    ALTER TABLE dbo.MetaResultSettings DROP CONSTRAINT DF_MetaResultSettings_Chats;
    ALTER TABLE dbo.MetaResultSettings DROP COLUMN ChatsOn, ChatDatasetsJson;
END
GO
