-- Rollback of 62_CMSDatabase_Video_Engine.sql. The files in object storage (videos/, social/media/videos/) are not
-- removed; delete them in the storage console if they are no longer wanted.
USE CMSDatabase;
GO
IF OBJECT_ID('dbo.VideoWorkerBeat', 'U') IS NOT NULL DROP TABLE dbo.VideoWorkerBeat;
GO
IF OBJECT_ID('dbo.VideoAssets', 'U') IS NOT NULL DROP TABLE dbo.VideoAssets;
GO
IF OBJECT_ID('dbo.Videos', 'U') IS NOT NULL DROP TABLE dbo.Videos;
GO
