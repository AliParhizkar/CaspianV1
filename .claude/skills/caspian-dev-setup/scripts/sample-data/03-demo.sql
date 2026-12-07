-- Sample data, part 3: Demo (demo). The English showcase module that the guest user lands on.
-- The story: "Caspian Bistro", a restaurant in Tehran. Its menu, customers, orders and couriers feed the grid, list view,
-- lookup, combo box and master-details pages; its warehouse feeds the receipt pages. Countries/provinces/cities feed the
-- trees and cascading combo boxes, organization units feed the hierarchy trees, and the small HR model (employees,
-- simple data, scopes, evaluations) feeds the one-to-one and Scope pages.
-- Prices are whole US dollars. OrderDetail.Price is the product's selling price and OrderDetail.Discount the product's
-- discount, exactly as the order pages fill them; Orders.TotalAmount = SUM(Price * Quantity) (OrderService).
-- Order numbers and warehouse receipt numbers restart at 1 every day (OrderService / WareHouseReceiptService).
-- Runs only while every demo table is empty, so it never mixes with real data.
SET XACT_ABORT ON;
SET NOCOUNT ON;
IF EXISTS (SELECT 1 FROM demo.AccountCoding) OR EXISTS (SELECT 1 FROM demo.Addresses) OR EXISTS (SELECT 1 FROM demo.AddressTypes)
   OR EXISTS (SELECT 1 FROM demo.Cities) OR EXISTS (SELECT 1 FROM demo.Countries) OR EXISTS (SELECT 1 FROM demo.couriers)
   OR EXISTS (SELECT 1 FROM demo.CourseStudies) OR EXISTS (SELECT 1 FROM demo.CustomerGroupsMembership)
   OR EXISTS (SELECT 1 FROM demo.Customers) OR EXISTS (SELECT 1 FROM demo.CustomersAddresses) OR EXISTS (SELECT 1 FROM demo.CustomersGroups)
   OR EXISTS (SELECT 1 FROM demo.Employees) OR EXISTS (SELECT 1 FROM demo.Evaluations) OR EXISTS (SELECT 1 FROM demo.Families)
   OR EXISTS (SELECT 1 FROM demo.IdentificationDetails) OR EXISTS (SELECT 1 FROM demo.MainUnits) OR EXISTS (SELECT 1 FROM demo.Materials)
   OR EXISTS (SELECT 1 FROM demo.Meetings) OR EXISTS (SELECT 1 FROM demo.OrderDetail) OR EXISTS (SELECT 1 FROM demo.Orders)
   OR EXISTS (SELECT 1 FROM demo.OrganUnits) OR EXISTS (SELECT 1 FROM demo.ProductCategories) OR EXISTS (SELECT 1 FROM demo.Products)
   OR EXISTS (SELECT 1 FROM demo.ProductsDescription) OR EXISTS (SELECT 1 FROM demo.Provinces) OR EXISTS (SELECT 1 FROM demo.ReceiptDetails)
   OR EXISTS (SELECT 1 FROM demo.ReligionAndSubReligion) OR EXISTS (SELECT 1 FROM demo.Scopes) OR EXISTS (SELECT 1 FROM demo.SimpleData)
   OR EXISTS (SELECT 1 FROM demo.SubReligions) OR EXISTS (SELECT 1 FROM demo.Subunits) OR EXISTS (SELECT 1 FROM demo.WarehouseReceipt)
   OR EXISTS (SELECT 1 FROM demo.Warehouses)
BEGIN
    PRINT 'Demo already has data; sample data skipped.';
    RETURN;
END;

-- Sample users from 00-common.sql: "created by" of meetings, "last edited by" of countries and cities.
DECLARE @Rezaei int = (SELECT Id FROM cmn.Users WHERE UserName = N'a.rezaei');
DECLARE @Mohammadi int = (SELECT Id FROM cmn.Users WHERE UserName = N's.mohammadi');
DECLARE @Karimi int = (SELECT Id FROM cmn.Users WHERE UserName = N'r.karimi');
DECLARE @Jafari int = (SELECT Id FROM cmn.Users WHERE UserName = N'n.jafari');
DECLARE @Sadeghi int = (SELECT Id FROM cmn.Users WHERE UserName = N'm.sadeghi');
DECLARE @Moradi int = (SELECT Id FROM cmn.Users WHERE UserName = N'z.moradi');
IF @Rezaei IS NULL OR @Mohammadi IS NULL OR @Karimi IS NULL OR @Jafari IS NULL OR @Sadeghi IS NULL OR @Moradi IS NULL
BEGIN
    PRINT 'The sample users of 00-common.sql are missing; Demo sample data skipped.';
    RETURN;
END;

BEGIN TRANSACTION;

-- ===== Geography: countries > provinces > cities (trees, cascading combo boxes, employee birth place) =====
-- ActiveType: 0 Enable, 1 Disable. Ids: country n, its provinces n1..n9, their cities <province>1..<province>9.
SET IDENTITY_INSERT demo.Countries ON;
INSERT demo.Countries (Id, Title, ActiveType, UpsertDate, UpsertUserId) VALUES
    (1, N'Iran', 0, '2025-04-06T09:15:00', @Mohammadi),
    (2, N'Turkey', 0, '2025-04-06T09:18:00', @Mohammadi),
    (3, N'United Arab Emirates', 0, '2025-04-06T09:21:00', @Mohammadi),
    (4, N'Germany', 0, '2025-04-07T10:02:00', @Moradi),
    (5, N'France', 0, '2025-04-07T10:05:00', @Moradi),
    (6, N'Italy', 0, '2025-04-07T10:09:00', @Moradi),
    (7, N'United Kingdom', 0, '2025-04-08T11:30:00', @Jafari),
    (8, N'United States', 0, '2025-04-08T11:34:00', @Jafari),
    (9, N'Canada', 0, '2025-04-08T11:37:00', @Jafari),
    (10, N'Japan', 1, '2025-05-11T14:40:00', @Rezaei);
SET IDENTITY_INSERT demo.Countries OFF;

-- ProvinceService requires a title that is unique across all countries.
SET IDENTITY_INSERT demo.Provinces ON;
INSERT demo.Provinces (Id, Title, ActiveType, CountryId) VALUES
    (11, N'Tehran', 0, 1), (12, N'Isfahan', 0, 1), (13, N'Fars', 0, 1), (14, N'Razavi Khorasan', 0, 1), (15, N'East Azerbaijan', 0, 1),
    (21, N'Istanbul', 0, 2), (22, N'Ankara', 0, 2), (23, N'Izmir', 0, 2),
    (31, N'Dubai', 0, 3), (32, N'Abu Dhabi', 0, 3), (33, N'Sharjah', 0, 3),
    (41, N'Bavaria', 0, 4), (42, N'Berlin', 0, 4), (43, N'Hesse', 0, 4), (44, N'North Rhine-Westphalia', 0, 4),
    (51, N'Île-de-France', 0, 5), (52, N'Provence-Alpes-Côte d''Azur', 0, 5), (53, N'Auvergne-Rhône-Alpes', 0, 5),
    (61, N'Lazio', 0, 6), (62, N'Lombardy', 0, 6), (63, N'Tuscany', 0, 6),
    (71, N'England', 0, 7), (72, N'Scotland', 0, 7), (73, N'Wales', 0, 7),
    (81, N'California', 0, 8), (82, N'New York', 0, 8), (83, N'Texas', 0, 8), (84, N'Illinois', 0, 8),
    (91, N'Ontario', 0, 9), (92, N'Quebec', 0, 9), (93, N'British Columbia', 0, 9),
    (101, N'Tokyo', 0, 10), (102, N'Osaka', 0, 10), (103, N'Kyoto', 0, 10);
