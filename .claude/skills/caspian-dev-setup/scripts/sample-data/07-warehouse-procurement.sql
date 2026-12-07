-- Sample data, part 7: Warehouse (wh) and Procurement (pcm) of a manufacturer of gas cookers, water heaters and heaters
-- with a factory in Isfahan, a head office in Tehran and distribution centers in Mashhad, Tabriz and Shiraz.
-- The two modules reference each other (stock documents name suppliers, purchase requests point at goods and goods
-- flows), so one script fills both: warehouse base data, procurement base data, then the documents of both.
-- Validation that shapes this data (Warehouse.Service, Procurement.Service):
--   * names, titles and codes are unique (material locations per stock room, geographic locations per parent);
--   * goods have a code and no barcode pattern: GoodsService treats the two as alternatives, and the code is required;
--   * a city sits under a province and a province under a country; a material location's code starts with its
--     parent's code; goods ordering limits exist only where the goods are placed in that keep center;
--   * procurement item groups, supplier groups and supplying units use code lengths 1, 3, 5, 8 by level and start
--     with the parent's code; a procurement item group is in the supplying scope of one supplier group only;
--   * exactly one document pattern has DocumentType Warehousing (the opening-inventory page reads it with Single);
--     purchase patterns have a PurchaseType, others don't; "Inflection" patterns use relationship instances 0-3 and
--     "Reflex" patterns 4-5; the default base is one of the selected bases;
--   * a supplier evaluation is based on a stock receipt or on nothing, ends after it starts, and scores each
--     indicator within the indicator's minimum and maximum;
--   * telephone numbers: keep centers 11 digits starting with 0; sellers 5-8 digits plus a 3-digit area code.
-- Suppliers are users (pcm.Suppliers.UserId), so this script adds one user per supplier company and two purchasing
-- staff, skipping users that already exist. Like the users in 00-common.sql they have no password.
-- Runs only while every wh and pcm table is empty, so it never mixes with real data.
SET XACT_ABORT ON;
SET NOCOUNT ON;
IF EXISTS (SELECT 1 FROM wh.BarcodePatterns) OR EXISTS (SELECT 1 FROM wh.Branches) OR EXISTS (SELECT 1 FROM wh.DocumentPatterns)
   OR EXISTS (SELECT 1 FROM wh.Goods) OR EXISTS (SELECT 1 FROM wh.GoodsFlow) OR EXISTS (SELECT 1 FROM wh.GoodsOrderings)
   OR EXISTS (SELECT 1 FROM wh.GoodsPlacements) OR EXISTS (SELECT 1 FROM wh.GoodsProperties) OR EXISTS (SELECT 1 FROM wh.InventoryControlAgents)
   OR EXISTS (SELECT 1 FROM wh.KeepCenters) OR EXISTS (SELECT 1 FROM wh.Locations) OR EXISTS (SELECT 1 FROM wh.MaterialLocations)
   OR EXISTS (SELECT 1 FROM wh.MeasurementUnits) OR EXISTS (SELECT 1 FROM wh.ProductClasses) OR EXISTS (SELECT 1 FROM wh.PropertiesList)
   OR EXISTS (SELECT 1 FROM wh.PropertiesOfGoods) OR EXISTS (SELECT 1 FROM wh.ReservationGoods) OR EXISTS (SELECT 1 FROM wh.Reservations)
   OR EXISTS (SELECT 1 FROM wh.StandardChangeUnits) OR EXISTS (SELECT 1 FROM wh.StockFlow) OR EXISTS (SELECT 1 FROM wh.StockRooms)
   OR EXISTS (SELECT 1 FROM wh.SubstituteProducts)
   OR EXISTS (SELECT 1 FROM pcm.EvaluationIndicators) OR EXISTS (SELECT 1 FROM pcm.Policies) OR EXISTS (SELECT 1 FROM pcm.PolicyParameterConditions)
   OR EXISTS (SELECT 1 FROM pcm.PolicyParameters) OR EXISTS (SELECT 1 FROM pcm.PriceInquiries) OR EXISTS (SELECT 1 FROM pcm.PriceInquiriesGoods)
   OR EXISTS (SELECT 1 FROM pcm.ProcurementItem) OR EXISTS (SELECT 1 FROM pcm.ProcurementItemGroups) OR EXISTS (SELECT 1 FROM pcm.ProcurementItemsGrouping)
   OR EXISTS (SELECT 1 FROM pcm.PurchaseRequests) OR EXISTS (SELECT 1 FROM pcm.PurchaseRequestsGoods) OR EXISTS (SELECT 1 FROM pcm.PurchaseTypes)
   OR EXISTS (SELECT 1 FROM pcm.PurchasingSpecialist) OR EXISTS (SELECT 1 FROM pcm.RequestGoodsSuppliers) OR EXISTS (SELECT 1 FROM pcm.Sellers)
   OR EXISTS (SELECT 1 FROM pcm.Services) OR EXISTS (SELECT 1 FROM pcm.SupplierEvaluationDetails) OR EXISTS (SELECT 1 FROM pcm.SupplierEvaluations)
   OR EXISTS (SELECT 1 FROM pcm.SupplierGroupMemberships) OR EXISTS (SELECT 1 FROM pcm.SupplierGroups) OR EXISTS (SELECT 1 FROM pcm.Suppliers)
   OR EXISTS (SELECT 1 FROM pcm.SupplyingScopes) OR EXISTS (SELECT 1 FROM pcm.SupplyingUnits) OR EXISTS (SELECT 1 FROM pcm.SupplyingUnitsMembership)
   OR EXISTS (SELECT 1 FROM pcm.UrgentPurchases)
BEGIN
    PRINT 'Warehouse or Procurement already has data; sample data skipped.';
    RETURN;
END;

DECLARE @Karimi int = (SELECT Id FROM cmn.Users WHERE UserName = N'r.karimi'),
        @Sadeghi int = (SELECT Id FROM cmn.Users WHERE UserName = N'm.sadeghi'),
        @Hosseini int = (SELECT Id FROM cmn.Users WHERE UserName = N'm.hosseini'),
        @RawMaterials int = (SELECT Id FROM acc.AccountingCodes WHERE Code = N'10301'),
        @FinishedGoods int = (SELECT Id FROM acc.AccountingCodes WHERE Code = N'10302'),
        @SpareParts int = (SELECT Id FROM acc.AccountingCodes WHERE Code = N'10303'),
        @Line1 int = (SELECT Id FROM acc.CostCenters WHERE Code = N'11'),
        @Line2 int = (SELECT Id FROM acc.CostCenters WHERE Code = N'12'),
        @Qc int = (SELECT Id FROM acc.CostCenters WHERE Code = N'13'),
        @Maintenance int = (SELECT Id FROM acc.CostCenters WHERE Code = N'14'),
        @SalesTehran int = (SELECT Id FROM acc.CostCenters WHERE Code = N'31'),
        @SalesProvinces int = (SELECT Id FROM acc.CostCenters WHERE Code = N'32'),
        @CentralWarehouse int = (SELECT Id FROM acc.CostCenters WHERE Code = N'41'),
        @Transport int = (SELECT Id FROM acc.CostCenters WHERE Code = N'43');
IF @Karimi IS NULL OR @Sadeghi IS NULL OR @Hosseini IS NULL OR @RawMaterials IS NULL OR @FinishedGoods IS NULL
   OR @SpareParts IS NULL OR @Line1 IS NULL OR @Line2 IS NULL OR @Qc IS NULL OR @Maintenance IS NULL OR @SalesTehran IS NULL
   OR @SalesProvinces IS NULL OR @CentralWarehouse IS NULL OR @Transport IS NULL
BEGIN
    PRINT 'Warehouse and Procurement sample data needs 00-common.sql and 01-accounting.sql first; sample data skipped.';
    RETURN;
END;
BEGIN TRANSACTION;

-- Users: two purchasing staff and one user per supplier company (Name = FName + ' ' + LName).
DECLARE @NewUsers TABLE (UserName nvarchar(50), FName nvarchar(50), LName nvarchar(50), Email nvarchar(50), Mobile nvarchar(50));
INSERT @NewUsers VALUES
    (N'p.alavi', N'Parisa', N'Alavi', N'p.alavi@caspian.example', N'09121234509'),
    (N'k.nouri', N'Kamran', N'Nouri', N'k.nouri@caspian.example', N'09121234510'),
    (N'sup.mobarakeh', N'شرکت', N'فولاد مبارکه اصفهان', N'sales@mobarakeh.example', NULL),
    (N'sup.jam', N'شرکت', N'پتروشیمی جم', N'sales@jampetro.example', NULL),
    (N'sup.pars', N'شرکت', N'صنایع بسته بندی پارس', N'info@parspack.example', NULL),
    (N'sup.gazsooz', N'شرکت', N'گازسوز صنعت', N'sales@gazsooz.example', NULL),
    (N'sup.azar', N'شرکت', N'شیشه نسوز آذر', N'info@azarglass.example', NULL),
    (N'sup.alvan', N'شرکت', N'رنگ پودری الوان', N'sales@alvancoat.example', NULL),
    (N'sup.salehi', N'بازرگانی', N'آهن آلات صالحی', N'salehi.steel@example.com', NULL),
    (N'sup.tarabar', N'شرکت', N'حمل و نقل ایران ترابر', N'ops@irantarabar.example', NULL),
    (N'sup.ningbo', N'شرکت', N'نینگبو ولو (چین)', N'export@ningbovalve.example', NULL),
    (N'sup.bursa', N'شرکت', N'بورسا مشعل (ترکیه)', N'export@bursaburner.example', NULL),
    (N'sup.bearing', N'شرکت', N'بلبرینگ سازی ایران', N'sales@iranbearing.example', NULL),
    (N'sup.kalibr', N'شرکت', N'کالیبراسیون دقیق پارس', N'lab@parscalib.example', NULL);
INSERT cmn.Users (UserName, NormalizedUserName, FName, LName, Email, NormalizedEmail, MobileNumber, PhoneNumber,
                  EmailConfirmed, PhoneNumberConfirmed, TwoFactorEnabled, LockoutEnabled, AccessFailedCount,
                  SecurityStamp, ConcurrencyStamp)
