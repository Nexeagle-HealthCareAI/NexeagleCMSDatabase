-- =============================================================================
-- 44 · Marketing → Business profile
--
-- The facts about each brand are written once (name, about, description, phone, email, website, address,
-- map link, opening hours, booking link) and pushed with one tap to the WhatsApp business profile, the Google
-- Business Profile and the Facebook page. Instagram's bio cannot be changed by any app: the CMS suggests one to
-- copy.
--   BrandProfiles   one row per brand (nexeagle, doctordekho)
--   BrandChannels   which brand each channel shows (the WhatsApp number, a Google account's location, a
--                   Facebook page, an Instagram account), when it was last updated from the CMS, and any error
--   GoogleAccounts  + the Business Profile location chosen for the account
-- Permissions: profiles.view, profiles.edit. Pushing to a channel also needs that channel's own setting
-- permission (whatsapp.settings, google.connect, social.connect).
-- Safe to run more than once.
-- =============================================================================

USE CMSDatabase;
GO

-- sqlcmd starts with QUOTED_IDENTIFIER OFF; filtered indexes and computed columns need it ON.
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

IF OBJECT_ID('dbo.BrandProfiles', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.BrandProfiles (
        Brand            NVARCHAR(30)     NOT NULL CONSTRAINT PK_BrandProfiles PRIMARY KEY,   -- nexeagle / doctordekho
        Name             NVARCHAR(100)    NOT NULL,
        About            NVARCHAR(139)    NULL,      -- one line; WhatsApp allows 139 characters
        Description      NVARCHAR(750)    NULL,      -- Google allows 750 characters
        Category         NVARCHAR(100)    NULL,      -- in words, e.g. "Medical software company"
        Phone            NVARCHAR(30)     NULL,
        Email            NVARCHAR(128)    NULL,
        Website          NVARCHAR(256)    NULL,
        AddressLine      NVARCHAR(200)    NULL,
        Area             NVARCHAR(100)    NULL,
        City             NVARCHAR(100)    NULL,
        State            NVARCHAR(100)    NULL,
        Pincode          NVARCHAR(10)     NULL,
        Landmark         NVARCHAR(150)    NULL,
        MapsUrl          NVARCHAR(500)    NULL,
        HoursJson        NVARCHAR(1000)   NULL,      -- [{"day":"MONDAY","open":"09:00","close":"18:00"}, ...]; a missing day is closed
        BookingUrl       NVARCHAR(500)    NULL,
        UpdatedByUserId  UNIQUEIDENTIFIER NULL CONSTRAINT FK_BrandProfiles_UpdatedBy REFERENCES dbo.CmsUsers(UserId),
        UpdatedAt        DATETIME2(3)     NOT NULL CONSTRAINT DF_BrandProfiles_UpdatedAt DEFAULT (SYSUTCDATETIME())
    );
    INSERT INTO dbo.BrandProfiles (Brand, Name, Website) VALUES
        ('nexeagle', 'NexEagle', 'https://nexeagle.com'),
        ('doctordekho', 'Doctor Dekho', 'https://doctordekho.nexeagle.com');
    PRINT 'Created table: BrandProfiles';
END
GO

IF OBJECT_ID('dbo.BrandChannels', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.BrandChannels (
        Channel        NVARCHAR(20)     NOT NULL,   -- whatsapp / google / facebook / instagram
        ChannelRef     NVARCHAR(100)    NOT NULL,   -- 'marketing' for the WhatsApp number; the Google or social account id
        Brand          NVARCHAR(30)     NOT NULL CONSTRAINT FK_BrandChannels_Brand REFERENCES dbo.BrandProfiles(Brand),
        LastAppliedAt  DATETIME2(3)     NULL,
        LastAppliedBy  NVARCHAR(200)    NULL,
        LastError      NVARCHAR(500)    NULL,
        UpdatedAt      DATETIME2(3)     NOT NULL CONSTRAINT DF_BrandChannels_UpdatedAt DEFAULT (SYSUTCDATETIME()),
        CONSTRAINT PK_BrandChannels PRIMARY KEY (Channel, ChannelRef),
        CONSTRAINT CK_BrandChannels_Channel CHECK (Channel IN ('whatsapp', 'google', 'facebook', 'instagram'))
    );
    PRINT 'Created table: BrandChannels';
END
GO

IF COL_LENGTH('dbo.GoogleAccounts', 'BusinessLocationName') IS NULL
BEGIN
    ALTER TABLE dbo.GoogleAccounts ADD
        BusinessAccountName   NVARCHAR(100) NULL,   -- accounts/123
        BusinessLocationName  NVARCHAR(100) NULL,   -- locations/456
        BusinessLocationTitle NVARCHAR(200) NULL;
    PRINT 'Added Business Profile columns to GoogleAccounts';
END
GO

MERGE dbo.CmsPermissions AS target
USING (VALUES
    ('profiles.view', 'profiles', 'view', 'See the business profiles and where they are used', 160),
    ('profiles.edit', 'profiles', 'edit', 'Edit the business profiles (name, hours, address, links)', 161)
) AS source ([Key], PageKey, Action, DisplayName, SortOrder)
ON target.[Key] = source.[Key]
WHEN NOT MATCHED THEN
    INSERT (PermissionId, [Key], PageKey, Action, DisplayName, Category, SortOrder)
    VALUES (NEWID(), source.[Key], source.PageKey, source.Action, source.DisplayName, 'Marketing', source.SortOrder)
WHEN MATCHED THEN
    UPDATE SET DisplayName = source.DisplayName, Category = 'Marketing', SortOrder = source.SortOrder;
GO

DECLARE @Grants TABLE (RoleId UNIQUEIDENTIFIER, [Key] NVARCHAR(100));
INSERT @Grants VALUES
    ('B0000001-0000-0000-0000-000000000001', 'profiles.view'),    -- Administrator
    ('B0000001-0000-0000-0000-000000000001', 'profiles.edit'),
    ('B0000001-0000-0000-0000-000000000004', 'profiles.view'),    -- Manager
    ('B0000001-0000-0000-0000-000000000004', 'profiles.edit'),
    ('B0000001-0000-0000-0000-000000000007', 'profiles.view'),    -- Marketing team
    ('B0000001-0000-0000-0000-000000000007', 'profiles.edit');

INSERT INTO dbo.CmsRolePermissions (RoleId, PermissionId)
SELECT DISTINCT g.RoleId, p.PermissionId
FROM @Grants g
JOIN dbo.CmsPermissions p ON p.[Key] = g.[Key]
JOIN dbo.CmsRoles r ON r.RoleId = g.RoleId
WHERE NOT EXISTS (SELECT 1 FROM dbo.CmsRolePermissions rp WHERE rp.RoleId = g.RoleId AND rp.PermissionId = p.PermissionId);
PRINT CONCAT('Business profile grants added: ', @@ROWCOUNT);
GO