SET IDENTITY_INSERT demo.Provinces OFF;

-- Each city carries both CountryId and ProvinceId, so the Country > Province > City cascades work.
-- Last edited by the user who entered its country, a day later.
SET IDENTITY_INSERT demo.Cities ON;
INSERT demo.Cities (Id, Title, CountryId, ProvinceId, ActiveType, UpsertDate, UpsertUserId)
SELECT c.Id, c.Title, p.CountryId, c.ProvinceId, c.ActiveType,
       DATEADD(minute, ROW_NUMBER() OVER (PARTITION BY p.CountryId ORDER BY c.Id) * 3, DATEADD(day, 1, n.UpsertDate)), n.UpsertUserId
FROM (VALUES
    (111, N'Tehran', 11, 0), (121, N'Isfahan', 12, 0), (122, N'Kashan', 12, 0), (131, N'Shiraz', 13, 0), (141, N'Mashhad', 14, 0),
    (151, N'Tabriz', 15, 0),
    (211, N'Istanbul', 21, 0), (221, N'Ankara', 22, 0), (231, N'Izmir', 23, 0),
    (311, N'Dubai', 31, 0), (321, N'Abu Dhabi', 32, 0), (322, N'Al Ain', 32, 1), (331, N'Sharjah', 33, 0),
    (411, N'Munich', 41, 0), (412, N'Nuremberg', 41, 0), (421, N'Berlin', 42, 0), (431, N'Frankfurt', 43, 0), (441, N'Cologne', 44, 0),
    (511, N'Paris', 51, 0), (521, N'Marseille', 52, 0), (522, N'Nice', 52, 0), (531, N'Lyon', 53, 0),
    (611, N'Rome', 61, 0), (621, N'Milan', 62, 0), (631, N'Florence', 63, 0), (632, N'Pisa', 63, 1),
    (711, N'London', 71, 0), (712, N'Manchester', 71, 0), (721, N'Edinburgh', 72, 0), (722, N'Glasgow', 72, 0), (731, N'Cardiff', 73, 0),
    (811, N'Los Angeles', 81, 0), (812, N'San Francisco', 81, 0), (821, N'New York City', 82, 0), (831, N'Houston', 83, 0),
    (832, N'Austin', 83, 0), (841, N'Chicago', 84, 0),
    (911, N'Toronto', 91, 0), (912, N'Ottawa', 91, 0), (921, N'Montreal', 92, 0), (931, N'Vancouver', 93, 0),
    (1011, N'Tokyo', 101, 0), (1021, N'Osaka', 102, 0), (1031, N'Kyoto', 103, 0)
) c (Id, Title, ProvinceId, ActiveType)
JOIN demo.Provinces p ON p.Id = c.ProvinceId
JOIN demo.Countries n ON n.Id = p.CountryId;
SET IDENTITY_INSERT demo.Cities OFF;

-- ===== Customers =====
SET IDENTITY_INSERT demo.AddressTypes ON;
INSERT demo.AddressTypes (Id, Title) VALUES (1, N'Home'), (2, N'Work'), (3, N'Billing'), (4, N'Delivery'), (5, N'Other');
SET IDENTITY_INSERT demo.AddressTypes OFF;

SET IDENTITY_INSERT demo.CustomersGroups ON;
INSERT demo.CustomersGroups (Id, Title, ActiveType) VALUES
    (1, N'VIP Customers', 0), (2, N'Regular Customers', 0), (3, N'Corporate Clients', 0), (4, N'Online Customers', 0),
    (5, N'Loyalty Club Members', 0), (6, N'Catering Clients', 0), (7, N'Nowruz Promotion 1404', 1);
SET IDENTITY_INSERT demo.CustomersGroups OFF;

-- CustomerType: 0 Real (FName, LName and Gender required, no company), 1 Legal (CompanyName required and unique, no
-- person fields). Gender: 1 Male, 2 Female. Mobile: unique, 11 digits starting with 09. Tel: 8 to 11 digits starting with 0.
-- CustomerName is a computed column.
SET IDENTITY_INSERT demo.Customers ON;
INSERT demo.Customers (Id, CustomerType, FName, LName, Gender, CompanyName, CustomerNumber, MobileNumber, Tel) VALUES
    (1, 0, N'Arash', N'Tehrani', 1, NULL, 1001, N'09121456780', N'02122051234'),
    (2, 0, N'Shirin', N'Kamali', 2, NULL, 1002, N'09351238845', NULL),
    (3, 0, N'Daniel', N'Becker', 1, NULL, 1003, N'09196642017', N'02188701562'),
    (4, 0, N'Mina', N'Rostami', 2, NULL, 1004, N'09124407718', NULL),
    (5, 0, N'Kaveh', N'Farahani', 1, NULL, 1005, N'09381120934', N'02126604417'),
    (6, 0, N'Emma', N'Wilson', 2, NULL, 1006, N'09017753360', NULL),
    (7, 0, N'Babak', N'Nouri', 1, NULL, 1007, N'09122318806', N'02144253318'),
    (8, 0, N'Laleh', N'Moghaddam', 2, NULL, 1008, N'09363345127', NULL),
    (9, 0, N'Omid', N'Shahbazi', 1, NULL, 1009, N'09125579041', NULL),
    (10, 0, N'Nazanin', N'Ebrahimi', 2, NULL, 1010, N'09390218876', N'02122907745'),
    (11, 0, N'Lucas', N'Moreau', 1, NULL, 1011, N'09028861453', NULL),
    (12, 1, NULL, NULL, NULL, N'Caspian Software Co.', 1012, N'09121002030', N'02188004500'),
    (13, 1, NULL, NULL, NULL, N'Alborz Catering Services', 1013, N'09122204455', N'02644512290'),
    (14, 1, NULL, NULL, NULL, N'Pars Event Planners', 1014, N'09123307788', N'02122658800'),
    (15, 1, NULL, NULL, NULL, N'Zagros Engineering Group', 1015, N'09124409911', N'02188552200'),
    (16, 1, NULL, NULL, NULL, N'Persian Gulf Trading LLC', 1016, N'09125501122', NULL);
SET IDENTITY_INSERT demo.Customers OFF;