SELECT u.UserName, UPPER(u.UserName), u.FName, u.LName, u.Email, UPPER(u.Email), u.Mobile, u.Mobile,
       1, 0, 0, 1, 0, CONVERT(nvarchar(50), NEWID()), CONVERT(nvarchar(50), NEWID())
FROM @NewUsers u
WHERE NOT EXISTS (SELECT 1 FROM cmn.Users x WHERE x.UserName = u.UserName);
DECLARE @Alavi int = (SELECT Id FROM cmn.Users WHERE UserName = N'p.alavi'),
        @Nouri int = (SELECT Id FROM cmn.Users WHERE UserName = N'k.nouri');

------------------------------------------------------------------------------------------------------------------------
-- Warehouse base data
------------------------------------------------------------------------------------------------------------------------
SET IDENTITY_INSERT wh.Branches ON;
INSERT wh.Branches (Id, Title) VALUES
    (1, N'دفتر مرکزی تهران'), (2, N'کارخانه اصفهان'), (3, N'شعبه مشهد'), (4, N'شعبه تبریز'), (5, N'شعبه شیراز');
SET IDENTITY_INSERT wh.Branches OFF;

-- LocationType: 0 Country, 1 Province, 2 City. Codes: country dialling code, then the province and city numbers.
SET IDENTITY_INSERT wh.Locations ON;
INSERT wh.Locations (Id, ParentId, Title, Code, LocationType) VALUES
    (1, NULL, N'ایران', N'98', 0),
    (2, NULL, N'ترکیه', N'90', 0),
    (3, NULL, N'چین', N'86', 0),
    (11, 1, N'تهران', N'9821', 1),
    (12, 1, N'اصفهان', N'9831', 1),
    (13, 1, N'خراسان رضوی', N'9851', 1),
    (14, 1, N'آذربایجان شرقی', N'9841', 1),
    (15, 1, N'فارس', N'9871', 1),
    (16, 1, N'البرز', N'9826', 1),
    (21, 2, N'استانبول', N'9034', 1),
    (31, 3, N'ژجیانگ', N'8657', 1),
    (101, 11, N'تهران', N'982101', 2),
    (102, 11, N'شهریار', N'982102', 2),
    (103, 11, N'اسلامشهر', N'982103', 2),
    (111, 12, N'اصفهان', N'983101', 2),
    (112, 12, N'کاشان', N'983102', 2),
    (113, 12, N'نجف آباد', N'983103', 2),
    (121, 13, N'مشهد', N'985101', 2),
    (122, 13, N'نیشابور', N'985102', 2),
    (131, 14, N'تبریز', N'984101', 2),
    (132, 14, N'مراغه', N'984102', 2),
    (141, 15, N'شیراز', N'987101', 2),
    (142, 15, N'مرودشت', N'987102', 2),
    (161, 16, N'کرج', N'982601', 2),
    (211, 21, N'استانبول', N'903401', 2),
    (311, 31, N'نینگبو', N'865701', 2);
SET IDENTITY_INSERT wh.Locations OFF;

SET IDENTITY_INSERT wh.BarcodePatterns ON;
INSERT wh.BarcodePatterns (Id, Code, Name) VALUES
    (1, N'EAN13', N'بارکد EAN-13'), (2, N'CODE128', N'بارکد Code 128'), (3, N'QR', N'کد QR'),
    (4, N'DM', N'کد Data Matrix'), (5, N'IRC', N'ایران کد');
SET IDENTITY_INSERT wh.BarcodePatterns OFF;

-- MeasurementDimension: 0 Weight, 1 Volume, 2 Meterage, 3 Other (count), 4 Time, 5 Energy. ActiveStatus 0 = enabled.
SET IDENTITY_INSERT wh.MeasurementUnits ON;
INSERT wh.MeasurementUnits (Id, Name, MeasurementDimension, ShortName, ActiveStatus) VALUES
    (1, N'کیلوگرم', 0, N'kg', 0), (2, N'تن', 0, N't', 0), (3, N'گرم', 0, N'g', 0),
    (4, N'لیتر', 1, N'L', 0), (5, N'متر مربع', 2, N'm2', 0), (6, N'متر', 2, N'm', 0),
    (7, N'عدد', 3, N'pcs', 0), (8, N'بسته', 3, N'pack', 0), (9, N'کارتن', 3, N'ctn', 0),
    (10, N'دستگاه', 3, N'set', 0), (11, N'ساعت', 4, N'h', 0), (12, N'کیلووات ساعت', 5, N'kWh', 0),
    (13, N'رول', 3, N'roll', 0), (14, N'جین', 3, N'dz', 1);
SET IDENTITY_INSERT wh.MeasurementUnits OFF;

SET IDENTITY_INSERT wh.StandardChangeUnits ON;
INSERT wh.StandardChangeUnits (Id, Name, MainUnitId, OtherUnitId, Rate) VALUES
    (1, N'تن به کیلوگرم', 2, 1, 1000), (2, N'کیلوگرم به گرم', 1, 3, 1000), (3, N'کارتن به عدد', 9, 7, 12),
    (4, N'بسته به عدد', 8, 7, 100), (5, N'رول به متر', 13, 6, 50), (6, N'جین به عدد', 14, 7, 12);
SET IDENTITY_INSERT wh.StandardChangeUnits OFF;

-- PricingMethod: 0 Average, 1 FIFO, 2 LIFO, 3 Specific identification.
SET IDENTITY_INSERT wh.ProductClasses ON;
INSERT wh.ProductClasses (Id, Code, Name, PricingMethod) VALUES
    (1, N'10', N'مواد اولیه فلزی', 0), (2, N'20', N'مواد اولیه پلیمری', 1), (3, N'30', N'قطعات خریدنی', 0),
    (4, N'40', N'مواد بسته بندی', 1), (5, N'50', N'محصولات و نیمه ساخته ها', 0), (6, N'60', N'قطعات یدکی و لوازم فنی', 3),
    (7, N'70', N'ملزومات مصرفی', 1), (8, N'80', N'رنگ و مواد شیمیایی', 2);
SET IDENTITY_INSERT wh.ProductClasses OFF;

-- GoodsNature: 0 Raw material, 1 Final product, 2 Half-made, 4 Others.
-- GoodsType (flags): 1 Purchased, 2 Salable, 4 Construction, 8 Out-of-stock item. ReservationLevel: 0 none, 1 Stock room, 2 Keep center.
SET IDENTITY_INSERT wh.Goods ON;
INSERT wh.Goods (Id, BarcodePatternId, Code, Name, MeasurementUnitId, ProductClassId, GoodsNature, GoodsType, ReservationLevel,
                 ReserveBaseOnControl, SuspendedInIncoming, SuspendedInOutcoming, IsActive) VALUES
    (1, NULL, N'10001', N'ورق فولادی سرد 0.8 میلیمتر', 1, 1, 0, 1, 1, 1, 0, 0, 1),
    (2, NULL, N'10002', N'ورق فولادی گالوانیزه 1 میلیمتر', 1, 1, 0, 1, 1, 1, 0, 0, 1),
    (3, NULL, N'10003', N'لوله فولادی نیم اینچ', 6, 1, 0, 1, 1, 0, 0, 0, 1),
    (4, NULL, N'20001', N'گرانول پلی پروپیلن', 1, 2, 0, 1, 2, 0, 0, 0, 1),
    (5, NULL, N'20002', N'گرانول ABS', 1, 2, 0, 1, 2, 0, 0, 0, 1),
    (6, NULL, N'30001', N'شیر گاز اجاق', 7, 3, 0, 1, 1, 1, 0, 0, 1),
    (7, NULL, N'30002', N'مشعل برنجی', 7, 3, 0, 1, 1, 1, 0, 0, 1),
    (8, NULL, N'30003', N'شیشه نسوز درب فر', 7, 3, 0, 1, 1, 0, 0, 0, 1),
    (9, NULL, N'30004', N'ترموکوپل ایمنی', 7, 3, 0, 1, 1, 0, 0, 0, 1),
    (10, NULL, N'30005', N'شیر گاز مدل قدیم', 7, 3, 0, 1, NULL, 0, 1, 0, 0),
    (11, NULL, N'40001', N'کارتن پنج لایه اجاق گاز', 7, 4, 4, 1, 0, 0, 0, 0, 1),
    (12, NULL, N'40002', N'فوم بسته بندی', 7, 4, 4, 1, 0, 0, 0, 0, 1),
    (13, NULL, N'40003', N'نوار چسب پهن', 13, 4, 4, 1, 0, 0, 0, 0, 1),
    (14, NULL, N'50001', N'اجاق گاز رومیزی پنج شعله', 10, 5, 1, 6, 1, 1, 0, 0, 1),
    (15, NULL, N'50002', N'اجاق گاز فردار مبله', 10, 5, 1, 6, 1, 1, 0, 0, 1),
    (16, NULL, N'50003', N'آبگرمکن دیواری گازی', 10, 5, 1, 6, 2, 1, 0, 0, 1),
    (17, NULL, N'50004', N'بخاری گازی 12000', 10, 5, 1, 6, 1, 0, 0, 0, 1),
    (18, NULL, N'50101', N'بدنه نیمه ساخته اجاق گاز', 7, 5, 2, 4, 0, 0, 0, 0, 1),
    (19, NULL, N'60001', N'بلبرینگ 6205', 7, 6, 4, 1, 1, 0, 0, 0, 1),
    (20, NULL, N'60002', N'روغن هیدرولیک 68', 4, 6, 4, 1, 1, 0, 0, 0, 1),
    (21, NULL, N'60003', N'تسمه پروانه A42', 7, 6, 4, 1, 1, 0, 0, 0, 1),
    (22, NULL, N'70001', N'الکترود جوشکاری 2.5', 1, 7, 4, 1, 0, 0, 0, 0, 1),
    (23, NULL, N'70002', N'دستکش کار', 7, 7, 4, 9, 0, 0, 0, 0, 1),
    (24, NULL, N'80001', N'رنگ پودری الکترواستاتیک سفید', 1, 8, 0, 1, 1, 0, 0, 0, 1),
    (25, NULL, N'80002', N'تینر فوری', 4, 8, 0, 1, 1, 0, 0, 1, 1);
