-- Sample data, part 0: shared data every module uses (cmn schema).
--   * cmn.PersianDatesTable: the Persian calendar for 1403/01/01 to 1405/12/29 (2024-03-20 to 2027-03-20).
--   * Sample users and roles, role memberships, and each role's access to its module's menus.
-- Sample users have no password, so nobody can sign in with them; they exist so that user pickers,
-- "created by" columns and the user/role management pages have realistic content.
-- Safe to re-run: every insert skips rows that already exist (calendar by date, users and roles by name).
SET XACT_ABORT ON;
SET NOCOUNT ON;
BEGIN TRANSACTION;

-- Persian calendar. DayOfPersianWeek: Saturday = 1 ... Friday = 7 (Caspian.Common.DayOfPersianWeek); 1900-01-06 was a Saturday.
WITH Days AS (
    SELECT TOP (DATEDIFF(day, '2024-03-20', '2027-03-20') + 1)
           DATEADD(day, ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) - 1, CAST('2024-03-20' AS date)) AS [Date]
    FROM sys.all_columns a CROSS JOIN sys.all_columns b)
INSERT cmn.PersianDatesTable ([Date], PersianDate, [Year], [Month], [Day], DayOfPersianWeek)
SELECT d.[Date], FORMAT(d.[Date], 'yyyy/MM/dd', 'fa-IR'),
       CAST(FORMAT(d.[Date], 'yyyy', 'fa-IR') AS smallint), CAST(FORMAT(d.[Date], 'MM', 'fa-IR') AS tinyint),
       CAST(FORMAT(d.[Date], 'dd', 'fa-IR') AS tinyint), DATEDIFF(day, '1900-01-06', d.[Date]) % 7 + 1
FROM Days d
WHERE NOT EXISTS (SELECT 1 FROM cmn.PersianDatesTable p WHERE p.[Date] = d.[Date]);

-- Users. Other sample-data scripts look these up by UserName.
DECLARE @Users TABLE (UserName nvarchar(50), FName nvarchar(50), LName nvarchar(50), Email nvarchar(50), Mobile nvarchar(50));
INSERT @Users VALUES
    (N'a.rezaei',   N'Ali',      N'Rezaei',   N'a.rezaei@caspian-demo.ir',   N'09121234501'),
    (N's.mohammadi', N'Sara',    N'Mohammadi', N's.mohammadi@caspian-demo.ir', N'09121234502'),
    (N'r.karimi',   N'Reza',     N'Karimi',   N'r.karimi@caspian-demo.ir',   N'09121234503'),
    (N'm.hosseini', N'Maryam',   N'Hosseini', N'm.hosseini@caspian-demo.ir', N'09121234504'),
    (N'h.ahmadi',   N'Hamid',    N'Ahmadi',   N'h.ahmadi@caspian-demo.ir',   N'09121234505'),
    (N'n.jafari',   N'Neda',     N'Jafari',   N'n.jafari@caspian-demo.ir',   N'09121234506'),
    (N'm.sadeghi',  N'Mohammad', N'Sadeghi',  N'm.sadeghi@caspian-demo.ir',  N'09121234507'),
    (N'z.moradi',   N'Zahra',    N'Moradi',   N'z.moradi@caspian-demo.ir',   N'09121234508');
INSERT cmn.Users (UserName, NormalizedUserName, FName, LName, Email, NormalizedEmail, MobileNumber, PhoneNumber,
                  EmailConfirmed, PhoneNumberConfirmed, TwoFactorEnabled, LockoutEnabled, AccessFailedCount,
                  SecurityStamp, ConcurrencyStamp)
SELECT u.UserName, UPPER(u.UserName), u.FName, u.LName, u.Email, UPPER(u.Email), u.Mobile, u.Mobile,
       1, 0, 0, 1, 0, CONVERT(nvarchar(50), NEWID()), CONVERT(nvarchar(50), NEWID())
FROM @Users u
WHERE NOT EXISTS (SELECT 1 FROM cmn.Users x WHERE x.UserName = u.UserName);

-- Roles, one per business module, and who belongs to them.
DECLARE @Roles TABLE (Name nvarchar(50), Subsystem tinyint);   -- SubsystemKind: 3 Marketing, 4 Warehouse, 5 Accounting, 6 Investment, 7 Procurement, 8 PaymentAndReceipt
INSERT @Roles VALUES (N'Sales Manager', 3), (N'Warehouse Keeper', 4), (N'Accountant', 5), (N'Asset Manager', 6),
                     (N'Purchasing Agent', 7), (N'Treasurer', 8);
INSERT cmn.Roles (Name, NormalizedName, ConcurrencyStamp)
SELECT r.Name, UPPER(r.Name), CONVERT(nvarchar(50), NEWID()) FROM @Roles r
WHERE NOT EXISTS (SELECT 1 FROM cmn.Roles x WHERE x.Name = r.Name);

DECLARE @Memberships TABLE (UserName nvarchar(50), RoleName nvarchar(50));
INSERT @Memberships VALUES
    (N'a.rezaei', N'Accountant'), (N'a.rezaei', N'Treasurer'), (N's.mohammadi', N'Sales Manager'),
    (N'r.karimi', N'Warehouse Keeper'), (N'm.hosseini', N'Purchasing Agent'), (N'h.ahmadi', N'Asset Manager'),
    (N'n.jafari', N'Accountant'), (N'm.sadeghi', N'Warehouse Keeper'), (N'm.sadeghi', N'Purchasing Agent'),
    (N'z.moradi', N'Sales Manager');
INSERT cmn.UsersMembership (UserId, RoleId)
SELECT u.Id, r.Id FROM @Memberships m
JOIN cmn.Users u ON u.UserName = m.UserName JOIN cmn.Roles r ON r.Name = m.RoleName
WHERE NOT EXISTS (SELECT 1 FROM cmn.UsersMembership x WHERE x.UserId = u.Id AND x.RoleId = r.Id);

-- Each role may open every page of its module. Needs the menus (seed-menus.sql); adds nothing if they aren't there yet.
INSERT cmn.MenusAccessibility (MenuId, RoleId)
SELECT m.Id, r.Id FROM @Roles rr
JOIN cmn.Roles r ON r.Name = rr.Name JOIN cmn.Menus m ON m.SubsystemKind = rr.Subsystem
WHERE NOT EXISTS (SELECT 1 FROM cmn.MenusAccessibility x WHERE x.MenuId = m.Id AND x.RoleId = r.Id);

COMMIT TRANSACTION;