-- One default address per customer; an old address stays inactive.
SET IDENTITY_INSERT demo.CustomersAddresses ON;
INSERT demo.CustomersAddresses (Id, AddressTypeId, CustomerId, Address, ZipCode, IsActive, IsDefault) VALUES
    (1, 1, 1, N'Unit 5, No. 14, Golzar Alley, Vali Asr St., Tehran', N'1966743511', 1, 1),
    (2, 2, 1, N'3rd Floor, No. 210, Motahari St., Tehran', N'1587654321', 1, 0),
    (3, 1, 2, N'No. 7, Laleh Alley, Saadat Abad, Tehran', N'1998812345', 1, 1),
    (4, 1, 3, N'Apt. 12, No. 33, Zafar St., Tehran', N'1919915678', 1, 1),
    (5, 2, 3, N'No. 8, Africa Blvd., Tehran', N'1915713845', 1, 0),
    (6, 1, 4, N'No. 52, Pasdaran St., Tehran', N'1665934812', 1, 1),
    (7, 1, 5, N'No. 19, Iranshahr St., Tehran', N'1583716245', 1, 1),
    (8, 1, 5, N'No. 3, Sohrevardi St., Tehran (previous home)', N'1576843219', 0, 0),
    (9, 1, 6, N'Apt. 4, No. 11, Jordan St., Tehran', N'1964835120', 1, 1),
    (10, 1, 7, N'No. 27, Niavaran St., Tehran', N'1978845632', 1, 1),
    (11, 4, 7, N'Gate 2, Milad Tower Complex, Tehran', N'1446813311', 1, 0),
    (12, 1, 8, N'No. 64, Sattarkhan St., Tehran', N'1453866741', 1, 1),
    (13, 1, 9, N'No. 15, Narmak 31st St., Tehran', N'1646735218', 1, 1),
    (14, 2, 9, N'Unit 8, No. 92, Azadi St., Tehran', N'1458864313', 1, 0),
    (15, 1, 10, N'No. 6, Sheikh Bahaei St., Tehran', N'1991945681', 1, 1),
    (16, 1, 11, N'Apt. 21, No. 45, Fereshteh St., Tehran', N'1964914716', 1, 1),
    (17, 2, 12, N'5th Floor, Caspian Tower, No. 120, Vanak Sq., Tehran', N'1994834711', 1, 1),
    (18, 3, 12, N'Finance Dept., P.O. Box 19395-4417, Tehran', N'1939544170', 1, 0),
    (19, 2, 13, N'No. 18, Golshahr Blvd., Karaj', N'3198765432', 1, 1),
    (20, 4, 13, N'Central Kitchen, Payam Industrial Zone, Karaj', N'3186145923', 1, 0),
    (21, 2, 14, N'2nd Floor, No. 77, Mirdamad Blvd., Tehran', N'1918813576', 1, 1),
    (22, 2, 15, N'No. 240, Shahid Beheshti St., Tehran', N'1513836412', 1, 1),
    (23, 3, 15, N'Accounts Payable, No. 240, Shahid Beheshti St., Tehran', N'1513836412', 1, 0),
    (24, 2, 16, N'Office 1204, Bay Square 5, Business Bay, Dubai, UAE', NULL, 1, 1);
SET IDENTITY_INSERT demo.CustomersAddresses OFF;

SET IDENTITY_INSERT demo.CustomerGroupsMembership ON;
INSERT demo.CustomerGroupsMembership (Id, CustomerId, CustomerGroupId) VALUES
    (1, 1, 1), (2, 1, 4), (3, 1, 5), (4, 2, 2), (5, 2, 5), (6, 2, 7), (7, 3, 2), (8, 3, 4), (9, 4, 2), (10, 4, 4),
    (11, 5, 1), (12, 5, 5), (13, 6, 2), (14, 6, 7), (15, 7, 1), (16, 7, 5), (17, 8, 2), (18, 8, 7), (19, 9, 2), (20, 9, 4),
    (21, 10, 4), (22, 10, 5), (23, 11, 2), (24, 12, 1), (25, 12, 3), (26, 12, 6), (27, 13, 3), (28, 13, 6), (29, 14, 3),
    (30, 14, 6), (31, 15, 3), (32, 16, 3);
SET IDENTITY_INSERT demo.CustomerGroupsMembership OFF;

SET IDENTITY_INSERT demo.couriers ON;
INSERT demo.couriers (Id, FName, LName, Code) VALUES
    (1, N'Mehdi', N'Rahimi', N'CR-01'), (2, N'Hossein', N'Zarei', N'CR-02'), (3, N'Javad', N'Amini', N'CR-03'),
    (4, N'Saeed', N'Bagheri', N'CR-04'), (5, N'Farid', N'Kazemi', N'CR-05'), (6, N'Peyman', N'Jalali', N'CR-06');
SET IDENTITY_INSERT demo.couriers OFF;

-- ===== Menu: product categories, products and their preset order comments =====
-- Category codes have at most 2 characters, product codes at least 3 (category code + 2 digits), and no product code
-- equals a category code (ProductCategoryService / ProductService). Ordering is the menu order (Product Category page).
SET IDENTITY_INSERT demo.ProductCategories ON;
INSERT demo.ProductCategories (Id, Title, Ordering, Code, ActiveType) VALUES
    (1, N'Breakfast', 1, N'11', 0), (2, N'Appetizers', 2, N'12', 0), (3, N'Salads', 3, N'13', 0), (4, N'Soups', 4, N'14', 0),
    (5, N'Burgers & Sandwiches', 5, N'15', 0), (6, N'Pizza', 6, N'16', 0), (7, N'Pasta', 7, N'17', 0),
    (8, N'Main Courses', 8, N'18', 0), (9, N'Desserts', 9, N'19', 0), (10, N'Hot Drinks', 10, N'20', 0),
    (11, N'Cold Drinks', 11, N'21', 0), (12, N'Seasonal Specials', 12, N'22', 1);
SET IDENTITY_INSERT demo.ProductCategories OFF;