SET IDENTITY_INSERT wh.Goods OFF;

SET IDENTITY_INSERT wh.SubstituteProducts ON;
INSERT wh.SubstituteProducts (Id, GoodsId, SubstituteGoodsId, Rate, DuplicateRelation) VALUES
    (1, 1, 2, 1.000, 1), (2, 4, 5, 1.100, 0), (3, 6, 10, 1.000, 0);
SET IDENTITY_INSERT wh.SubstituteProducts OFF;

-- PropertyType: 0 Number, 1 Date, 2 Yes/No, 3 Text, 4 Fixed list. FixLength stays NULL unless the length is fixed.
SET IDENTITY_INSERT wh.GoodsProperties ON;
INSERT wh.GoodsProperties (Id, Name, PropertyType, MinimumValue, MaximumValue, NumberDigit, MaxLength, FixLength, Length) VALUES
    (1, N'ضخامت (میلیمتر)', 0, 0.10, 50.00, 2, NULL, NULL, NULL),
    (2, N'رنگ', 4, NULL, NULL, NULL, NULL, NULL, NULL),
    (3, N'تاریخ انقضا', 1, NULL, NULL, NULL, NULL, NULL, NULL),
    (4, N'قابل بازیافت', 2, NULL, NULL, NULL, NULL, NULL, NULL),
    (5, N'شماره استاندارد ملی', 3, NULL, NULL, NULL, 20, NULL, NULL),
    (6, N'شناسه ایران کد', 3, NULL, NULL, NULL, NULL, 1, 16),
    (7, N'وزن خالص (کیلوگرم)', 0, 0.00, 500.00, 1, NULL, NULL, NULL),
    (8, N'کشور سازنده', 4, NULL, NULL, NULL, NULL, NULL, NULL);
SET IDENTITY_INSERT wh.GoodsProperties OFF;

SET IDENTITY_INSERT wh.PropertiesList ON;
INSERT wh.PropertiesList (Id, Name, GoodsPropertyId) VALUES
    (1, N'سفید', 2), (2, N'مشکی', 2), (3, N'استیل', 2), (4, N'کرم', 2),
    (5, N'ایران', 8), (6, N'چین', 8), (7, N'ترکیه', 8), (8, N'آلمان', 8);
SET IDENTITY_INSERT wh.PropertiesList OFF;

SET IDENTITY_INSERT wh.PropertiesOfGoods ON;
INSERT wh.PropertiesOfGoods (Id, GoodsPropertiesId, GoodsId, BooleanField, StringField, NumericField, DateField, PropertyListIdField) VALUES
    (1, 1, 1, NULL, NULL, 0.80, NULL, NULL),
    (2, 8, 1, NULL, NULL, NULL, NULL, 5),
    (3, 1, 2, NULL, NULL, 1.00, NULL, NULL),
    (4, 8, 2, NULL, NULL, NULL, NULL, 5),
    (5, 8, 5, NULL, NULL, NULL, NULL, 6),
    (6, 8, 7, NULL, NULL, NULL, NULL, 7),
    (7, 2, 14, NULL, NULL, NULL, NULL, 3),
    (8, 7, 14, NULL, NULL, 18.5, NULL, NULL),
    (9, 5, 14, NULL, N'ISIRI 4', NULL, NULL, NULL),
    (10, 6, 14, NULL, N'2811850500170041', NULL, NULL, NULL),
    (11, 4, 14, 1, NULL, NULL, NULL, NULL),
    (12, 2, 15, NULL, NULL, NULL, NULL, 1),
    (13, 7, 15, NULL, NULL, 42.0, NULL, NULL),
    (14, 6, 15, NULL, N'2811850500170058', NULL, NULL, NULL),
    (15, 2, 16, NULL, NULL, NULL, NULL, 1),
    (16, 7, 16, NULL, NULL, 21.0, NULL, NULL),
    (17, 5, 16, NULL, N'ISIRI 1228', NULL, NULL, NULL),
    (18, 2, 17, NULL, NULL, NULL, NULL, 4),
    (19, 7, 17, NULL, NULL, 14.0, NULL, NULL),
    (20, 3, 24, NULL, NULL, NULL, '2026-09-30', NULL),
    (21, 4, 24, 0, NULL, NULL, NULL, NULL),
    (22, 3, 25, NULL, NULL, NULL, '2026-06-30', NULL);
SET IDENTITY_INSERT wh.PropertiesOfGoods OFF;

SET IDENTITY_INSERT wh.InventoryControlAgents ON;
INSERT wh.InventoryControlAgents (Id, GoodsPropertiesId, Title, ActiveStatus, CombinedInventory) VALUES
    (1, 2, N'کنترل موجودی بر اساس رنگ', 0, 0),
    (2, 3, N'کنترل موجودی بر اساس تاریخ انقضا', 0, 0),
    (3, 1, N'کنترل موجودی بر اساس ضخامت', 0, 1),
    (4, 8, N'کنترل موجودی بر اساس کشور سازنده', 1, 0);
SET IDENTITY_INSERT wh.InventoryControlAgents OFF;

SET IDENTITY_INSERT wh.KeepCenters ON;
INSERT wh.KeepCenters (Id, Code, Name, LocationId, Tell, BranchId, PostCode, Address) VALUES
    (1, N'01', N'مرکز نگهداری کارخانه اصفهان', 111, N'03133456789', 2, N'8159643111', N'اصفهان، شهرک صنعتی محمودآباد، خیابان 12، پلاک 45'),
    (2, N'02', N'مرکز نگهداری تهران', 101, N'02144556677', 1, N'1399813511', N'تهران، جاده مخصوص کرج، کیلومتر 9، خیابان 6، پلاک 18'),
    (3, N'03', N'مرکز توزیع مشهد', 121, N'05138765432', 3, N'9188174311', N'مشهد، بزرگراه آسیایی، شهرک صنعتی توس، فاز 2'),
    (4, N'04', N'مرکز توزیع تبریز', 131, N'04133221100', 4, N'5137715111', N'تبریز، جاده آذرشهر، شهرک صنعتی شهید سلیمی، خیابان 4'),
    (5, N'05', N'مرکز توزیع شیراز', 141, N'07136543210', 5, N'7158114911', N'شیراز، شهرک صنعتی بزرگ، بلوار پنجم، پلاک 210');
SET IDENTITY_INSERT wh.KeepCenters OFF;

SET IDENTITY_INSERT wh.StockRooms ON;
INSERT wh.StockRooms (Id, Code, Title, KeepCenterId, ManagerId, BranchId, MemberOfMiddlePart, MemberInManyParts) VALUES
    (1, N'0101', N'انبار مواد اولیه', 1, @Karimi, 2, 0, 1),
    (2, N'0102', N'انبار قطعات خریدنی', 1, @Karimi, 2, 0, 1),
    (3, N'0103', N'انبار محصول نهایی', 1, @Sadeghi, 2, 1, 0),
    (4, N'0104', N'انبار قطعات یدکی', 1, @Sadeghi, 2, 0, 0),
    (5, N'0105', N'انبار ضایعات', 1, NULL, 2, 0, 0),
    (6, N'0201', N'انبار مرکزی تهران', 2, @Sadeghi, 1, 1, 1),
    (7, N'0301', N'انبار توزیع مشهد', 3, NULL, 3, 1, 0),
    (8, N'0401', N'انبار توزیع تبریز', 4, NULL, 4, 1, 0),
    (9, N'0501', N'انبار توزیع شیراز', 5, NULL, 5, 1, 0);
SET IDENTITY_INSERT wh.StockRooms OFF;

-- Halls, shelves and rows inside stock rooms; a child's code extends its parent's code.
SET IDENTITY_INSERT wh.MaterialLocations ON;
INSERT wh.MaterialLocations (Id, Title, Code, StockroomId, ParentLocationId) VALUES
    (1, N'سالن A - فلزات', N'A', 1, NULL), (2, N'قفسه A01', N'A01', 1, 1), (3, N'قفسه A02', N'A02', 1, 1),
    (4, N'سالن B - پلیمر و رنگ', N'B', 1, NULL), (5, N'قفسه B01', N'B01', 1, 4), (6, N'قفسه B02', N'B02', 1, 4),
    (7, N'سالن قطعات', N'A', 2, NULL), (8, N'قفسه A01', N'A01', 2, 7), (9, N'قفسه A02', N'A02', 2, 7),
    (10, N'سالن بسته بندی', N'B', 2, NULL),
    (11, N'محوطه محصولات', N'P', 3, NULL), (12, N'ردیف P01', N'P01', 3, 11), (13, N'ردیف P02', N'P02', 3, 11),
    (14, N'سالن اصلی', N'T', 6, NULL), (15, N'ردیف T01', N'T01', 6, 14), (16, N'ردیف T02', N'T02', 6, 14);
SET IDENTITY_INSERT wh.MaterialLocations OFF;

SET IDENTITY_INSERT wh.GoodsPlacements ON;
INSERT wh.GoodsPlacements (Id, GoodsId, StockRoomId, LocationId) VALUES
    (1, 1, 1, 2), (2, 2, 1, 3), (3, 3, 1, 3), (4, 4, 1, 5), (5, 5, 1, 5), (6, 24, 1, 6), (7, 25, 1, 6),
    (8, 6, 2, 8), (9, 7, 2, 8), (10, 8, 2, 9), (11, 9, 2, 9), (12, 10, 2, 9), (13, 11, 2, 10), (14, 12, 2, 10), (15, 13, 2, 10),
    (16, 14, 3, 12), (17, 15, 3, 12), (18, 16, 3, 13), (19, 17, 3, 13), (20, 18, 3, NULL),
    (21, 19, 4, NULL), (22, 20, 4, NULL), (23, 21, 4, NULL), (24, 22, 4, NULL), (25, 23, 4, NULL),
    (26, 14, 6, 15), (27, 15, 6, 15), (28, 16, 6, 16), (29, 17, 6, 16),
    (30, 14, 7, NULL), (31, 15, 7, NULL), (32, 16, 7, NULL),
    (33, 14, 8, NULL), (34, 17, 8, NULL),
    (35, 14, 9, NULL), (36, 16, 9, NULL);
