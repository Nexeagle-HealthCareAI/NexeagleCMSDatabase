-- Rollback of 41: the permission's old name. Grants added by 41 are left in place: they only matter
-- together with the area permissions the role already had, and the older API ignores them without work.view.
USE CMSDatabase;
GO
UPDATE dbo.CmsPermissions SET DisplayName = 'Use the Daily Work Board from Claude' WHERE [Key] = 'work.claude';
GO