-- Meal is a [Flags] enum: 1 Breakfast, 2 Lunch, 4 Dinner (3 = breakfast and lunch, 6 = lunch and dinner, 7 = all day).
-- Price is the selling price; Discount is the amount already taken off it, so only discountable products have one.
-- TakeoutPrice leaves out the table service charge. Images stay NULL.
SET IDENTITY_INSERT demo.Products ON;
INSERT demo.Products (Id, Title, Code, ProductCategoryId, Price, Discount, TakeoutPrice, Meal, OutofStock, Discountable, ActiveType, Image) VALUES
    (101, N'Full English Breakfast', N'1101', 1, 14, NULL, 13, 1, 0, 1, 0, NULL),
    (102, N'Pancakes with Maple Syrup', N'1102', 1, 9, 1, 8, 1, 0, 1, 0, NULL),
    (103, N'Cheese Omelette', N'1103', 1, 8, NULL, 7, 1, 0, 0, 0, NULL),
    (104, N'Avocado Toast', N'1104', 1, 10, NULL, 9, 3, 0, 1, 0, NULL),
    (201, N'Garlic Bread', N'1201', 2, 6, NULL, 5, 6, 0, 0, 0, NULL),
    (202, N'Mozzarella Sticks', N'1202', 2, 8, 1, 7, 6, 0, 1, 0, NULL),
    (203, N'Buffalo Chicken Wings', N'1203', 2, 11, NULL, 10, 6, 0, 1, 0, NULL),
    (301, N'Caesar Salad', N'1301', 3, 10, NULL, 9, 6, 0, 1, 0, NULL),
    (302, N'Greek Salad', N'1302', 3, 9, 1, 8, 6, 0, 1, 0, NULL),
    (303, N'Shirazi Salad', N'1303', 3, 6, NULL, 5, 6, 0, 0, 0, NULL),
    (401, N'Tomato Basil Soup', N'1401', 4, 7, NULL, 6, 6, 0, 0, 0, NULL),
    (402, N'Cream of Mushroom Soup', N'1402', 4, 8, NULL, 7, 6, 0, 0, 0, NULL),
    (403, N'Ash Reshteh', N'1403', 4, 9, NULL, 8, 7, 0, 0, 0, NULL),
    (501, N'Classic Beef Burger', N'1501', 5, 13, NULL, 12, 6, 0, 1, 0, NULL),
    (502, N'Double Cheeseburger', N'1502', 5, 15, 2, 14, 6, 0, 1, 0, NULL),
    (503, N'Grilled Chicken Sandwich', N'1503', 5, 12, NULL, 11, 6, 0, 1, 0, NULL),
    (504, N'Club Sandwich', N'1504', 5, 11, NULL, 10, 3, 0, 0, 0, NULL),
    (601, N'Margherita Pizza', N'1601', 6, 12, NULL, 11, 6, 0, 1, 0, NULL),
    (602, N'Pepperoni Pizza', N'1602', 6, 14, 2, 13, 6, 0, 1, 0, NULL),
    (603, N'Vegetarian Pizza', N'1603', 6, 13, NULL, 12, 6, 0, 1, 0, NULL),
    (604, N'BBQ Chicken Pizza', N'1604', 6, 15, NULL, 14, 6, 1, 1, 0, NULL),
    (701, N'Spaghetti Bolognese', N'1701', 7, 13, NULL, 12, 6, 0, 1, 0, NULL),
    (702, N'Fettuccine Alfredo', N'1702', 7, 14, 1, 13, 6, 0, 1, 0, NULL),
    (703, N'Penne Arrabbiata', N'1703', 7, 12, NULL, 11, 6, 0, 1, 0, NULL),
    (801, N'Grilled Salmon', N'1801', 8, 24, NULL, 23, 6, 0, 0, 0, NULL),
    (802, N'Ribeye Steak', N'1802', 8, 32, NULL, 31, 4, 0, 0, 0, NULL),
    (803, N'Chicken Kebab with Saffron Rice', N'1803', 8, 16, 2, 15, 6, 0, 1, 0, NULL),
    (804, N'Slow-Cooked Lamb Shank', N'1804', 8, 22, NULL, 21, 4, 1, 0, 0, NULL),
    (901, N'Chocolate Lava Cake', N'1901', 9, 8, NULL, 7, 6, 0, 1, 0, NULL),
    (902, N'New York Cheesecake', N'1902', 9, 8, 1, 7, 6, 0, 1, 0, NULL),
    (903, N'Saffron Ice Cream', N'1903', 9, 6, NULL, 5, 6, 0, 0, 0, NULL),
    (904, N'Tiramisu', N'1904', 9, 9, NULL, 8, 6, 0, 1, 0, NULL),
    (1001, N'Espresso', N'2001', 10, 3, NULL, 3, 7, 0, 0, 0, NULL),
    (1002, N'Cappuccino', N'2002', 10, 4, NULL, 4, 7, 0, 0, 0, NULL),
    (1003, N'Persian Tea', N'2003', 10, 2, NULL, 2, 7, 0, 0, 0, NULL),
    (1101, N'Fresh Orange Juice', N'2101', 11, 5, NULL, 5, 7, 0, 0, 0, NULL),
    (1102, N'Homemade Lemonade', N'2102', 11, 4, NULL, 4, 6, 0, 0, 0, NULL),
    (1103, N'Mineral Water', N'2103', 11, 2, NULL, 2, 7, 0, 0, 0, NULL),
    (1104, N'Doogh', N'2104', 11, 3, NULL, 3, 6, 0, 0, 0, NULL),
    (1105, N'Iced Latte', N'2105', 11, 5, 1, 5, 7, 0, 1, 0, NULL),
    (1201, N'Pumpkin Spice Latte', N'2201', 12, 6, NULL, 6, 7, 0, 0, 1, NULL),
    (1202, N'Summer Berry Smoothie', N'2202', 12, 6, NULL, 6, 7, 0, 0, 1, NULL);
SET IDENTITY_INSERT demo.Products OFF;

-- Preset comments the order pages offer for each product, chosen by category (unique per product).
DECLARE @Comments TABLE (ProductCategoryId int, Seq int, Description nvarchar(50));
INSERT @Comments VALUES
    (1, 1, N'Eggs over easy'), (1, 2, N'Gluten-free bread'), (1, 3, N'No butter'),
    (2, 1, N'Extra sauce'), (2, 2, N'Sauce on the side'), (2, 3, N'Share plate'),
    (3, 1, N'Dressing on the side'), (3, 2, N'No onions'), (3, 3, N'Add grilled chicken'),
    (4, 1, N'Extra hot'), (4, 2, N'Extra bread'),
    (5, 1, N'No onions'), (5, 2, N'Extra cheese'), (5, 3, N'No pickles'), (5, 4, N'Gluten-free bun'),
    (6, 1, N'Extra cheese'), (6, 2, N'Thin crust'), (6, 3, N'Light sauce'),
    (7, 1, N'Extra parmesan'), (7, 2, N'Gluten-free pasta'), (7, 3, N'Less spicy'),
    (8, 1, N'Sauce on the side'), (8, 2, N'Extra rice'), (8, 3, N'Grilled vegetables instead of fries'),
    (9, 1, N'Add a scoop of ice cream'), (9, 2, N'No nuts'), (9, 3, N'Birthday candle'),
    (10, 1, N'Less sugar'), (10, 2, N'Extra hot'), (10, 3, N'Takeaway cup'),
    (11, 1, N'No ice'), (11, 2, N'Extra ice'), (11, 3, N'Takeaway cup'),
    (12, 1, N'Less sugar'), (12, 2, N'Extra whipped cream');
SET IDENTITY_INSERT demo.ProductsDescription ON;
INSERT demo.ProductsDescription (Id, ProductId, Description)
SELECT ROW_NUMBER() OVER (ORDER BY p.Id, c.Seq), p.Id, c.Description
FROM demo.Products p JOIN @Comments c ON c.ProductCategoryId = p.ProductCategoryId;
SET IDENTITY_INSERT demo.ProductsDescription OFF;

-- ===== Orders =====
-- OrderType: 0 Salon (dine-in), 1 Takeout, 2 Tel, 3 Internet. OrderStatus: 1 Canceled, 2 Finaled.
-- Delivered orders (Tel, Internet) have a courier; an order with a courier can't be canceled. Walk-in guests have no customer.
-- Dates exist in cmn.PersianDatesTable (foreign key). TotalAmount is filled from the lines below.
SET IDENTITY_INSERT demo.Orders ON;
INSERT demo.Orders (Id, [Date], CustomerId, OrderNo, CourierId, OrderType, OrderStatus, TotalAmount, Description) VALUES
    (1, '2025-12-21', 7, 1, NULL, 0, 2, NULL, N'Yalda night family dinner'),
    (2, '2025-12-21', 13, 2, 1, 2, 2, NULL, N'Catering order for 8 guests'),
    (3, '2026-05-14', NULL, 1, NULL, 0, 2, NULL, N'Walk-in, table 3'),
    (4, '2026-05-14', 3, 2, 2, 3, 2, NULL, NULL),
    (5, '2026-07-09', 1, 1, NULL, 1, 2, NULL, NULL),
    (6, '2026-07-09', 6, 2, NULL, 0, 1, NULL, N'Guest left before the food was served'),
    (7, '2026-09-14', 12, 1, 3, 3, 2, NULL, N'Office lunch, deliver to the 5th floor'),
    (8, '2026-09-14', 2, 2, NULL, 0, 2, NULL, N'Table 7'),
    (9, '2026-09-14', NULL, 3, NULL, 1, 2, NULL, N'Takeaway, paid in cash'),
    (10, '2026-10-05', 4, 1, 4, 2, 2, NULL, N'Ring the bell twice'),
    (11, '2026-10-05', 5, 2, NULL, 0, 2, NULL, N'Birthday table for 4'),
    (12, '2026-10-05', 8, 3, NULL, 2, 1, NULL, N'Cancelled: BBQ pizza was out of stock'),
    (13, '2026-10-21', 14, 1, 5, 3, 2, NULL, N'Event lunch for 6 guests'),
    (14, '2026-10-21', 9, 2, NULL, 1, 2, NULL, NULL),
    (15, '2026-11-08', 11, 1, NULL, 0, 2, NULL, N'Breakfast, table 5'),
    (16, '2026-11-08', 10, 2, 6, 3, 2, NULL, NULL),
    (17, '2026-11-08', NULL, 3, NULL, 0, 2, NULL, N'Walk-in, table 2'),
    (18, '2026-11-30', 1, 1, 1, 2, 2, NULL, NULL),
    (19, '2026-11-30', 15, 2, 2, 3, 2, NULL, N'Team lunch for 5'),
    (20, '2026-11-30', 3, 3, NULL, 0, 2, NULL, NULL);