SET IDENTITY_INSERT wh.GoodsPlacements OFF;

SET IDENTITY_INSERT wh.GoodsOrderings ON;
INSERT wh.GoodsOrderings (Id, GoodsId, KeepCenterId, MinimumInventory, MaximumInventory, OrderingPoint, EconomicOrder, ConsumeUltimate) VALUES
    (1, 1, 1, 5000, 40000, 10000, 20000, 30),
    (2, 2, 1, 3000, 25000, 6000, 12000, 30),
    (3, 4, 1, 2000, 15000, 4000, 8000, 20),
    (4, 6, 1, 500, 5000, 1000, 2000, 15),
    (5, 7, 1, 500, 5000, 1000, 2000, 15),
    (6, 11, 1, 300, 3000, 600, 1500, 10),
    (7, 24, 1, 200, 2000, 400, 800, 20),
    (8, 19, 1, 10, 60, 15, 30, NULL),
    (9, 14, 2, 20, 200, 40, 100, NULL),
    (10, 16, 2, 10, 120, 25, 60, NULL);
SET IDENTITY_INSERT wh.GoodsOrderings OFF;

-- DocumentType: 0 Purchase, 1 Sale, 2 Produce, 3 Consignment, 4 Consume, 5 Waste, 6 Transfer, 7 Warehousing.
-- PurchaseType: 0 Internal, 1 External. InOutType: 0 In, 1 Out. InventoryImpactType: 0 Persist, 1 Temporary, 2 Waste.
-- DocumentRelationshipType 0 Inflection with instance 0-3, 1 Reflex with instance 4 (return to supplier) or 5 (return from use).
-- DocumentBases (flags): 1 Temporary document, 2 Input permission.
SET IDENTITY_INSERT wh.DocumentPatterns ON;
INSERT wh.DocumentPatterns (Id, Code, Title, DocumentType, PurchaseType, InOutType, InventoryImpactType, RowsCount,
                            FromStockRoomFieldName, HasToStockRoom, ToStockRoomFieldName, HasReceiverIssuer, ReceiverIssuerFieldName,
                            DocumentRelationshipType, DocumentRelationshipInstance, ActiveStatus, DocumentBases, DefaultBase,
                            GoodsType, HasOtherParty, HasContractNo) VALUES
    (1, N'101', N'رسید خرید داخلی', 0, 0, 0, 0, 50, N'انبار تحویل گیرنده', 0, NULL, 1, N'تحویل دهنده', 0, 3, 0, 3, 2, 1, 1, 1),
    (2, N'102', N'رسید خرید خارجی', 0, 1, 0, 0, 100, N'انبار تحویل گیرنده', 0, NULL, 1, N'ترخیص کار', 0, 3, 0, 3, 2, 1, 1, 1),
    (3, N'103', N'برگشت به خرید', 0, 0, 1, 0, 20, N'انبار تحویل دهنده', 0, NULL, 1, N'تحویل گیرنده', 1, 4, 0, 1, 1, 1, 1, 0),
    (4, N'201', N'حواله فروش', 1, NULL, 1, 0, 50, N'انبار تحویل دهنده', 0, NULL, 1, N'تحویل گیرنده', 0, 2, 0, 1, 1, 2, 1, 0),
    (5, N'301', N'رسید محصول تولیدی', 2, NULL, 0, 0, 30, N'انبار تحویل گیرنده', 0, NULL, 0, NULL, 0, 1, 0, 1, 1, 4, 1, 0),
    (6, N'401', N'حواله مصرف تولید', 4, NULL, 1, 0, 50, N'انبار تحویل دهنده', 0, NULL, 1, N'تحویل گیرنده', 0, 0, 0, 1, 1, 1, 1, 0),
    (7, N'402', N'برگشت از مصرف', 4, NULL, 0, 0, 20, N'انبار تحویل گیرنده', 0, NULL, 1, N'تحویل دهنده', 1, 5, 0, 1, 1, 1, 1, 0),
    (8, N'501', N'حواله ضایعات', 5, NULL, 1, 2, 20, N'انبار تحویل دهنده', 0, NULL, 0, NULL, 0, 0, 0, 1, 1, 1, 0, 0),
    (9, N'601', N'حواله انتقال بین انبار', 6, NULL, 1, 0, 50, N'انبار مبدا', 1, N'انبار مقصد', 0, NULL, 0, 2, 0, 1, 1, 6, 0, 0),
    (10, N'602', N'رسید انتقال بین انبار', 6, NULL, 0, 0, 50, N'انبار مقصد', 1, N'انبار مبدا', 0, NULL, 0, 3, 0, 1, 1, 6, 0, 0),
    (11, N'701', N'موجودی اول دوره', 7, NULL, 0, 0, 500, N'انبار', 0, NULL, 0, NULL, 0, 3, 0, 1, 1, 7, 0, 0),
    (12, N'801', N'رسید کالای امانی', 3, NULL, 0, 1, 30, N'انبار تحویل گیرنده', 0, NULL, 1, N'تحویل دهنده', 0, 3, 1, 1, 1, 1, 1, 1);
SET IDENTITY_INSERT wh.DocumentPatterns OFF;

------------------------------------------------------------------------------------------------------------------------
-- Procurement base data
------------------------------------------------------------------------------------------------------------------------
-- ActivityType: 0 Internal, 1 External.
SET IDENTITY_INSERT pcm.Suppliers ON;
INSERT pcm.Suppliers (Id, Code, UserId, StartDate, ActivityType, IsActive, Description)
SELECT s.Id, s.Code, u.Id, s.StartDate, s.ActivityType, s.IsActive, s.Description
FROM (VALUES
    (1, N'1001', N'sup.mobarakeh', CAST('2023-04-10' AS date), 0, 1, N'تامین کننده اصلی ورق فولادی، قرارداد سالانه'),
    (2, N'1002', N'sup.jam', '2023-06-01', 0, 1, N'گرانول پلی پروپیلن و ABS'),
    (3, N'1003', N'sup.pars', '2023-09-15', 0, 1, N'کارتن، فوم و نوار چسب بسته بندی'),
    (4, N'1004', N'sup.gazsooz', '2024-01-20', 0, 1, N'شیر گاز، مشعل و ترموکوپل'),
    (5, N'1005', N'sup.azar', '2024-03-05', 0, 1, N'شیشه نسوز درب فر'),
    (6, N'1006', N'sup.alvan', '2024-05-12', 0, 1, N'رنگ پودری الکترواستاتیک و تینر'),
    (7, N'1007', N'sup.salehi', '2024-08-01', 0, 0, N'به دلیل تاخیرهای مکرر، همکاری متوقف شده است'),
    (8, N'1008', N'sup.tarabar', '2024-02-14', 0, 1, N'حمل جاده ای و امور ترخیص'),
    (9, N'1009', N'sup.ningbo', '2024-10-01', 1, 1, N'قطعات یدکی و شیرآلات وارداتی'),
    (10, N'1010', N'sup.bursa', '2025-01-18', 1, 1, N'مشعل و قطعات اجاق گاز'),
    (11, N'1011', N'sup.bearing', '2023-11-11', 0, 1, N'بلبرینگ و قطعات انتقال قدرت'),
    (12, N'1012', N'sup.kalibr', '2025-02-01', 0, 1, N'کالیبراسیون و آزمایش مواد')
) s (Id, Code, UserName, StartDate, ActivityType, IsActive, Description)
JOIN cmn.Users u ON u.UserName = s.UserName;
SET IDENTITY_INSERT pcm.Suppliers OFF;

-- CodingLevels: 0 = level 1 (code length 1), 1 = level 2 (3), 2 = level 3 (5), 3 = level 4 (8).
SET IDENTITY_INSERT pcm.SupplierGroups ON;
INSERT pcm.SupplierGroups (Id, Code, Name, ParentGroupId, CodingLevels) VALUES
    (1, N'1', N'تامین کنندگان داخلی', NULL, 0),
    (2, N'101', N'تولیدکنندگان فولاد', 1, 1),
    (3, N'102', N'پتروشیمی و مواد شیمیایی', 1, 1),
    (4, N'103', N'تامین کنندگان قطعات', 1, 1),
    (5, N'104', N'شرکت های خدماتی', 1, 1),
    (6, N'105', N'تامین کنندگان بسته بندی', 1, 1),
    (7, N'2', N'تامین کنندگان خارجی', NULL, 0),
    (8, N'201', N'تامین کنندگان چینی', 7, 1),
    (9, N'202', N'تامین کنندگان ترکیه', 7, 1);
SET IDENTITY_INSERT pcm.SupplierGroups OFF;

SET IDENTITY_INSERT pcm.SupplierGroupMemberships ON;
INSERT pcm.SupplierGroupMemberships (Id, SupplierId, SupplierGroupId) VALUES
    (1, 1, 2), (2, 7, 2), (3, 2, 3), (4, 6, 3), (5, 4, 4), (6, 5, 4), (7, 11, 4),
    (8, 8, 5), (9, 12, 5), (10, 3, 6), (11, 9, 8), (12, 10, 9);
SET IDENTITY_INSERT pcm.SupplierGroupMemberships OFF;

SET IDENTITY_INSERT pcm.Services ON;
INSERT pcm.Services (Id, Code, Name, MeasurementUnitId) VALUES
    (1, N'S01', N'حمل و نقل جاده ای', 2),
    (2, N'S02', N'تعمیر و نگهداری ماشین آلات', 11),
    (3, N'S03', N'کالیبراسیون تجهیزات اندازه گیری', 7),
    (4, N'S04', N'آزمایش کیفیت مواد اولیه', 7),
    (5, N'S05', N'نظافت صنعتی', 11),
    (6, N'S06', N'آموزش ایمنی و آتش نشانی', 11),
    (7, N'S07', N'اجاره جرثقیل', 11),
    (8, N'S08', N'ترخیص کالا از گمرک', 7);
SET IDENTITY_INSERT pcm.Services OFF;

