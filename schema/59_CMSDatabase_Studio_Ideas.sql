-- =============================================================================
-- 59 · Brand Studio ideas (Marketing → Brand Studio, for NexEagle's Content Playbook)
--
--   BrandQuestions   gains Kind (question: found in searches and enquiries, as before; idea: a planned post added by
--                    hand or by Claude), Pillar, SeriesId, Voice and WeekStart (the same values as the Content
--                    Planner), and ContentId, the Content Planner piece made from it ("Send to Content Planner").
--   BrandPieces      takes four more channels: x, wachannel, ytvideo and reel. Channel has no CHECK, so nothing
--                    changes there; ExtraJson keeps YouTube tags and the Reel caption.
--
-- No new permission. Needs script 58 (ContentSeries). Safe to run more than once. Run BEFORE deploying the CMS API.
-- =============================================================================

USE CMSDatabase;
GO

SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

IF COL_LENGTH('dbo.BrandQuestions', 'Kind') IS NULL
    ALTER TABLE dbo.BrandQuestions ADD
        Kind       NVARCHAR(10)     NOT NULL CONSTRAINT DF_BrandQuestions_Kind DEFAULT ('question')
                                    CONSTRAINT CK_BrandQuestions_Kind CHECK (Kind IN ('question', 'idea')),
        Pillar     NVARCHAR(20)     NULL CONSTRAINT CK_BrandQuestions_Pillar CHECK (Pillar IN ('proof', 'vita', 'doctors', 'patients', 'founder', 'data')),
        SeriesId   UNIQUEIDENTIFIER NULL CONSTRAINT FK_BrandQuestions_Series REFERENCES dbo.ContentSeries(SeriesId) ON DELETE SET NULL,
        Voice      NVARCHAR(20)     NULL CONSTRAINT CK_BrandQuestions_Voice CHECK (Voice IN ('founder', 'nexeagle', 'doctordekho')),
        WeekStart  DATE             NULL,
        ContentId  UNIQUEIDENTIFIER NULL CONSTRAINT FK_BrandQuestions_Content REFERENCES dbo.KeywordContent(ContentId) ON DELETE SET NULL;
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_BrandQuestions_Kind')
    CREATE INDEX IX_BrandQuestions_Kind ON dbo.BrandQuestions (Brand, Kind, Status);
GO

PRINT '59 Brand Studio ideas: done.';
GO