SET IDENTITY_INSERT demo.Orders OFF;

-- Each product appears once per order; price and discount come from the product, as the order pages fill them.
-- Result is a computed column.
SET IDENTITY_INSERT demo.OrderDetail ON;
INSERT demo.OrderDetail (Id, OrderId, Descript, ProductId, Price, Discount, Quantity)
SELECT d.Id, d.OrderId, d.Descript, d.ProductId, p.Price, ISNULL(p.Discount, 0), d.Quantity
FROM (VALUES
    (1, 1, 803, 2, NULL), (2, 1, 802, 1, N'Sauce on the side'), (3, 1, 303, 2, NULL), (4, 1, 903, 3, NULL), (5, 1, 1003, 4, NULL),
    (6, 2, 803, 8, N'Extra rice'), (7, 2, 303, 4, NULL), (8, 2, 1104, 8, NULL),
    (9, 3, 601, 1, N'Thin crust'), (10, 3, 1102, 2, NULL),
    (11, 4, 501, 2, N'No onions'), (12, 4, 201, 1, NULL), (13, 4, 1103, 2, NULL),
    (14, 5, 602, 1, N'Extra cheese'), (15, 5, 603, 1, NULL), (16, 5, 1102, 2, NULL),
    (17, 6, 301, 1, N'Dressing on the side'), (18, 6, 1002, 1, NULL),
    (19, 7, 503, 4, NULL), (20, 7, 501, 3, N'No pickles'), (21, 7, 302, 2, NULL), (22, 7, 1103, 7, NULL),
    (23, 8, 701, 1, NULL), (24, 8, 702, 1, N'Extra parmesan'), (25, 8, 202, 1, NULL), (26, 8, 904, 2, NULL),
    (27, 9, 502, 2, N'Extra cheese'), (28, 9, 1101, 2, NULL),
    (29, 10, 401, 2, NULL), (30, 10, 801, 1, N'Sauce on the side'), (31, 10, 301, 1, NULL),
    (32, 11, 802, 2, NULL), (33, 11, 801, 2, NULL), (34, 11, 203, 2, N'Extra sauce'), (35, 11, 901, 4, N'Birthday candle'),
    (36, 11, 1101, 4, NULL),
    (37, 12, 604, 1, NULL), (38, 12, 1102, 1, NULL),
    (39, 13, 804, 6, NULL), (40, 13, 403, 6, NULL), (41, 13, 1103, 12, NULL),
    (42, 14, 601, 1, NULL), (43, 14, 602, 1, N'Light sauce'),
    (44, 15, 101, 1, N'Eggs over easy'), (45, 15, 102, 1, NULL), (46, 15, 1002, 2, NULL),
    (47, 16, 702, 1, NULL), (48, 16, 302, 1, N'No onions'), (49, 16, 1105, 1, NULL),
    (50, 17, 1001, 2, NULL), (51, 17, 902, 2, NULL),
    (52, 18, 803, 2, N'Extra rice'), (53, 18, 403, 1, NULL), (54, 18, 1104, 2, NULL),
    (55, 19, 501, 2, NULL), (56, 19, 502, 3, N'No pickles'), (57, 19, 201, 2, NULL), (58, 19, 1103, 5, NULL),
    (59, 20, 801, 1, NULL), (60, 20, 401, 1, N'Extra hot'), (61, 20, 1001, 1, NULL)
) d (Id, OrderId, ProductId, Quantity, Descript)
JOIN demo.Products p ON p.Id = d.ProductId;
SET IDENTITY_INSERT demo.OrderDetail OFF;

UPDATE o SET TotalAmount = s.Total
FROM demo.Orders o
JOIN (SELECT OrderId, SUM(Price * Quantity) AS Total FROM demo.OrderDetail GROUP BY OrderId) s ON s.OrderId = o.Id;

-- ===== Training sessions (Meeting page) =====
-- LearningScope: 1 Person scope, 2 Training scope. ServerType: 1 Open video, 2 Adobe Content, 3 Janus, 4 Big Blue Button.
-- OrderNo runs 1, 2, 3 ... (MeetingService).
SET IDENTITY_INSERT demo.Meetings ON;
INSERT demo.Meetings (Id, Name, OrderNo, UserId, RecordingVideoIs, RecordingAudioIs, ActiveIs, LearningScope, ServerType) VALUES
    (1, N'Company Orientation for New Hires', 1, @Jafari, 1, 1, 1, 1, 4),
    (2, N'Blazor Fundamentals', 2, @Rezaei, 1, 1, 1, 2, 4),
    (3, N'Advanced Entity Framework Core', 3, @Rezaei, 1, 1, 1, 2, 3),
    (4, N'Effective Communication Skills', 4, @Mohammadi, 0, 1, 1, 1, 1),
    (5, N'Time Management and Productivity', 5, @Moradi, 1, 0, 1, 1, 2),
    (6, N'Leadership Essentials for New Managers', 6, @Mohammadi, 1, 1, 1, 1, 4),
    (7, N'Financial Reporting under IFRS', 7, @Jafari, 1, 1, 1, 2, 2),
    (8, N'Warehouse Safety and First Aid', 8, @Karimi, 0, 0, 0, 2, 1),
    (9, N'Customer Service Excellence', 9, @Moradi, 1, 1, 1, 1, 3),
    (10, N'SQL Server Query Tuning', 10, @Sadeghi, 1, 1, 0, 2, 4);
SET IDENTITY_INSERT demo.Meetings OFF;

-- ===== Warehouse: units, materials, warehouses and goods receipts =====
SET IDENTITY_INSERT demo.MainUnits ON;
INSERT demo.MainUnits (Id, Title, ActiveType) VALUES
    (1, N'Kilogram', 0), (2, N'Liter', 0), (3, N'Piece', 0), (4, N'Box', 0), (5, N'Carton', 0), (6, N'Sack', 0), (7, N'Tray', 0),
    (8, N'Gallon', 1);