-- ProcurementItemType: 0 Goods, 1 Service. Goods 10 (old valve model) is inactive, so it is not a procurement item.
SET IDENTITY_INSERT pcm.ProcurementItem ON;
INSERT pcm.ProcurementItem (Id, ProcurementItemType, GoodsId, ServiceId, ISActive) VALUES
    (1, 0, 1, NULL, 1), (2, 0, 2, NULL, 1), (3, 0, 3, NULL, 1), (4, 0, 4, NULL, 1), (5, 0, 5, NULL, 1),
    (6, 0, 6, NULL, 1), (7, 0, 7, NULL, 1), (8, 0, 8, NULL, 1), (9, 0, 9, NULL, 1), (10, 0, 11, NULL, 1),
    (11, 0, 12, NULL, 1), (12, 0, 13, NULL, 1), (13, 0, 19, NULL, 1), (14, 0, 20, NULL, 1), (15, 0, 21, NULL, 1),
    (16, 0, 22, NULL, 1), (17, 0, 23, NULL, 1), (18, 0, 24, NULL, 1), (19, 0, 25, NULL, 1),
    (20, 1, NULL, 1, 1), (21, 1, NULL, 2, 1), (22, 1, NULL, 3, 1), (23, 1, NULL, 4, 1),
    (24, 1, NULL, 5, 1), (25, 1, NULL, 6, 1), (26, 1, NULL, 7, 0), (27, 1, NULL, 8, 1);
SET IDENTITY_INSERT pcm.ProcurementItem OFF;

SET IDENTITY_INSERT pcm.ProcurementItemGroups ON;
INSERT pcm.ProcurementItemGroups (Id, Code, Name, ParentGroupId, CodingLevels) VALUES
    (1, N'1', N'مواد اولیه', NULL, 0),
    (2, N'101', N'مواد اولیه فلزی', 1, 1),
    (3, N'102', N'مواد اولیه پلیمری', 1, 1),
    (4, N'103', N'رنگ و مواد شیمیایی', 1, 1),
    (5, N'2', N'قطعات و ملزومات', NULL, 0),
    (6, N'201', N'قطعات خریدنی محصول', 5, 1),
    (7, N'202', N'قطعات یدکی ماشین آلات', 5, 1),
    (8, N'203', N'مواد بسته بندی', 5, 1),
    (9, N'204', N'ملزومات مصرفی تولید', 5, 1),
    (10, N'3', N'خدمات', NULL, 0),
    (11, N'301', N'خدمات فنی و تعمیرات', 10, 1),
    (12, N'302', N'خدمات حمل و ترخیص', 10, 1),
    (13, N'303', N'خدمات آموزشی و آزمایشگاهی', 10, 1),
    (14, N'10101', N'ورق فولادی', 2, 2),
    (15, N'10102', N'لوله و پروفیل فولادی', 2, 2);
SET IDENTITY_INSERT pcm.ProcurementItemGroups OFF;

SET IDENTITY_INSERT pcm.ProcurementItemsGrouping ON;
INSERT pcm.ProcurementItemsGrouping (Id, ProcurementItemId, ProcurementItemGroupId) VALUES
    (1, 1, 14), (2, 2, 14), (3, 3, 15), (4, 4, 3), (5, 5, 3), (6, 6, 6), (7, 7, 6), (8, 8, 6), (9, 9, 6),
    (10, 10, 8), (11, 11, 8), (12, 12, 8), (13, 13, 7), (14, 14, 7), (15, 15, 7), (16, 16, 9), (17, 17, 9),
    (18, 18, 4), (19, 19, 4), (20, 20, 12), (21, 21, 11), (22, 22, 13), (23, 23, 13), (24, 24, 11),
    (25, 25, 13), (26, 26, 11), (27, 27, 12);
SET IDENTITY_INSERT pcm.ProcurementItemsGrouping OFF;

SET IDENTITY_INSERT pcm.SupplyingScopes ON;
INSERT pcm.SupplyingScopes (Id, SupplierGroupId, ProcurementItemGroupId, ProcurementItemId) VALUES
    (1, 2, 2, NULL), (2, 3, 3, NULL), (3, 3, 4, NULL), (4, 4, 6, NULL), (5, 8, 7, NULL),
    (6, 6, 8, NULL), (7, 9, 9, NULL), (8, 5, 11, NULL), (9, 5, 12, NULL), (10, 5, 13, NULL);
SET IDENTITY_INSERT pcm.SupplyingScopes OFF;

SET IDENTITY_INSERT pcm.PurchasingSpecialist ON;
INSERT pcm.PurchasingSpecialist (Id, Code, UserId, IsActive, Description) VALUES
    (1, N'01', @Hosseini, 1, N'کارشناس ارشد خرید مواد اولیه'),
    (2, N'02', @Sadeghi, 1, N'خرید قطعات یدکی و لوازم فنی'),
    (3, N'03', @Alavi, 1, N'خرید خارجی و امور گمرکی'),
    (4, N'04', @Nouri, 1, N'خرید خدمات و ملزومات مصرفی');
SET IDENTITY_INSERT pcm.PurchasingSpecialist OFF;

SET IDENTITY_INSERT pcm.SupplyingUnits ON;
INSERT pcm.SupplyingUnits (Id, Code, Title, BranchId, ManagerId, Description, CodingLevels, ParentUnitId) VALUES
    (1, N'1', N'مدیریت تامین و تدارکات', 1, @Hosseini, N'برنامه ریزی و نظارت بر کلیه خریدهای شرکت', 0, NULL),
    (2, N'101', N'واحد خرید داخلی', 1, @Hosseini, N'خرید مواد اولیه، قطعات و خدمات از تامین کنندگان داخلی', 1, 1),
    (3, N'102', N'واحد خرید خارجی', 1, @Alavi, N'واردات قطعات و ماشین آلات، گشایش اعتبار اسنادی و ترخیص', 1, 1),
    (4, N'103', N'واحد تدارکات کارخانه', 2, @Sadeghi, N'خریدهای جزئی و فوری کارخانه اصفهان', 1, 1),
    (5, N'10101', N'کارگروه خرید مواد اولیه', 1, @Hosseini, N'ورق فولادی، گرانول و رنگ', 2, 2),
    (6, N'10102', N'کارگروه خرید قطعات و خدمات', 1, @Nouri, N'قطعات خریدنی محصول، بسته بندی و خدمات فنی', 2, 2),
    (7, N'2', N'تدارکات شعب', NULL, NULL, N'خریدهای محلی شعب فروش', 0, NULL),
    (8, N'201', N'تدارکات شعبه مشهد', 3, NULL, NULL, 1, 7),
    (9, N'202', N'تدارکات شعبه تبریز', 4, NULL, NULL, 1, 7);
SET IDENTITY_INSERT pcm.SupplyingUnits OFF;

SET IDENTITY_INSERT pcm.SupplyingUnitsMembership ON;
INSERT pcm.SupplyingUnitsMembership (Id, SupplyingUnitId, PurchasingSpecialistId) VALUES
    (1, 2, 1), (2, 2, 4), (3, 3, 3), (4, 4, 2), (5, 5, 1), (6, 6, 4), (7, 6, 2), (8, 8, 4), (9, 9, 2);
SET IDENTITY_INSERT pcm.SupplyingUnitsMembership OFF;

-- PurchaseProcessType: 0 Detail (small purchase), 1 Inquiry.
SET IDENTITY_INSERT pcm.PurchaseTypes ON;
INSERT pcm.PurchaseTypes (Id, Code, Title, PurchaseProcessType, Description, IsActive) VALUES
    (1, N'01', N'خرید جزئی', 0, N'خرید با مبلغ کمتر از نصاب معاملات کوچک', 1),
    (2, N'02', N'خرید استعلامی', 1, N'خرید با استعلام کتبی از حداقل سه تامین کننده', 1),
    (3, N'03', N'خرید متوسط', 1, N'خرید در نصاب معاملات متوسط با تایید کمیسیون معاملات', 1),
    (4, N'04', N'خرید عمده (مناقصه)', 1, N'خرید در نصاب معاملات بزرگ از طریق برگزاری مناقصه', 1),
    (5, N'05', N'خرید خارجی', 1, N'واردات با ثبت سفارش و گشایش اعتبار اسنادی', 1),
    (6, N'06', N'خرید از محل تنخواه', 0, N'خرید نقدی فوری از محل تنخواه گردان', 0);
SET IDENTITY_INSERT pcm.PurchaseTypes OFF;

SET IDENTITY_INSERT pcm.UrgentPurchases ON;
INSERT pcm.UrgentPurchases (Id, Title, IsActive) VALUES
    (1, N'عادی', 1), (2, N'فوری', 1), (3, N'خیلی فوری', 1), (4, N'اضطراری (توقف خط تولید)', 1), (5, N'فوری ویژه مدیریت', 0);
SET IDENTITY_INSERT pcm.UrgentPurchases OFF;

-- IndicatorType: 0 Quantitative, 1 Qualitative. EffectingType: 0 Primary, 1 With basis.
SET IDENTITY_INSERT pcm.EvaluationIndicators ON;
INSERT pcm.EvaluationIndicators (Id, Title, IndicatorType, EffectingType, Minimum, Maximum, Factor) VALUES
    (1, N'کیفیت کالا', 1, 0, 0, 10, 3.000),
    (2, N'تحویل به موقع', 0, 0, 0, 10, 2.500),
    (3, N'قیمت رقابتی', 0, 0, 0, 10, 2.000),
    (4, N'خدمات پس از فروش', 1, 1, 0, 5, 1.000),
    (5, N'شرایط پرداخت', 0, 1, 0, 5, 1.500),
    (6, N'گواهینامه های کیفیت', 1, 0, 0, 5, 1.000);
SET IDENTITY_INSERT pcm.EvaluationIndicators OFF;

-- PolicyParameterProperty: 0 Document source, 2 Supplying unit, 3 Payment method, 4 Procurement item, 5 Item source,
-- 6 Supplier, 7 Supplier activity type.
SET IDENTITY_INSERT pcm.PolicyParameters ON;
INSERT pcm.PolicyParameters (Id, Title, Property) VALUES
    (1, N'منبع سند', 0), (2, N'واحد تامین', 2), (3, N'روش پرداخت', 3), (4, N'قلم خریدنی', 4),
    (5, N'منبع قلم', 5), (6, N'تامین کننده', 6), (7, N'نوع فعالیت تامین کننده', 7);
