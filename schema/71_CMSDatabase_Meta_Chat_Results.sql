-- =============================================================================
-- 71 · Results back to Meta for ads that open a Messenger or Instagram chat (MARKETING-36, after script 70)
--
--   MetaResultSettings.ChatsOn           whether hospital and doctor leads from Messenger and Instagram chats are sent
--   MetaResultSettings.ChatDatasetsJson  the dataset of each Facebook Page and Instagram account, found from Meta
--                                        (e.g. {"page:1234":"5678","ig:1789":"9012"})
-- Off until it is switched on in Leads → Channels. Safe to run more than once. Run BEFORE deploying the CMS API.
-- =============================================================================

USE CMSDatabase;
GO

IF COL_LENGTH('dbo.MetaResultSettings', 'ChatsOn') IS NULL
    ALTER TABLE dbo.MetaResultSettings ADD
        ChatsOn          BIT            NOT NULL CONSTRAINT DF_MetaResultSettings_Chats DEFAULT 0,
        ChatDatasetsJson NVARCHAR(2000) NULL;
GO

PRINT '71: MetaResultSettings.ChatsOn and ChatDatasetsJson ready.';
GO
