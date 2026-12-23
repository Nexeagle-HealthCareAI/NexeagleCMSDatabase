-- Rollback of 59_CMSDatabase_Studio_Ideas.sql: ideas become questions again; posts on the four new channels stay as rows.
USE CMSDatabase;
GO
IF EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_BrandQuestions_Kind') DROP INDEX IX_BrandQuestions_Kind ON dbo.BrandQuestions;
GO
IF COL_LENGTH('dbo.BrandQuestions', 'Kind') IS NOT NULL
BEGIN
    ALTER TABLE dbo.BrandQuestions DROP CONSTRAINT FK_BrandQuestions_Content, FK_BrandQuestions_Series, CK_BrandQuestions_Voice,
        CK_BrandQuestions_Pillar, CK_BrandQuestions_Kind, DF_BrandQuestions_Kind;
    ALTER TABLE dbo.BrandQuestions DROP COLUMN Kind, Pillar, SeriesId, Voice, WeekStart, ContentId;
END
GO