SET IDENTITY_INSERT pcm.PolicyParameters OFF;

-- EffectingLevel: 0 Document item, 1 Document. CalculatingMethod: 0 Percent, 1 Amount.
-- ParticipatoryApproach: 0 Voluntary, 1 Compulsory, 2 Optional. Definiteness: 0 Definite, 1 Indefinite.
-- DocumentKind (flags): 1 Pre-invoice, 2 Invoice, 4 Purchase order, 8 Order, 16 Purchase request, 32 Contract.
-- PolicyKind has no values in the code, so it stays NULL.
SET IDENTITY_INSERT pcm.Policies ON;
INSERT pcm.Policies (Id, Title, PolicyKind, EffectingLevel, CalculatingMethod, ParticipatoryApproach, Definiteness, StartDate, DocumentKind) VALUES
    (1, N'تخفیف خرید عمده', NULL, 1, 0, 0, 0, '2025-04-01', 3),
    (2, N'هزینه حمل', NULL, 0, 1, 1, 0, '2025-03-21', 10),
    (3, N'مالیات بر ارزش افزوده', NULL, 1, 0, 1, 0, '2025-03-21', 47),
    (4, N'پیش پرداخت قرارداد', NULL, 1, 0, 2, 1, '2025-06-01', 32),
    (5, N'جریمه تاخیر در تحویل', NULL, 0, 1, 1, 1, '2025-05-01', 40),
    (6, N'عوارض شهرداری', NULL, 1, 0, 1, 0, '2025-03-21', 3);
SET IDENTITY_INSERT pcm.Policies OFF;

SET IDENTITY_INSERT pcm.PolicyParameterConditions ON;
INSERT pcm.PolicyParameterConditions (Id, PolicyId, ParameterId, Value) VALUES
    (1, 1, 3, 1), (2, 1, 7, 0), (3, 2, 2, 4), (4, 4, 6, 1), (5, 5, 1, 16), (6, 5, 7, 1);
SET IDENTITY_INSERT pcm.PolicyParameterConditions OFF;

-- PersonType: 0 Real, 1 Legal. Citizenship: 0 Iranian, 1 Foreigner.
SET IDENTITY_INSERT pcm.Sellers ON;
INSERT pcm.Sellers (Id, PersonType, Name, EconomicCode, Citizenship, IdCard, ProvinceId, CityId, Address, PostCode,
                    AreaCode, Tell, Tell2, Fax, Email, IsActive, Description) VALUES
    (1, 1, N'شرکت بازرگانی نوین فولاد', N'411234567891', 0, N'10320456789', 11, 101,
        N'تهران، خیابان آزادی، نبش خیابان اسکندری، پلاک 120', N'1345678912', N'021', N'66012345', N'66012346', N'66012347',
        N'info@novinfoolad.example', 1, N'فروشنده ورق و پروفیل'),
    (2, 0, N'رضا قاسمی', N'411987654321', 0, N'1270456789', 12, 111,
        N'اصفهان، خیابان سجاد، کوچه 14، پلاک 8', N'8174675311', N'031', N'32345678', NULL, NULL,
        NULL, 1, N'فروشنده ابزار و یراق آلات'),
    (3, 1, N'شرکت پخش قطعات صنعتی سپاهان', N'411555666777', 0, N'10260987654', 12, 112,
        N'کاشان، شهرک صنعتی امیرکبیر، خیابان 3', N'8731911111', N'031', N'55443322', N'55443323', N'55443324',
        N'sales@sepahanparts.example', 1, NULL),
    (4, 0, N'مریم کاظمی', N'411222333444', 0, N'0071234567', 11, 101,
        N'تهران، خیابان ولیعصر، بالاتر از میدان ونک، پلاک 2410', N'1969833111', N'021', N'88776655', NULL, NULL,
        N'm.kazemi@example.com', 1, N'تامین لوازم اداری'),
    (5, 1, N'شرکت ابزار صنعت خراسان', N'411777888999', 0, N'10380123456', 13, 121,
        N'مشهد، بلوار وکیل آباد، نبش وکیل آباد 24', N'9187654321', N'051', N'37654321', NULL, N'37654322',
        N'info@khorasantools.example', 1, NULL),
    (6, 0, N'حسین نجفی', N'411333444555', 0, N'1361234567', 14, 131,
        N'تبریز، خیابان امام، کوچه شهید بهشتی، پلاک 17', N'5157711111', N'041', N'35123456', NULL, NULL,
        NULL, 0, N'غیرفعال از ابتدای سال 1405'),
    (7, 1, N'شرکت تجهیزات ایمنی پارس', N'411666777888', 0, N'10530456123', 15, 141,
        N'شیراز، بلوار چمران، ساختمان پارس، طبقه 3', N'7193654321', N'071', N'36234567', N'36234568', NULL,
        N'info@parssafety.example', 1, N'لباس کار، دستکش و تجهیزات ایمنی'),
    (8, 0, N'Mehmet Yilmaz', N'TR4410098765', 1, N'U12345678', 21, 211,
        N'Istanbul, Ikitelli OSB, Blok 7', N'34490', NULL, N'21234567', NULL, NULL,
        N'mehmet.yilmaz@example.com', 1, N'نماینده فروش مشعل ترکیه');
SET IDENTITY_INSERT pcm.Sellers OFF;

------------------------------------------------------------------------------------------------------------------------
-- Warehouse documents
------------------------------------------------------------------------------------------------------------------------
-- OtherPartyType: 0 Cost center, 1 Person/company (supplier). StockFlowType 0 is the only value in the code.
-- ReferenceDocumentType: 0 Without reference, 1 Goods request (production asking for goods that purchasing then buys).
SET IDENTITY_INSERT wh.StockFlow ON;
INSERT wh.StockFlow (Id, KeepCenterId, DocumentPatternId, StockRoomId, OtherKeepCenterId, OtherStockRoomId, OtherPartyType,
                     CostCenterId, SupplierId, No, ContractNo, Date, Branch, Description, AccountingCodeId, StockFlowType,
                     ReferenceDocumentType, RequisitionerId, StockRoomDate, Loadable) VALUES
    (1, 1, 11, 1, NULL, NULL, 0, NULL, NULL, N'1404-0001', NULL, '2025-03-21', N'کارخانه اصفهان', N'موجودی اول دوره انبار مواد اولیه', @RawMaterials, 0, 0, NULL, '2025-03-21', 0),
    (2, 1, 11, 2, NULL, NULL, 0, NULL, NULL, N'1404-0002', NULL, '2025-03-21', N'کارخانه اصفهان', N'موجودی اول دوره انبار قطعات خریدنی', @RawMaterials, 0, 0, NULL, '2025-03-21', 0),
    (3, 1, 11, 3, NULL, NULL, 0, NULL, NULL, N'1404-0003', NULL, '2025-03-21', N'کارخانه اصفهان', N'موجودی اول دوره انبار محصول نهایی', @FinishedGoods, 0, 0, NULL, '2025-03-21', 0),
    (4, 1, 11, 4, NULL, NULL, 0, NULL, NULL, N'1404-0004', NULL, '2025-03-21', N'کارخانه اصفهان', N'موجودی اول دوره انبار قطعات یدکی', @SpareParts, 0, 0, NULL, '2025-03-21', 0),
    (5, 2, 11, 6, NULL, NULL, 0, NULL, NULL, N'1404-0005', NULL, '2025-03-21', N'دفتر مرکزی تهران', N'موجودی اول دوره انبار مرکزی تهران', @FinishedGoods, 0, 0, NULL, '2025-03-21', 0),
    (6, 1, 1, 1, NULL, NULL, 1, NULL, 1, N'1404-0101', N'C-1404-015', '2025-05-12', N'کارخانه اصفهان', N'رسید ورق فولادی طبق قرارداد سالانه', @RawMaterials, 0, 0, @Karimi, '2025-05-12', 0),
    (7, 1, 1, 1, NULL, NULL, 1, NULL, 2, N'1404-0102', N'C-1404-021', '2025-06-03', N'کارخانه اصفهان', N'رسید گرانول پلی پروپیلن و ABS', @RawMaterials, 0, 0, @Karimi, '2025-06-03', 0),
    (8, 1, 1, 2, NULL, NULL, 1, NULL, 3, N'1404-0103', N'C-1404-034', '2025-07-15', N'کارخانه اصفهان', N'رسید کارتن، فوم و نوار چسب', @RawMaterials, 0, 0, @Karimi, '2025-07-15', 0),
    (9, 1, 1, 2, NULL, NULL, 1, NULL, 4, N'1404-0104', N'C-1404-048', '2025-10-20', N'کارخانه اصفهان', N'رسید شیر گاز، مشعل و ترموکوپل', @RawMaterials, 0, 0, @Karimi, '2025-10-21', 0),
    (10, 1, 2, 4, NULL, NULL, 1, NULL, 9, N'1404-0105', N'IMP-1404-007', '2025-12-08', N'کارخانه اصفهان', N'رسید قطعات یدکی وارداتی پس از ترخیص', @SpareParts, 0, 0, @Sadeghi, '2025-12-10', 0),
    (11, 1, 6, 1, NULL, NULL, 0, @Line1, NULL, N'1404-0201', NULL, '2025-08-02', N'کارخانه اصفهان', N'حواله مصرف خط تولید 1 - سفارش مرداد', @RawMaterials, 0, 0, @Karimi, '2025-08-02', 0),
    (12, 1, 6, 2, NULL, NULL, 0, @Line1, NULL, N'1404-0202', NULL, '2025-08-02', N'کارخانه اصفهان', N'حواله قطعات خط تولید 1 - سفارش مرداد', @RawMaterials, 0, 0, @Karimi, '2025-08-02', 0),
    (13, 1, 5, 3, NULL, NULL, 0, @Line1, NULL, N'1404-0301', NULL, '2025-08-10', N'کارخانه اصفهان', N'رسید محصولات تولید شده سفارش مرداد', @FinishedGoods, 0, 0, NULL, '2025-08-10', 0),
    (14, 1, 4, 3, NULL, NULL, 0, @SalesTehran, NULL, N'1404-0401', NULL, '2025-09-05', N'کارخانه اصفهان', N'حواله فروش به نمایندگی های تهران', @FinishedGoods, 0, 0, NULL, '2025-09-05', 1),
    (15, 1, 9, 3, 2, 6, 0, NULL, NULL, N'1404-0501', NULL, '2025-09-20', N'کارخانه اصفهان', N'انتقال محصول به انبار مرکزی تهران', @FinishedGoods, 0, 0, NULL, '2025-09-20', 1),
    (16, 1, 8, 1, NULL, NULL, 0, NULL, NULL, N'1404-0601', NULL, '2025-11-11', N'کارخانه اصفهان', N'ضایعات برشکاری ورق', @RawMaterials, 0, 0, NULL, '2025-11-11', 0),
    (17, 1, 1, 1, NULL, NULL, 1, NULL, 1, N'1405-0101', N'C-1405-004', '2026-04-18', N'کارخانه اصفهان', N'رسید ورق فولادی - قرارداد سال 1405', @RawMaterials, 0, 0, @Karimi, '2026-04-18', 0),
    (18, 1, 1, 1, NULL, NULL, 1, NULL, 6, N'1405-0102', N'C-1405-011', '2026-06-09', N'کارخانه اصفهان', N'رسید رنگ پودری و تینر', @RawMaterials, 0, 0, @Karimi, '2026-06-09', 0),
    (19, 1, NULL, 2, NULL, NULL, 0, @Line1, NULL, N'1405-0701', NULL, '2026-10-05', N'کارخانه اصفهان', N'درخواست کالا برای سفارش تولید دی ماه', NULL, 0, 1, @Karimi, NULL, 0),
    (20, 1, NULL, 4, NULL, NULL, 0, @Maintenance, NULL, N'1405-0702', NULL, '2026-10-28', N'کارخانه اصفهان', N'درخواست قطعات یدکی برای تعمیرات دوره ای', NULL, 0, 1, @Sadeghi, NULL, 0),
    (21, 2, NULL, 6, 1, 3, 0, @CentralWarehouse, NULL, N'1405-0703', NULL, '2026-11-16', N'دفتر مرکزی تهران', N'درخواست تامین موجودی انبار تهران', NULL, 0, 0, @Sadeghi, NULL, 0);