SET IDENTITY_INSERT demo.MainUnits OFF;

-- Factor = sub units per main unit.
SET IDENTITY_INSERT demo.Subunits ON;
INSERT demo.Subunits (Id, Title, MainUnitId, Factor, ActiveType) VALUES
    (1, N'Gram', 1, 1000, 0), (2, N'Milliliter', 2, 1000, 0), (3, N'Pack', 4, 10, 0), (4, N'Bottle', 5, 12, 0),
    (5, N'Can', 5, 24, 0), (6, N'Egg', 7, 30, 0), (7, N'Roll', 5, 6, 0);
SET IDENTITY_INSERT demo.Subunits OFF;

-- A material's sub unit always belongs to its main unit.
SET IDENTITY_INSERT demo.Materials ON;
INSERT demo.Materials (Id, Title, MainUnitId, SubunitId, ActiveType) VALUES
    (1, N'Basmati Rice', 1, 1, 0), (2, N'All-Purpose Flour', 6, NULL, 0), (3, N'Granulated Sugar', 1, 1, 0),
    (4, N'Sunflower Oil', 2, 2, 0), (5, N'Fresh Milk', 2, 2, 0), (6, N'Eggs', 7, 6, 0), (7, N'Mozzarella Cheese', 1, 1, 0),
    (8, N'Chicken Breast', 1, 1, 0), (9, N'Ground Beef', 1, 1, 0), (10, N'Tomato Paste', 5, 5, 0), (11, N'Mineral Water', 5, 4, 0),
    (12, N'Saffron', 1, 1, 0), (13, N'Paper Napkins', 4, 3, 0), (14, N'Paper Towels', 5, 7, 0), (15, N'Takeaway Containers', 3, NULL, 0),
    (16, N'Margarine', 1, 1, 1);
SET IDENTITY_INSERT demo.Materials OFF;

SET IDENTITY_INSERT demo.Warehouses ON;
INSERT demo.Warehouses (Id, Title, ActiveType) VALUES
    (1, N'Central Warehouse', 0), (2, N'Cold Storage', 0), (3, N'Dry Goods Store', 0), (4, N'Beverage Store', 0),
    (5, N'Packaging Store', 0), (6, N'Old Basement Store', 1);
SET IDENTITY_INSERT demo.Warehouses OFF;

-- Receipt dates are never in the future; ReceiptNo restarts at 1 each day.
SET IDENTITY_INSERT demo.WarehouseReceipt ON;
INSERT demo.WarehouseReceipt (Id, [Date], ReceiptNo, WarehouseId, Comment) VALUES
    (1, '2026-08-03', 1, 3, N'Monthly dry goods purchase'),
    (2, '2026-08-03', 2, 2, N'Weekly meat and dairy delivery'),
    (3, '2026-08-17', 1, 4, N'Beverage restock'),
    (4, '2026-09-07', 1, 2, N'Weekly meat and dairy delivery'),
    (5, '2026-09-07', 2, 5, N'Takeaway packaging'),
    (6, '2026-09-28', 1, 3, N'Monthly dry goods purchase'),
    (7, '2026-10-12', 1, 2, N'Weekly meat and dairy delivery'),
    (8, '2026-10-12', 2, 4, N'Beverage restock'),
    (9, '2026-10-26', 1, 1, N'Mixed goods from the main supplier'),
    (10, '2026-11-09', 1, 2, N'Weekly meat and dairy delivery'),
    (11, '2026-11-23', 1, 3, N'Monthly dry goods purchase'),
    (12, '2026-11-23', 2, 5, N'Packaging for the holiday season');
SET IDENTITY_INSERT demo.WarehouseReceipt OFF;

-- ReceiptDetailService: a material appears once per receipt; QuantitySub is required (0 or more, below the factor) when
-- the material has a sub unit and must be NULL when it hasn't.
SET IDENTITY_INSERT demo.ReceiptDetails ON;
INSERT demo.ReceiptDetails (Id, ReceiptId, MaterialId, QuantityMain, QuantitySub, Description) VALUES
    (1, 1, 1, 50, 0, N'Supplier: Golestan Foods'), (2, 1, 2, 10, NULL, NULL), (3, 1, 3, 25, 0, NULL), (4, 1, 10, 4, 12, NULL),
    (5, 1, 12, 0, 250, N'Grade A Negin saffron'),
    (6, 2, 8, 40, 500, NULL), (7, 2, 9, 30, 0, NULL), (8, 2, 7, 15, 0, NULL), (9, 2, 5, 40, 0, N'Pasteurized, use within 7 days'),
    (10, 2, 6, 10, 0, NULL),
    (11, 3, 11, 20, 6, NULL), (12, 3, 5, 30, 0, NULL),
    (13, 4, 8, 45, 0, NULL), (14, 4, 9, 25, 750, NULL), (15, 4, 6, 12, 15, NULL),
    (16, 5, 13, 20, 5, NULL), (17, 5, 14, 10, 3, NULL), (18, 5, 15, 500, NULL, N'One-liter containers with lids'),
    (19, 6, 1, 40, 0, NULL), (20, 6, 4, 60, 0, NULL), (21, 6, 3, 20, 0, NULL), (22, 6, 2, 8, NULL, NULL),
    (23, 7, 8, 50, 0, NULL), (24, 7, 7, 20, 0, NULL), (25, 7, 5, 45, 0, NULL),
    (26, 8, 11, 25, 0, NULL), (27, 8, 5, 20, 0, NULL),
    (28, 9, 1, 30, 0, NULL), (29, 9, 4, 20, 0, NULL), (30, 9, 10, 6, 0, NULL), (31, 9, 13, 10, 0, NULL),
    (32, 10, 8, 40, 0, NULL), (33, 10, 9, 30, 0, NULL), (34, 10, 6, 10, 0, NULL), (35, 10, 7, 18, 500, NULL),
    (36, 11, 1, 50, 0, NULL), (37, 11, 2, 12, NULL, NULL), (38, 11, 12, 0, 500, NULL), (39, 11, 3, 25, 0, NULL),
    (40, 12, 15, 800, NULL, NULL), (41, 12, 13, 25, 0, NULL), (42, 12, 14, 12, 0, NULL);
SET IDENTITY_INSERT demo.ReceiptDetails OFF;

-- ===== Organization chart (hierarchy and lookup trees) =====
-- Ids follow the tree: 1 root, 1n departments, 1nn teams. A disabled unit has no enabled children (OrganUnitService).
SET IDENTITY_INSERT demo.OrganUnits ON;
INSERT demo.OrganUnits (Id, ParentOrganId, Title, ActiveType) VALUES
    (1, NULL, N'Caspian Group', 0),
    (11, 1, N'Finance Department', 0), (111, 11, N'Accounting', 0), (112, 11, N'Treasury', 0),
    (12, 1, N'Human Resources', 0), (121, 12, N'Recruitment', 0), (122, 12, N'Training & Development', 0), (123, 12, N'Payroll', 0),
    (13, 1, N'Information Technology', 0), (131, 13, N'Software Development', 0), (132, 13, N'Network & Infrastructure', 0),
    (133, 13, N'Help Desk', 1),
    (14, 1, N'Sales & Marketing', 0), (141, 14, N'Domestic Sales', 0), (142, 14, N'Export Sales', 0), (143, 14, N'Digital Marketing', 0),
    (15, 1, N'Operations', 0), (151, 15, N'Kitchen & Production', 0), (152, 15, N'Quality Control', 0),
    (153, 15, N'Logistics & Warehousing', 0),
    (16, 1, N'Legal Affairs', 1);
