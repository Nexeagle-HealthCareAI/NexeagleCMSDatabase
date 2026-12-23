-- =============================================================================
-- Rollback of 58_CMSDatabase_Content_Planner.sql
-- Removes the Content Planner tables and the new KeywordContent columns. Platforms, times, slots, series and week
-- themes are lost; the pieces stay in the content plan without their pillar, series, voice, week and main text.
-- =============================================================================

USE CMSDatabase;
GO

IF OBJECT_ID('dbo.ContentChannels', 'U') IS NOT NULL DROP TABLE dbo.ContentChannels;
IF OBJECT_ID('dbo.ContentSlots', 'U') IS NOT NULL DROP TABLE dbo.ContentSlots;
IF OBJECT_ID('dbo.ContentWeeks', 'U') IS NOT NULL DROP TABLE dbo.ContentWeeks;
GO

IF EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_KeywordContent_WeekStart') DROP INDEX IX_KeywordContent_WeekStart ON dbo.KeywordContent;
IF OBJECT_ID('dbo.FK_KeywordContent_Series', 'F') IS NOT NULL ALTER TABLE dbo.KeywordContent DROP CONSTRAINT FK_KeywordContent_Series;
IF OBJECT_ID('dbo.CK_KeywordContent_Pillar', 'C') IS NOT NULL ALTER TABLE dbo.KeywordContent DROP CONSTRAINT CK_KeywordContent_Pillar;
IF OBJECT_ID('dbo.CK_KeywordContent_Voice', 'C') IS NOT NULL ALTER TABLE dbo.KeywordContent DROP CONSTRAINT CK_KeywordContent_Voice;
GO

IF COL_LENGTH('dbo.KeywordContent', 'Pillar') IS NOT NULL
    ALTER TABLE dbo.KeywordContent DROP COLUMN Pillar, SeriesId, Voice, WeekStart, MainText, RecordingNote;
GO

IF OBJECT_ID('dbo.ContentSeries', 'U') IS NOT NULL DROP TABLE dbo.ContentSeries;
GO