SET IDENTITY_INSERT wh.StockFlow OFF;

SET IDENTITY_INSERT wh.GoodsFlow ON;
INSERT wh.GoodsFlow (Id, StockFlowId, GoodsId, Quantity) VALUES
    (1, 1, 1, 18500), (2, 1, 2, 12000), (3, 1, 3, 850), (4, 1, 4, 6400), (5, 1, 5, 2100), (6, 1, 24, 950),
    (7, 2, 6, 1800), (8, 2, 7, 2200), (9, 2, 8, 640), (10, 2, 9, 1500), (11, 2, 11, 1200), (12, 2, 12, 900),
    (13, 3, 14, 120), (14, 3, 15, 85), (15, 3, 16, 60), (16, 3, 17, 140),
    (17, 4, 19, 40), (18, 4, 20, 320), (19, 4, 21, 25), (20, 4, 22, 180),
    (21, 5, 14, 45), (22, 5, 15, 30), (23, 5, 16, 22),
    (24, 6, 1, 20000), (25, 6, 2, 10000),
    (26, 7, 4, 8000), (27, 7, 5, 3000),
    (28, 8, 11, 2500), (29, 8, 12, 2000), (30, 8, 13, 300),
    (31, 9, 6, 3000), (32, 9, 7, 3000), (33, 9, 9, 2000),
    (34, 10, 19, 60), (35, 10, 21, 50),
    (36, 11, 1, 4200), (37, 11, 2, 2600), (38, 11, 24, 300),
    (39, 12, 6, 450), (40, 12, 7, 450), (41, 12, 9, 450), (42, 12, 11, 450),
    (43, 13, 14, 300), (44, 13, 15, 150),
    (45, 14, 14, 180), (46, 14, 15, 90), (47, 14, 16, 30),
    (48, 15, 14, 100), (49, 15, 16, 40),
    (50, 16, 1, 350), (51, 16, 2, 120),
    (52, 17, 1, 25000), (53, 17, 2, 12000),
    (54, 18, 24, 1500), (55, 18, 25, 400),
    (56, 19, 6, 1200), (57, 19, 7, 1200), (58, 19, 8, 400),
    (59, 20, 19, 20), (60, 20, 20, 200), (61, 20, 21, 15),
    (62, 21, 14, 80), (63, 21, 16, 30);
SET IDENTITY_INSERT wh.GoodsFlow OFF;

-- ReservationBasis 0 = goods request. ReservationType: 0 Purchase, 1 Produce, 2 Consumption, 3 Transfer, 4 Sale,
-- 6 Consignment, 7 Blocking.
SET IDENTITY_INSERT wh.Reservations ON;
INSERT wh.Reservations (Id, Date, ExpirationDate, ReservationNo, OtherPartyType, CostCenterId, SupplierId, ReservationBasis,
                        ReservationType, KeepCenterId, StockRoomId, Branch) VALUES
    (1, '2025-08-01', '2025-08-31', N'RS-1404-001', 0, @Line1, NULL, 0, 2, 1, 1, N'کارخانه اصفهان'),
    (2, '2025-08-20', '2025-09-20', N'RS-1404-002', 0, @SalesTehran, NULL, 0, 4, 1, 3, N'کارخانه اصفهان'),
    (3, '2025-10-01', NULL, N'RS-1404-003', 0, @Line2, NULL, 0, 1, 1, 2, N'کارخانه اصفهان'),
    (4, '2025-11-15', '2025-12-15', N'RS-1404-004', 1, NULL, 1, 0, 0, 1, 1, N'کارخانه اصفهان'),
    (5, '2026-01-10', '2026-02-10', N'RS-1404-005', 0, @CentralWarehouse, NULL, 0, 3, 1, 3, N'کارخانه اصفهان'),
    (6, '2026-05-05', '2026-06-05', N'RS-1405-001', 0, @SalesProvinces, NULL, 0, 4, 2, 6, N'دفتر مرکزی تهران'),
    (7, '2026-08-12', NULL, N'RS-1405-002', 0, @Maintenance, NULL, 0, 7, 1, 4, N'کارخانه اصفهان'),
    (8, '2026-11-02', '2026-12-31', N'RS-1405-003', 0, @Line1, NULL, 0, 2, 1, 1, N'کارخانه اصفهان'),
    (9, '2026-11-20', '2027-01-20', N'RS-1405-004', 1, NULL, 2, 0, 6, 1, 1, N'کارخانه اصفهان');
SET IDENTITY_INSERT wh.Reservations OFF;

SET IDENTITY_INSERT wh.ReservationGoods ON;
INSERT wh.ReservationGoods (Id, GoodsId, ReservationId, Quantity) VALUES
    (1, 1, 1, 5000), (2, 2, 1, 3000),
    (3, 14, 2, 150), (4, 15, 2, 80),
    (5, 6, 3, 600), (6, 7, 3, 600), (7, 9, 3, 600),
    (8, 2, 4, 500),
    (9, 14, 5, 100), (10, 16, 5, 40),
    (11, 14, 6, 30), (12, 15, 6, 20),
    (13, 19, 7, 10), (14, 21, 7, 8),
    (15, 1, 8, 6000), (16, 24, 8, 400),
    (17, 4, 9, 2000);
SET IDENTITY_INSERT wh.ReservationGoods OFF;

------------------------------------------------------------------------------------------------------------------------
-- Procurement documents
------------------------------------------------------------------------------------------------------------------------
-- PurchaseRequestType has no values in the code, so it stays NULL.
SET IDENTITY_INSERT pcm.PurchaseRequests ON;
INSERT pcm.PurchaseRequests (Id, No, Date, ProcurementItemType, KeepCenterId, RequesterId, OtherPartyType, CostCenterId, SupplierId,
                             Description, PurchaseRequestType) VALUES
    (1, N'PR-1404-001', '2025-04-20', 0, 1, @Karimi, 0, @Line1, NULL, N'ورق فولادی برای تولید فصل تابستان', NULL),
    (2, N'PR-1404-002', '2025-05-18', 0, 1, @Karimi, 0, @Line1, NULL, N'گرانول پلیمری قطعات پلاستیکی', NULL),
    (3, N'PR-1404-003', '2025-07-01', 0, 1, @Sadeghi, 0, @Line1, NULL, N'کارتن، فوم و نوار چسب بسته بندی', NULL),
    (4, N'PR-1404-004', '2025-09-22', 0, 1, @Sadeghi, 0, @Maintenance, NULL, N'قطعات یدکی خط پرس', NULL),
    (5, N'PR-1404-005', '2025-11-03', 1, 1, @Hosseini, 0, @Maintenance, NULL, N'تعمیرات اساسی پرس هیدرولیک و نظافت سالن', NULL),
    (6, N'PR-1404-006', '2026-01-25', 1, 1, @Hosseini, 0, @Qc, NULL, N'کالیبراسیون و آزمایش های آزمایشگاه کنترل کیفیت', NULL),
    (7, N'PR-1405-001', '2026-04-08', 0, 1, @Karimi, 1, NULL, 4, N'شیر گاز، مشعل و ترموکوپل سفارش سالانه', NULL),
    (8, N'PR-1405-002', '2026-07-14', 1, 2, @Nouri, 0, @Transport, NULL, N'حمل محصولات به انبار تهران و ترخیص قطعات', NULL),
    (9, N'PR-1405-003', '2026-10-07', 0, 1, @Karimi, 0, @Line1, NULL, N'خرید بر مبنای درخواست کالای سفارش دی ماه', NULL),
    (10, N'PR-1405-004', '2026-10-30', 0, 1, @Sadeghi, 0, @Maintenance, NULL, N'خرید بر مبنای درخواست قطعات تعمیرات دوره ای', NULL),
    (11, N'PR-1405-005', '2026-11-18', 0, 1, @Hosseini, 0, @Line2, NULL, N'رنگ پودری و تینر خط رنگ', NULL);
SET IDENTITY_INSERT pcm.PurchaseRequests OFF;