SET IDENTITY_INSERT demo.OrganUnits OFF;

-- ===== Chart of accounts for the hierarchy lookup (Lookup page) =====
-- Level 1 group (1 digit), level 2 ledger (+2 digits), level 3 subsidiary (+2 digits); a code starts with its parent's code.
SET IDENTITY_INSERT demo.AccountCoding ON;
INSERT demo.AccountCoding (Id, Code, Title, [Level], ParentCodeId) VALUES
    (1, N'1', N'Assets', 1, NULL), (2, N'2', N'Liabilities', 1, NULL), (3, N'3', N'Equity', 1, NULL),
    (4, N'4', N'Revenue', 1, NULL), (5, N'5', N'Expenses', 1, NULL),
    (11, N'101', N'Current Assets', 2, 1), (12, N'102', N'Non-current Assets', 2, 1),
    (21, N'201', N'Current Liabilities', 2, 2), (22, N'202', N'Long-term Liabilities', 2, 2),
    (31, N'301', N'Share Capital', 2, 3), (32, N'302', N'Retained Earnings', 2, 3),
    (41, N'401', N'Sales Revenue', 2, 4), (42, N'402', N'Other Income', 2, 4),
    (51, N'501', N'Cost of Sales', 2, 5), (52, N'502', N'Operating Expenses', 2, 5),
    (101, N'10101', N'Cash on Hand', 3, 11), (102, N'10102', N'Bank Accounts', 3, 11), (103, N'10103', N'Accounts Receivable', 3, 11),
    (104, N'10104', N'Inventory', 3, 11),
    (121, N'10201', N'Property and Equipment', 3, 12), (122, N'10202', N'Intangible Assets', 3, 12),
    (211, N'20101', N'Accounts Payable', 3, 21), (212, N'20102', N'Taxes Payable', 3, 21), (213, N'20103', N'Accrued Salaries', 3, 21),
    (221, N'20201', N'Long-term Bank Loans', 3, 22),
    (311, N'30101', N'Ordinary Shares', 3, 31), (321, N'30201', N'Accumulated Profit', 3, 32),
    (411, N'40101', N'Food Sales', 3, 41), (412, N'40102', N'Beverage Sales', 3, 41), (413, N'40103', N'Catering Services', 3, 41),
    (421, N'40201', N'Interest Income', 3, 42),
    (511, N'50101', N'Food Ingredients', 3, 51), (512, N'50102', N'Packaging Materials', 3, 51),
    (521, N'50201', N'Salaries and Wages', 3, 52), (522, N'50202', N'Rent', 3, 52), (523, N'50203', N'Utilities', 3, 52),
    (524, N'50204', N'Marketing and Advertising', 3, 52);
SET IDENTITY_INSERT demo.AccountCoding OFF;

-- ===== HR: simple data, employees and their one-to-one details (Relationship 1To1 page) =====
-- SimpleDataType: 1 Scope (shown as Department), 2 CostCenter, 3 EmploymentType, 4 EmployeeType, 5 Jobs, 6 Religion,
-- 7 WorkGroup. Ids: type n uses n01..n99.
SET IDENTITY_INSERT demo.SimpleData ON;
INSERT demo.SimpleData (Id, Title, DataType) VALUES
    (101, N'Engineering', 1), (102, N'Finance', 1), (103, N'Human Resources', 1), (104, N'Sales & Marketing', 1),
    (105, N'Operations', 1), (106, N'Information Technology', 1),
    (201, N'Head Office', 2), (202, N'Production Line', 2), (203, N'Research & Development', 2), (204, N'Sales Office', 2),
    (205, N'Customer Support Center', 2),
    (301, N'Permanent', 3), (302, N'Fixed-Term Contract', 3), (303, N'Part-Time', 3), (304, N'Internship', 3),
    (401, N'Staff', 4), (402, N'Specialist', 4), (403, N'Manager', 4), (404, N'Technician', 4),
    (501, N'Teacher', 5), (502, N'Physician', 5), (503, N'Nurse', 5), (504, N'Civil Engineer', 5), (505, N'Accountant', 5),
    (506, N'Graphic Designer', 5), (507, N'Homemaker', 5),
    (601, N'Islam', 6), (602, N'Christianity', 6), (603, N'Judaism', 6), (604, N'Zoroastrianism', 6),
    (701, N'Morning Shift', 7), (702, N'Evening Shift', 7), (703, N'Remote Team', 7), (704, N'Field Team', 7);
SET IDENTITY_INSERT demo.SimpleData OFF;

SET IDENTITY_INSERT demo.SubReligions ON;
INSERT demo.SubReligions (Id, ReligionId, Title) VALUES
    (11, 601, N'Shia'), (12, 601, N'Sunni'),
    (21, 602, N'Armenian Apostolic'), (22, 602, N'Assyrian Church of the East'), (23, 602, N'Catholic'),
    (31, 603, N'Orthodox'),
    (41, 604, N'Kadmi'), (42, 604, N'Shahanshahi');
SET IDENTITY_INSERT demo.SubReligions OFF;

-- IdCard is a valid Iranian national code (EmployeeService.CheckIdCard). Gender: 1 Male, 2 Female.
SET IDENTITY_INSERT demo.Employees ON;
INSERT demo.Employees (Id, ScopeId, CostCenterId, EmploymentTypeId, EmployeeTypeId, FName, LName, Image, Gender, IdCard, FileNo, EmploymentNo) VALUES
    (1, 106, 201, 301, 403, N'Amir', N'Tavakoli', NULL, 1, N'0074521837', N'PF-1001', N'EMP-1001'),
    (2, 102, 201, 301, 402, N'Leila', N'Hashemi', NULL, 2, N'0013982656', N'PF-1002', N'EMP-1002'),
    (3, 101, 203, 301, 402, N'Mohsen', N'Ghorbani', NULL, 1, N'1287453902', N'PF-1003', N'EMP-1003'),
    (4, 103, 201, 302, 401, N'Parisa', N'Azimi', NULL, 2, N'0056218478', N'PF-1004', N'EMP-1004'),
    (5, 104, 204, 301, 403, N'Behnam', N'Safavi', NULL, 1, N'4492136789', N'PF-1005', N'EMP-1005'),
    (6, 105, 202, 302, 404, N'Fatemeh', N'Najafi', NULL, 2, N'0125836491', N'PF-1006', N'EMP-1006'),
    (7, 101, 203, 303, 402, N'Kamran', N'Yazdani', NULL, 1, N'0069472157', N'PF-1007', N'EMP-1007'),
    (8, 106, 205, 304, 401, N'Shadi', N'Mirzaei', NULL, 2, N'2275180346', N'PF-1008', N'EMP-1008'),
    (9, 105, 202, 301, 404, N'Aram', N'Petrosian', NULL, 1, N'0043187625', N'PF-1009', N'EMP-1009'),
    (10, 102, 201, 301, 403, N'Elham', N'Sharifi', NULL, 2, N'0365921841', N'PF-1010', N'EMP-1010');
SET IDENTITY_INSERT demo.Employees OFF;