-- Lines without a reference name a procurement item; lines based on a goods request name its goods flow and ask for
-- at most the requested quantity.
SET IDENTITY_INSERT pcm.PurchaseRequestsGoods ON;
INSERT pcm.PurchaseRequestsGoods (Id, PurchaseRequestId, ReferenceDocumentType, GoodsFlowId, ProcurementItemId, Amount, NeedDate,
                                  UrgentPurchaseId, Description, SupplyingUnitId, PurchaseTypeId, InquiryDeadline, SupplierId,
                                  PurchasingSpecialistId) VALUES
    (1, 1, 0, NULL, 1, 20000, '2025-05-10', 1, N'ورق سرد گرید ST12', 5, 3, '2025-04-30', 1, 1),
    (2, 1, 0, NULL, 2, 10000, '2025-05-10', 1, N'ورق گالوانیزه Z100', 5, 3, '2025-04-30', 1, 1),
    (3, 2, 0, NULL, 4, 8000, '2025-06-05', 1, N'گرانول PP گرید تزریقی', 5, 2, '2025-05-28', 2, 1),
    (4, 2, 0, NULL, 5, 3000, '2025-06-05', 2, NULL, 5, 2, '2025-05-28', 2, 1),
    (5, 3, 0, NULL, 10, 2500, '2025-07-20', 1, NULL, 6, 1, NULL, 3, 4),
    (6, 3, 0, NULL, 11, 2000, '2025-07-20', 1, NULL, 6, 1, NULL, 3, 4),
    (7, 3, 0, NULL, 12, 300, '2025-07-20', 1, NULL, 6, 1, NULL, 3, 4),
    (8, 4, 0, NULL, 13, 60, '2025-11-01', 2, N'بلبرینگ 6205 با کیفیت اروپایی', 3, 5, '2025-10-10', 9, 3),
    (9, 4, 0, NULL, 15, 50, '2025-11-01', 2, NULL, 3, 5, '2025-10-10', 9, 3),
    (10, 5, 0, NULL, 21, 120, '2025-11-20', 3, N'تعمیر سیلندر و پمپ پرس 250 تن', 6, 2, '2025-11-10', NULL, 4),
    (11, 5, 0, NULL, 24, 40, '2025-11-20', 1, N'نظافت سالن پرس پس از تعمیرات', 6, 1, NULL, NULL, 4),
    (12, 6, 0, NULL, 22, 15, '2026-02-20', 1, N'کالیبراسیون فشارسنج ها و ترازوها', 6, 2, '2026-02-05', 12, 4),
    (13, 6, 0, NULL, 23, 10, '2026-02-20', 1, NULL, 6, 2, '2026-02-05', 12, 4),
    (14, 7, 0, NULL, 6, 3000, '2026-05-10', 2, NULL, 5, 3, '2026-04-20', 4, 1),
    (15, 7, 0, NULL, 7, 3000, '2026-05-10', 2, NULL, 5, 3, '2026-04-20', 4, 1),
    (16, 7, 0, NULL, 9, 2000, '2026-05-10', 2, NULL, 5, 3, '2026-04-20', 4, 1),
    (17, 8, 0, NULL, 20, 45, '2026-08-01', 1, N'حمل 45 تن محصول از اصفهان به تهران', 6, 1, NULL, 8, 4),
    (18, 8, 0, NULL, 27, 2, '2026-08-15', 2, NULL, 3, 5, NULL, 8, 3),
    (19, 9, 1, 56, NULL, 1200, '2026-12-20', 2, NULL, 5, 3, '2026-12-10', 4, 1),
    (20, 9, 1, 57, NULL, 1000, '2026-12-20', 2, N'200 عدد از موجودی تامین می شود', 5, 3, '2026-12-10', 10, 3),
    (21, 9, 1, 58, NULL, 400, '2026-12-25', 1, NULL, 5, 2, '2026-12-10', 5, 1),
    (22, 10, 1, 59, NULL, 20, '2027-01-10', 3, NULL, 3, 5, '2026-12-15', 9, 3),
    (23, 10, 1, 60, NULL, 200, '2026-12-20', 2, NULL, 4, 1, NULL, NULL, 2),
    (24, 10, 1, 61, NULL, 15, '2027-01-10', 2, NULL, 4, 1, NULL, 11, 2),
    (25, 11, 0, NULL, 18, 1500, '2026-12-15', 1, N'رنگ سفید براق RAL 9010', 5, 2, '2026-12-01', 6, 1),
    (26, 11, 0, NULL, 19, 400, '2026-12-15', 1, NULL, 5, 2, '2026-12-01', 6, 1);
SET IDENTITY_INSERT pcm.PurchaseRequestsGoods OFF;

-- Suppliers asked for a quotation on inquiry-type lines.
SET IDENTITY_INSERT pcm.RequestGoodsSuppliers ON;
INSERT pcm.RequestGoodsSuppliers (Id, PurchaseRequestGoodsId, SupplierId) VALUES
    (1, 3, 2), (2, 4, 2), (3, 8, 9), (4, 8, 11), (5, 9, 9), (6, 14, 4), (7, 14, 10), (8, 15, 4), (9, 15, 10),
    (10, 16, 4), (11, 19, 4), (12, 19, 10), (13, 20, 10), (14, 20, 4), (15, 22, 9), (16, 22, 11), (17, 25, 6);
SET IDENTITY_INSERT pcm.RequestGoodsSuppliers OFF;

SET IDENTITY_INSERT pcm.PriceInquiries ON;
INSERT pcm.PriceInquiries (Id, InquiryNo, InquiryDate, InquiryDeadline, SupplyingUnitId, MultiplePreInvoice, Description) VALUES
    (1, N'INQ-1404-001', '2025-04-22', '2025-04-30', 5, 1, N'استعلام قیمت ورق فولادی'),
    (2, N'INQ-1404-002', '2025-05-20', '2025-05-28', 5, 0, N'استعلام قیمت گرانول پلیمری'),
    (3, N'INQ-1404-003', '2025-09-25', '2025-10-10', 3, 1, N'استعلام قطعات یدکی وارداتی'),
    (4, N'INQ-1405-001', '2026-04-10', '2026-04-20', 5, 1, N'استعلام شیر گاز و مشعل'),
    (5, N'INQ-1405-002', '2026-10-09', '2026-12-10', 5, 1, N'استعلام قطعات سفارش تولید دی ماه');
SET IDENTITY_INSERT pcm.PriceInquiries OFF;

SET IDENTITY_INSERT pcm.PriceInquiriesGoods ON;
INSERT pcm.PriceInquiriesGoods (Id, GoodsId, PriceInquiryId, ReferenceDocumentType) VALUES
    (1, 1, 1, 0), (2, 2, 1, 0), (3, 4, 2, 0), (4, 5, 2, 0), (5, 19, 3, 0), (6, 21, 3, 0),
    (7, 6, 4, 0), (8, 7, 4, 0), (9, 9, 4, 0), (10, 6, 5, 1), (11, 7, 5, 1), (12, 8, 5, 1);
SET IDENTITY_INSERT pcm.PriceInquiriesGoods OFF;

-- EvaluationBaseType: 0 = based on a stock receipt (ReceiptId), NULL = periodic evaluation.
-- SupplierRank: 0 Weak, 1 Medium, 2 Good, 3 Great; it matches the scores below.
SET IDENTITY_INSERT pcm.SupplierEvaluations ON;
INSERT pcm.SupplierEvaluations (Id, No, SupplierId, EvaluationBaseType, ReceiptId, SupplierRank, StartDate, EndDate, Date) VALUES
    (1, N'EV-1404-001', 1, 0, 6, 3, '2025-05-12', '2025-05-31', '2025-06-02'),
    (2, N'EV-1404-002', 2, 0, 7, 2, '2025-06-03', '2025-06-20', '2025-06-22'),
    (3, N'EV-1404-003', 3, 0, 8, 1, '2025-07-15', '2025-07-31', '2025-08-03'),
    (4, N'EV-1404-004', 4, 0, 9, 2, '2025-10-20', '2025-11-05', '2025-11-08'),
    (5, N'EV-1404-005', 9, 0, 10, 0, '2025-12-08', '2025-12-31', '2026-01-05'),
    (6, N'EV-1404-006', 7, NULL, NULL, 0, '2025-03-21', '2026-03-15', '2026-03-17'),
    (7, N'EV-1405-001', 1, 0, 17, 3, '2026-04-18', '2026-05-10', '2026-05-12'),
    (8, N'EV-1405-002', 6, 0, 18, 2, '2026-06-09', '2026-06-30', '2026-07-02'),
    (9, N'EV-1405-003', 8, NULL, NULL, 1, '2026-03-21', '2026-09-22', '2026-09-25');
SET IDENTITY_INSERT pcm.SupplierEvaluations OFF;

SET IDENTITY_INSERT pcm.SupplierEvaluationDetails ON;
INSERT pcm.SupplierEvaluationDetails (Id, SupplierEvaluationId, EvaluationIndicatorId, Privilege) VALUES
    (1, 1, 1, 9), (2, 1, 2, 10), (3, 1, 3, 8), (4, 1, 5, 4), (5, 1, 6, 5),
    (6, 2, 1, 8), (7, 2, 2, 7), (8, 2, 3, 8), (9, 2, 5, 4),
    (10, 3, 1, 6), (11, 3, 2, 5), (12, 3, 3, 7), (13, 3, 5, 3),
    (14, 4, 1, 8), (15, 4, 2, 8), (16, 4, 3, 6), (17, 4, 4, 4),
    (18, 5, 1, 6), (19, 5, 2, 2), (20, 5, 3, 5), (21, 5, 4, 1),
    (22, 6, 1, 4), (23, 6, 2, 3), (24, 6, 3, 6), (25, 6, 5, 2),
    (26, 7, 1, 10), (27, 7, 2, 9), (28, 7, 3, 8), (29, 7, 5, 5), (30, 7, 6, 5),
    (31, 8, 1, 8), (32, 8, 2, 8), (33, 8, 3, 7), (34, 8, 4, 4),
    (35, 9, 2, 6), (36, 9, 3, 7), (37, 9, 4, 3);
SET IDENTITY_INSERT pcm.SupplierEvaluationDetails OFF;

COMMIT TRANSACTION;