-- One-to-one details share the employee's Id. Birth and issue places are consistent country > province > city chains.
INSERT demo.IdentificationDetails (Id, FatherName, IdentificationNo, IdentificationSerial, BirthDate, BirthCountryId, BirthProvinceId,
                                   BirthCityId, RegCountryId, RegProvinceId, RegCityId, Village) VALUES
    (1, N'Mahmoud', N'3451', N'21-458712', '1984-05-17', 1, 11, 111, 1, 11, 111, NULL),
    (2, N'Hassan', N'1187', N'34-128745', '1989-11-02', 1, 12, 121, 1, 12, 121, NULL),
    (3, N'Ali', N'872', N'18-552301', '1986-02-20', 1, 13, 131, 1, 13, 131, NULL),
    (4, N'Javad', N'0056218478', N'57-903215', '1996-08-09', 1, 11, 111, 1, 11, 111, NULL),
    (5, N'Karim', N'2210', N'11-207364', '1980-03-28', 1, 14, 141, 1, 14, 141, NULL),
    (6, N'Abbas', N'534', N'26-781509', '1991-06-15', 1, 12, 122, 1, 12, 122, N'Niasar'),
    (7, N'Dariush', N'1932', N'45-319864', '1993-01-11', 4, 41, 411, 1, 11, 111, NULL),
    (8, N'Reza', N'2275180346', N'63-110482', '2001-09-23', 1, 15, 151, 1, 15, 151, NULL),
    (9, N'Vartan', N'647', N'15-640277', '1983-12-04', 1, 15, 151, 1, 11, 111, NULL),
    (10, N'Mostafa', N'1045', N'29-385016', '1987-07-30', 1, 11, 111, 1, 11, 111, NULL);

INSERT demo.Addresses (Id, AddressName) VALUES
    (1, N'No. 18, Bahar Alley, Gandhi St., Tehran'), (2, N'No. 4, Chaharbagh Blvd., Isfahan'),
    (3, N'Unit 9, No. 27, Zand Blvd., Shiraz'), (4, N'No. 61, Shariati St., Tehran'), (5, N'No. 15, Ahmadabad St., Mashhad'),
    (6, N'No. 3, Fin Garden Rd., Kashan'), (7, N'Unit 2, No. 40, Iranzamin St., Tehran'), (8, N'No. 22, Valiasr Sq., Tabriz'),
    (9, N'No. 9, Narmak 45th St., Tehran'), (10, N'No. 76, Jordan St., Tehran');

-- Married employees only; WifeName holds the spouse's full name, WifeJobId a job (SimpleData type 5).
INSERT demo.Families (Id, WifeName, MariageDate, WifeJobId) VALUES
    (1, N'Nasrin Alavi', '2012-06-21', 501), (2, N'Pedram Rahmani', '2015-09-10', 504), (3, N'Maryam Daneshvar', '2014-04-25', 502),
    (5, N'Sima Karbasi', '2006-11-03', 507), (6, N'Hamed Sadri', '2017-02-14', 505), (9, N'Ani Sarkissian', '2010-08-19', 503),
    (10, N'Sina Mohebbi', '2013-05-05', 506);

-- The denomination belongs to the religion (EmployeeService); it is optional.
INSERT demo.ReligionAndSubReligion (Id, ReligionId, SubReligionId) VALUES
    (1, 601, 11), (2, 601, 11), (3, 601, 11), (4, 601, 11), (5, 601, 12), (6, 601, 11), (7, 604, 41), (8, 601, 11), (9, 602, 21),
    (10, 601, NULL);

SET IDENTITY_INSERT demo.CourseStudies ON;
INSERT demo.CourseStudies (Id, Title, EmployeeId) VALUES
    (1, N'B.Sc. Computer Engineering, Sharif University', 1), (2, N'M.Sc. IT Management, University of Tehran', 1),
    (3, N'PMP Certification', 1),
    (4, N'B.A. Accounting, University of Isfahan', 2), (5, N'Certified Management Accountant (CMA)', 2),
    (6, N'B.Sc. Mechanical Engineering, Shiraz University', 3), (7, N'M.Sc. Industrial Engineering', 3),
    (8, N'B.A. Psychology, Allameh Tabataba''i University', 4), (9, N'Human Resource Management Certificate', 4),
    (10, N'B.A. Business Administration, Ferdowsi University', 5), (11, N'MBA, University of Tehran', 5),
    (12, N'Associate Degree in Industrial Electronics', 6), (13, N'ISO 9001 Internal Auditor Course', 6),
    (14, N'B.Sc. Software Engineering, TU Munich', 7), (15, N'AWS Certified Developer - Associate', 7),
    (16, N'B.Sc. Information Technology (in progress)', 8), (17, N'CCNA Routing and Switching', 8),
    (18, N'B.Sc. Industrial Engineering, Tabriz University', 9), (19, N'Lean Six Sigma Green Belt', 9),
    (20, N'B.A. Accounting, Alzahra University', 10), (21, N'M.A. Finance, University of Tehran', 10),
    (22, N'Certified Internal Auditor (CIA)', 10);
SET IDENTITY_INSERT demo.CourseStudies OFF;

-- ===== Evaluation scopes and their evaluation periods (Scope page) =====
-- Year is a Persian year and EvaluationService requires it to be at least the current one, so the periods are those of
-- 1405 that have already ended: spring (turn 1, 1405/01/01-1405/03/31) and summer (turn 2, 1405/04/01-1405/06/31),
-- each followed by evaluation, appeal and notification windows. Title is unique per scope and year, EnTitle overall.
SET IDENTITY_INSERT demo.Scopes ON;
INSERT demo.Scopes (Id, Title, EnTitle) VALUES
    (1, N'Head Office Staff', N'HQ'), (2, N'Production Plant', N'Plant'), (3, N'Sales Branches', N'Branches'),
    (4, N'IT and Digital Services', N'IT'), (5, N'Customer Support Center', N'Support');
SET IDENTITY_INSERT demo.Scopes OFF;

SET IDENTITY_INSERT demo.Evaluations ON;
INSERT demo.Evaluations (Id, ScopeId, Title, EnTitle, [Year], EvaluationTurn, StartDate, EndDate, EvalDateFrom, EvalDateTo,
                         ReviewDateFrom, ReviewDateTo, NotificationDateFrom, NotificationDateTo)
SELECT (s.Id - 1) * 2 + t.Turn, s.Id, t.Season + N' 1405 Performance Review', s.EnTitle + N' - ' + t.Season + N' 1405 Review', 1405,
       t.Turn, t.StartDate, t.EndDate, t.EvalFrom, t.EvalTo, t.ReviewFrom, t.ReviewTo, t.NotifyFrom, t.NotifyTo
FROM demo.Scopes s
CROSS JOIN (VALUES
    (1, N'Spring', '2026-03-21', '2026-06-21', '2026-06-22', '2026-07-06', '2026-07-07', '2026-07-16', '2026-07-18', '2026-07-23'),
    (2, N'Summer', '2026-06-22', '2026-09-22', '2026-09-23', '2026-10-07', '2026-10-08', '2026-10-17', '2026-10-19', '2026-10-24')
) t (Turn, Season, StartDate, EndDate, EvalFrom, EvalTo, ReviewFrom, ReviewTo, NotifyFrom, NotifyTo);
SET IDENTITY_INSERT demo.Evaluations OFF;

COMMIT TRANSACTION;
