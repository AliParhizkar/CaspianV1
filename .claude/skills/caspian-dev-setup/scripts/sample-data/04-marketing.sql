-- Sample data, part 4: Marketing (mrk). The module is the point of sale of a fast-food restaurant: a menu of product
-- categories and products with optional toppings and ready-made order notes, kitchen printers, customers with
-- addresses, groups and prepaid/credit accounts, cashiers, and orders (dine-in, takeout, phone, online) with their lines.
-- Every amount is IRR. Orders follow OrderService: line prices come from the menu (salon price for dine-in, takeout
-- price otherwise, special-customer price for special customers), totals equal the sum of their lines, and rounding
-- follows the single mrk.Configs row (round down to 50,000).
-- Category and product codes are at most 2 characters: ProductCategoryService and ProductService reject longer codes.
-- Runs only while every mrk table is empty, so it never mixes with real data.
SET XACT_ABORT ON;
SET NOCOUNT ON;
IF EXISTS (SELECT 1 FROM mrk.Configs) OR EXISTS (SELECT 1 FROM mrk.Coding) OR EXISTS (SELECT 1 FROM mrk.Countries)
   OR EXISTS (SELECT 1 FROM mrk.Provinces) OR EXISTS (SELECT 1 FROM mrk.Cities) OR EXISTS (SELECT 1 FROM mrk.CustomerGroups)
   OR EXISTS (SELECT 1 FROM mrk.Customer) OR EXISTS (SELECT 1 FROM mrk.CustomersAddress)
   OR EXISTS (SELECT 1 FROM mrk.CustomersGroupMembership) OR EXISTS (SELECT 1 FROM mrk.CustomersAccountings)
   OR EXISTS (SELECT 1 FROM mrk.Cashier) OR EXISTS (SELECT 1 FROM mrk.PrinterLocations)
   OR EXISTS (SELECT 1 FROM mrk.ProductCategories) OR EXISTS (SELECT 1 FROM mrk.Products) OR EXISTS (SELECT 1 FROM mrk.Toppings)
   OR EXISTS (SELECT 1 FROM mrk.ProductToppings) OR EXISTS (SELECT 1 FROM mrk.ProductDescriptions)
   OR EXISTS (SELECT 1 FROM mrk.PrinterProduct) OR EXISTS (SELECT 1 FROM mrk.Orders) OR EXISTS (SELECT 1 FROM mrk.OrderDetails)
   OR EXISTS (SELECT 1 FROM mrk.OrderDetailToppings)
BEGIN
    PRINT 'Marketing already has data; sample data skipped.';
    RETURN;
END;

-- The two sales users from 00-common.sql work the cash desk: Sara the day shift, Zahra the evening shift.
DECLARE @Sara int = (SELECT Id FROM cmn.Users WHERE UserName = N's.mohammadi');
DECLARE @Zahra int = (SELECT Id FROM cmn.Users WHERE UserName = N'z.moradi');
IF @Sara IS NULL OR @Zahra IS NULL
BEGIN
    RAISERROR('Marketing sample data needs the sample users of 00-common.sql; run it first.', 16, 1);
    RETURN;
END;

-- Round every order down to 50,000 IRR (5,000 toman). OrderService checks RoundAmount against these values.
DECLARE @RoundType tinyint = 2;          -- RoundType: 0 Standard, 1 ToUp, 2 ToDown
DECLARE @RoundAmount int = 50000;

BEGIN TRANSACTION;

-- Exactly one row: ConfigService.Config reads it with SingleOrDefault, and the customer pages fail without it.
-- DefaultAddressManagement: 1 User, 2 Confirm, 3 System. CategoryType: 1 Single, 2 Couple, 3 Multiple.
-- DiscountType: 0 Percent, 1 Amount. OrderType: 0 Salon, 1 Takeout, 2 Tel, 3 Internet.
SET IDENTITY_INSERT mrk.Configs ON;
INSERT mrk.Configs (Id, Name, CustomerHasManyAddresses, CustomerIsMemberOfGroups, DefaultAddressManagement, OpenTime,
                    CategoryType, DiscountType, PercentDiscount, RoundType, RoundAmount, DefaultOrderType, DelayMilliSecond)
VALUES (1, N'فست فود کاسپین', 1, 1, 2, '11:00', 2, 0, 0, @RoundType, @RoundAmount, 0, 100);
SET IDENTITY_INSERT mrk.Configs OFF;

-- Accounting accounts the point of sale posts to; codes and titles match 01-accounting.sql.
SET IDENTITY_INSERT mrk.Coding ON;
INSERT mrk.Coding (Id, TotalCode, TotalTitle, AdjuvantCode, AdjuvantTitle) VALUES
    (1, N'101', N'موجودی نقد و بانک', N'10101', N'صندوق'),
    (2, N'101', N'موجودی نقد و بانک', N'10103', N'بانک ملت'),
    (3, N'102', N'حساب ها و اسناد دریافتنی تجاری', N'10201', N'حساب های دریافتنی از مشتریان'),
    (4, N'303', N'پیش دریافت ها', N'30301', N'پیش دریافت فروش'),
    (5, N'601', N'فروش', N'60101', N'فروش داخلی'),
    (6, N'601', N'فروش', N'60103', N'برگشت از فروش و تخفیفات'),
    (7, N'302', N'مالیات پرداختنی', N'30201', N'مالیات بر ارزش افزوده');
SET IDENTITY_INSERT mrk.Coding OFF;

-- Base definitions (no page uses them yet).
SET IDENTITY_INSERT mrk.Countries ON;
INSERT mrk.Countries (Id, Title) VALUES (1, N'ایران');
SET IDENTITY_INSERT mrk.Countries OFF;

SET IDENTITY_INSERT mrk.Provinces ON;
INSERT mrk.Provinces (Id, Title, CountryId) VALUES
    (1, N'تهران', 1), (2, N'اصفهان', 1), (3, N'فارس', 1), (4, N'خراسان رضوی', 1),
    (5, N'آذربایجان شرقی', 1), (6, N'البرز', 1), (7, N'گیلان', 1), (8, N'مازندران', 1);
SET IDENTITY_INSERT mrk.Provinces OFF;

SET IDENTITY_INSERT mrk.Cities ON;
INSERT mrk.Cities (Id, Title, CountryId, ProvinceId) VALUES
    (1, N'تهران', 1, 1), (2, N'ری', 1, 1), (3, N'اسلامشهر', 1, 1),
    (4, N'اصفهان', 1, 2), (5, N'کاشان', 1, 2),
    (6, N'شیراز', 1, 3), (7, N'مرودشت', 1, 3),
    (8, N'مشهد', 1, 4), (9, N'نیشابور', 1, 4),
    (10, N'تبریز', 1, 5), (11, N'مراغه', 1, 5),
    (12, N'کرج', 1, 6), (13, N'فردیس', 1, 6),
    (14, N'رشت', 1, 7), (15, N'بندر انزلی', 1, 7),
    (16, N'ساری', 1, 8), (17, N'بابل', 1, 8);
SET IDENTITY_INSERT mrk.Cities OFF;

-- Customers
SET IDENTITY_INSERT mrk.CustomerGroups ON;
INSERT mrk.CustomerGroups (Id, Name) VALUES
    (1, N'مشتریان ویژه'), (2, N'باشگاه مشتریان'), (3, N'شرکت ها و سازمان ها'), (4, N'کارکنان'),
    (5, N'دانشجویان'), (6, N'مشتریان تلفنی'), (7, N'مشتریان اینترنتی'), (8, N'کسبه محل');
SET IDENTITY_INSERT mrk.CustomerGroups OFF;

-- Address1/Address2 and GroupId serve the single-address/single-group modes of Configs; they repeat the customer's
-- default address, second address and main group from CustomersAddress and CustomersGroupMembership.
-- AccountBalance is set at the end from CustomersAccountings and the orders paid from the account.
SET IDENTITY_INSERT mrk.Customer ON;
INSERT mrk.Customer (Id, Name, MobileNumber, CustomerNumber, Address1, Address2, IsSpecial, GroupId, AccountBalance, NegativeBalance) VALUES
    (1, N'مهدی رضایی', N'09123456781', 1001, N'یوسف آباد، خیابان 21، پلاک 8، واحد 3', N'میدان ولیعصر، ساختمان ایرانیان، طبقه 4', 0, 2, 0, 0),
    (2, N'نازنین کریمی', N'09351234562', 1002, N'خیابان فاطمی، کوچه پروین، پلاک 14، واحد 2', N'شهرک غرب، بلوار ایران زمین، پلاک 52', 1, 1, 0, 0),
    (3, N'شرکت مهندسی آرمان سازه', N'09122345673', 1003, N'خیابان جهان آرا، پلاک 30، طبقه 6', NULL, 1, 3, 0, 1),
    (4, N'علی اکبر نوری', N'09191234564', 1004, N'خیابان اسدآبادی، نبش کوچه 12، پلاک 112', NULL, 0, 8, 0, 0),
    (5, N'سمیرا حسینی', N'09361234565', 1005, N'امیرآباد شمالی، خیابان 16، پلاک 5، واحد 9', N'بلوار کشاورز، خیابان قدس، پلاک 41', 0, 7, 0, 0),
    (6, N'امیرحسین صادقی', N'09124567896', 1006, N'خیابان جمالزاده شمالی، کوچه رشت، پلاک 3', NULL, 0, 6, 0, 0),
    (7, N'فاطمه موسوی', N'09213456787', 1007, N'خیابان گیشا، کوچه 12، پلاک 27، واحد 5', N'خیابان ابن سینا، پلاک 60', 0, 2, 0, 0),
    (8, N'محمدرضا کاظمی', N'09387654328', 1008, N'امیرآباد، کوی دانشگاه تهران، ساختمان 4', NULL, 0, 5, 0, 0),
    (9, N'حسن جعفری', N'09129876549', 1009, N'خیابان جهاد، کوچه 9، پلاک 15', NULL, 1, 4, 0, 0),
    (10, N'الهام نجفی', N'09332345670', 1010, N'یوسف آباد، خیابان 33، پلاک 4، واحد 1', NULL, 0, 2, 0, 0),
    (11, N'بهزاد قاسمی', N'09125554433', 1011, N'میدان فاطمی، مجتمع تجاری فاطمی، واحد 18', NULL, 0, 8, 0, 0),
    (12, N'شرکت داده پردازان نوین', N'09126667788', 1012, N'خیابان وزرا، کوچه 5، پلاک 20، طبقه 3', NULL, 0, 3, 0, 1),
    (13, N'مریم شریفی', N'09017778899', 1013, N'خیابان شهید گمنام، پلاک 7، واحد 6', N'سعادت آباد، خیابان سرو غربی، پلاک 24', 0, 6, 0, 0),
    (14, N'کیوان مرادی', N'09398887766', 1014, N'خیابان کارگر شمالی، کوچه 14، پلاک 2', NULL, 0, 5, 0, 0),
    (15, N'زهره عباسی', N'09104445566', 1015, N'خیابان مطهری، کوچه نیلوفر، پلاک 11', NULL, 0, 7, 0, 0);
SET IDENTITY_INSERT mrk.Customer OFF;

-- One default address per customer (CustomerAddressService).
SET IDENTITY_INSERT mrk.CustomersAddress ON;
INSERT mrk.CustomersAddress (Id, CustomerId, Address, IsDefault)
SELECT a.Id, a.CustomerId, CASE a.IsDefault WHEN 1 THEN c.Address1 ELSE c.Address2 END, a.IsDefault
FROM (VALUES (1, 1, 1), (2, 1, 0), (3, 2, 1), (4, 2, 0), (5, 3, 1), (6, 4, 1), (7, 5, 1), (8, 5, 0), (9, 6, 1), (10, 7, 1),
             (11, 7, 0), (12, 8, 1), (13, 9, 1), (14, 10, 1), (15, 11, 1), (16, 12, 1), (17, 13, 1), (18, 13, 0), (19, 14, 1),
             (20, 15, 1)) a(Id, CustomerId, IsDefault)
JOIN mrk.Customer c ON c.Id = a.CustomerId;
SET IDENTITY_INSERT mrk.CustomersAddress OFF;

SET IDENTITY_INSERT mrk.CustomersGroupMembership ON;
INSERT mrk.CustomersGroupMembership (Id, CustomerId, GroupId) VALUES
    (1, 1, 2), (2, 1, 6), (3, 2, 1), (4, 2, 2), (5, 3, 3), (6, 3, 1), (7, 4, 8), (8, 5, 7), (9, 5, 5), (10, 6, 6),
    (11, 6, 2), (12, 7, 2), (13, 7, 6), (14, 8, 5), (15, 8, 7), (16, 9, 4), (17, 10, 2), (18, 11, 8), (19, 11, 2),
    (20, 12, 3), (21, 13, 6), (22, 13, 7), (23, 14, 5), (24, 15, 7), (25, 15, 2);
SET IDENTITY_INSERT mrk.CustomersGroupMembership OFF;

-- Money paid into customer accounts: prepaid credit (customers 1, 2, 7, 10) and the companies' monthly settlements.
SET IDENTITY_INSERT mrk.CustomersAccountings ON;
INSERT mrk.CustomersAccountings (Id, CustomerId, Payment) VALUES
    (1, 1, 1500000), (2, 2, 3000000), (3, 3, 12000000), (4, 7, 10000000), (5, 7, 5000000), (6, 12, 20000000), (7, 10, 2000000);
SET IDENTITY_INSERT mrk.CustomersAccountings OFF;

-- Gender: 0 Male, 1 Female. ActiveType: 1 Active, 2 DeActive.
SET IDENTITY_INSERT mrk.Cashier ON;
INSERT mrk.Cashier (Id, FirstName, LastName, Gender, RelatedUserId, ActiveType) VALUES
    (1, N'سارا', N'محمدی', 1, @Sara, 1),
    (2, N'زهرا', N'مرادی', 1, @Zahra, 1);
SET IDENTITY_INSERT mrk.Cashier OFF;

-- Menu
SET IDENTITY_INSERT mrk.PrinterLocations ON;
INSERT mrk.PrinterLocations (Id, Name, ActiveType) VALUES
    (1, N'آشپزخانه گرم', 1), (2, N'پیتزا بار', 1), (3, N'بار نوشیدنی و قهوه', 1), (4, N'سالاد بار و دسر', 1),
    (5, N'آشپزخانه طبقه دوم', 2);
SET IDENTITY_INSERT mrk.PrinterLocations OFF;

-- Two levels (Configs.CategoryType = Couple). Products hang only on categories without subcategories (ProductService).
SET IDENTITY_INSERT mrk.ProductCategories ON;
INSERT mrk.ProductCategories (Id, Name, Code, CategoryId, ActiveType, Description) VALUES
    (1, N'پیتزا', N'1', NULL, 1, N'پیتزای ایتالیایی با خمیر نازک و پیتزای آمریکایی با خمیر ضخیم'),
    (2, N'برگر', N'2', NULL, 1, N'برگرهای دست ساز گوشت گوساله و مرغ'),
    (3, N'ساندویچ', N'3', NULL, 1, N'ساندویچ های گرم و سرد در نان باگت'),
    (4, N'پیش غذا و سالاد', N'4', NULL, 1, N'سیب زمینی، سالاد، نان سیر و بال مرغ'),
    (5, N'نوشیدنی', N'5', NULL, 1, N'نوشیدنی های سرد و گرم'),
    (6, N'دسر', N'6', NULL, 1, N'کیک، چیزکیک و بستنی'),
    (7, N'منوی صبحانه', N'7', NULL, 2, N'سرو صبحانه از ابتدای آذر 1405 متوقف شده است'),
    (11, N'پیتزا ایتالیایی', N'11', 1, 1, N'خمیر نازک، پخت در تنور هیزمی'),
    (12, N'پیتزا آمریکایی', N'12', 1, 1, N'خمیر ضخیم با پنیر فراوان'),
    (21, N'برگر گوشت', N'21', 2, 1, N'برگر 150 گرمی گوشت خالص گوساله'),
    (22, N'برگر مرغ', N'22', 2, 1, N'فیله مرغ گریل یا سوخاری'),
    (31, N'ساندویچ گرم', N'31', 3, 1, N'ساندویچ های گریل شده'),
    (32, N'ساندویچ سرد', N'32', 3, 1, N'ساندویچ های آماده با نان تازه'),
    (51, N'نوشیدنی سرد', N'51', 5, 1, NULL),
    (52, N'نوشیدنی گرم', N'52', 5, 1, NULL);
SET IDENTITY_INSERT mrk.ProductCategories OFF;

-- Price: dine-in (salon). TakeOutPrice: takeout, phone and online orders. Product id = product code.
SET IDENTITY_INSERT mrk.Products ON;
INSERT mrk.Products (Id, Title, Code, Price, TakeOutPrice, SpecialCustomerPrice, Discount, CategoryId, Description, Discountable) VALUES
    (11, N'پیتزا مارگاریتا', N'11', 3900000, 3700000, 3500000, 0, 11, N'سس گوجه فرنگی، پنیر موتزارلا و ریحان تازه', 1),
    (12, N'پیتزا پپرونی', N'12', 4650000, 4450000, 4200000, 0, 11, N'پپرونی گوساله، پنیر موتزارلا و سس گوجه فرنگی', 1),
    (13, N'پیتزا چهار فصل', N'13', 4900000, 4700000, 4400000, 0, 11, N'ژامبون، قارچ، فلفل دلمه ای، زیتون و پنیر موتزارلا', 1),
    (14, N'پیتزا سبزیجات', N'14', 3800000, 3600000, 3400000, 200000, 11, N'قارچ، فلفل دلمه ای، ذرت، زیتون، گوجه گیلاسی و پنیر', 1),
    (15, N'پیتزا مخصوص', N'15', 5200000, 4950000, 4700000, 0, 12, N'ژامبون گوشت و مرغ، کالباس، قارچ، فلفل دلمه ای و پنیر', 1),
    (16, N'پیتزا مرغ و قارچ', N'16', 4800000, 4600000, 4300000, 0, 12, N'فیله مرغ مزه دار شده، قارچ، فلفل دلمه ای و پنیر', 1),
    (17, N'پیتزا گوشت و قارچ', N'17', 5400000, 5150000, 4850000, 0, 12, N'گوشت چرخ کرده گوساله، قارچ، پیاز و پنیر موتزارلا', 1),
    (18, N'پیتزا رست بیف', N'18', 5900000, 5600000, 5300000, 0, 12, N'رست بیف گوساله، قارچ، پیاز کاراملی و پنیر گودا', 1),
    (21, N'همبرگر کلاسیک', N'21', 3200000, 3050000, 2900000, 0, 21, N'برگر 150 گرمی گوساله، کاهو، گوجه، خیارشور و سس مخصوص', 1),
    (22, N'چیزبرگر', N'22', 3550000, 3400000, 3200000, 150000, 21, N'برگر 150 گرمی گوساله با پنیر گودا، کاهو و گوجه', 1),
    (23, N'دوبل برگر', N'23', 4900000, 4700000, 4400000, 0, 21, N'دو برگر 150 گرمی گوساله، پنیر چدار، پیاز و سس مخصوص', 1),
    (24, N'قارچ برگر', N'24', 3850000, 3700000, 3450000, 0, 21, N'برگر گوساله با سس قارچ و پنیر، کاهو و گوجه', 1),
    (25, N'چیکن برگر', N'25', 2950000, 2800000, 2650000, 0, 22, N'فیله مرغ گریل شده، کاهو، گوجه و سس مایونز', 1),
    (26, N'برگر مرغ سوخاری', N'26', 3250000, 3100000, 2900000, 0, 22, N'فیله مرغ سوخاری ترد، کلم، خیارشور و سس اسپایسی', 1),
    (31, N'هات داگ ویژه', N'31', 2450000, 2350000, 2200000, 0, 31, N'سوسیس آلمانی 90 درصد گوشت، پیاز کاراملی، خیارشور و سس خردل', 1),
    (32, N'ساندویچ فیله مرغ گریل', N'32', 2850000, 2700000, 2550000, 0, 31, N'فیله مرغ گریل شده با سبزیجات تازه در نان باگت', 1),
    (33, N'ساندویچ رست بیف', N'33', 3950000, 3800000, 3550000, 0, 31, N'رست بیف گوساله، قارچ، پنیر و پیاز کاراملی در نان باگت', 1),
    (34, N'ساندویچ کراکف', N'34', 2250000, 2150000, 2000000, 0, 31, N'سوسیس کراکف گریل شده با پنیر و سیب زمینی', 1),
    (35, N'ساندویچ الویه', N'35', 1650000, 1600000, 1500000, 0, 32, N'الویه خانگی با مرغ، خیارشور و گوجه در نان باگت', 1),
    (36, N'ساندویچ ژامبون مرغ', N'36', 1950000, 1900000, 1750000, 0, 32, N'ژامبون مرغ 90 درصد، پنیر گودا، کاهو و گوجه', 1),
    (37, N'ساندویچ کوکتل', N'37', 1850000, 1800000, 1650000, 0, 32, N'سوسیس کوکتل، خیارشور، گوجه و سس مایونز', 1),
    (41, N'سیب زمینی سرخ کرده', N'41', 1450000, 1400000, 1300000, 0, 4, N'سیب زمینی خلالی سرخ شده با ادویه مخصوص', 1),
    (42, N'سیب زمینی با پنیر و قارچ', N'42', 2150000, 2050000, 1950000, 0, 4, N'سیب زمینی سرخ کرده با قارچ تفت داده شده و پنیر پیتزا', 1),
    (43, N'سالاد سزار', N'43', 2650000, 2550000, 2400000, 0, 4, N'کاهو رسمی، فیله مرغ گریل، نان کروتان، پنیر پارمزان و سس سزار', 1),
    (44, N'سالاد فصل', N'44', 1250000, 1200000, 1100000, 0, 4, N'کاهو، گوجه، خیار، کلم قرمز و ذرت با سس فرانسوی', 1),
    (45, N'نان سیر', N'45', 1350000, 1300000, 1200000, 0, 4, N'نان پیتزا با کره سیر، جعفری و پنیر موتزارلا', 1),
    (46, N'بال مرغ سوخاری', N'46', 2350000, 2250000, 2100000, 0, 4, N'6 عدد بال مرغ سوخاری با سس باربیکیو', 1),
    (51, N'نوشابه قوطی', N'51', 450000, 450000, 400000, 0, 51, N'نوشابه 330 میلی لیتری کوکا، فانتا یا اسپرایت', 0),
    (52, N'دوغ محلی', N'52', 350000, 350000, 300000, 0, 51, N'دوغ محلی با نعنا، 330 میلی لیتر', 0),
    (53, N'آب معدنی', N'53', 150000, 150000, 150000, 0, 51, N'آب معدنی 500 میلی لیتری', 0),
    (54, N'لیموناد', N'54', 950000, 900000, 850000, 0, 51, N'لیموناد تازه با نعنا و یخ', 0),
    (55, N'آب پرتقال طبیعی', N'55', 1150000, 1100000, 1000000, 0, 51, N'آب پرتقال تازه گرفته شده، 400 میلی لیتر', 0),
    (56, N'اسپرسو', N'56', 850000, 800000, 750000, 0, 52, N'اسپرسو دبل با دانه عربیکا', 0),
    (57, N'کاپوچینو', N'57', 1250000, 1200000, 1100000, 0, 52, N'اسپرسو با شیر و فوم شیر', 0),
    (58, N'چای', N'58', 350000, 350000, 300000, 0, 52, N'چای ایرانی دم کرده', 0),
    (59, N'لاته', N'59', 1350000, 1300000, 1200000, 0, 52, N'اسپرسو با شیر داغ', 0),
    (61, N'چیزکیک', N'61', 1750000, 1700000, 1600000, 0, 6, N'چیزکیک نیویورکی با سس توت فرنگی', 1),
    (62, N'کیک شکلاتی', N'62', 1550000, 1500000, 1400000, 100000, 6, N'کیک شکلاتی خیس با گاناش', 1),
    (63, N'بستنی وانیلی', N'63', 950000, 900000, 850000, 0, 6, N'دو اسکوپ بستنی وانیلی با سس شکلات', 1),
    (71, N'املت ویژه', N'71', 1850000, 1800000, 1650000, 0, 7, N'املت گوجه با قارچ و پنیر، همراه نان', 1),
    (72, N'نیمرو با نان تست', N'72', 1450000, 1400000, 1300000, 0, 7, N'دو عدد تخم مرغ نیمرو با نان تست و کره', 1);
SET IDENTITY_INSERT mrk.Products OFF;

SET IDENTITY_INSERT mrk.Toppings ON;
INSERT mrk.Toppings (Id, Name, Price) VALUES
    (1, N'پنیر موتزارلا اضافه', 650000), (2, N'قارچ اضافه', 450000), (3, N'بیکن گوساله', 850000), (4, N'هالوپینو', 300000),
    (5, N'زیتون سیاه', 350000), (6, N'پنیر چدار', 550000), (7, N'تخم مرغ', 250000), (8, N'سس قارچ', 400000),
    (9, N'سس اسپایسی', 150000), (10, N'پیاز کاراملی', 300000), (11, N'پپرونی اضافه', 750000), (12, N'سس پنیر', 450000);
SET IDENTITY_INSERT mrk.Toppings OFF;

-- Toppings the order screen offers for each product.
SET IDENTITY_INSERT mrk.ProductToppings ON;
WITH Pairs AS (
    SELECT p.Id AS ProductId, t.Id AS ToppingId
    FROM (VALUES (11), (12), (13), (14), (15), (16), (17), (18)) p(Id)                         -- pizzas
    CROSS JOIN (VALUES (1), (2), (4), (5), (11)) t(Id)
    UNION ALL
    SELECT p.Id, t.Id FROM (VALUES (21), (22), (23), (24)) p(Id)                               -- beef burgers
    CROSS JOIN (VALUES (2), (3), (4), (6), (7), (10)) t(Id)
    UNION ALL
    SELECT p.Id, t.Id FROM (VALUES (25), (26), (31), (32), (33), (34)) p(Id)                   -- chicken burgers, hot sandwiches
    CROSS JOIN (VALUES (4), (6), (9)) t(Id)
    UNION ALL
    SELECT p.Id, t.Id FROM (VALUES (41), (42)) p(Id) CROSS JOIN (VALUES (8), (9), (12)) t(Id)  -- fries
    UNION ALL
    SELECT 45, 1 UNION ALL SELECT 45, 5 UNION ALL SELECT 46, 9 UNION ALL SELECT 46, 12)
INSERT mrk.ProductToppings (Id, ProductId, ToppingId)
SELECT ROW_NUMBER() OVER (ORDER BY ProductId, ToppingId), ProductId, ToppingId FROM Pairs;
SET IDENTITY_INSERT mrk.ProductToppings OFF;

-- Ready-made notes the cashier picks when writing an order line's description.
SET IDENTITY_INSERT mrk.ProductDescriptions ON;
WITH Notes AS (
    SELECT p.Id AS ProductId, n.Seq, n.Note
    FROM (VALUES (11), (12), (13), (14), (15), (16), (17), (18)) p(Id)
    CROSS JOIN (VALUES (1, N'برش 8 تکه'), (2, N'تند باشد'), (3, N'سس کچاپ اضافه'), (4, N'خوب برشته شود')) n(Seq, Note)
    UNION ALL
    SELECT p.Id, n.Seq, n.Note FROM (VALUES (21), (22), (23), (24)) p(Id)
    CROSS JOIN (VALUES (1, N'بدون پیاز'), (2, N'بدون خیارشور'), (3, N'گوشت مدیوم پخته شود'), (4, N'سس جداگانه')) n(Seq, Note)
    UNION ALL
    SELECT p.Id, n.Seq, n.Note FROM (VALUES (25), (26)) p(Id)
    CROSS JOIN (VALUES (1, N'بدون پیاز'), (2, N'بدون خیارشور'), (3, N'سس جداگانه')) n(Seq, Note)
    UNION ALL
    SELECT p.Id, n.Seq, n.Note FROM (VALUES (31), (32), (33), (34)) p(Id)
    CROSS JOIN (VALUES (1, N'بدون گوجه'), (2, N'تند باشد'), (3, N'نان تست شده')) n(Seq, Note)
    UNION ALL
    SELECT p.Id, n.Seq, n.Note FROM (VALUES (35), (36), (37)) p(Id)
    CROSS JOIN (VALUES (1, N'بدون خیارشور'), (2, N'بدون گوجه'), (3, N'سس جداگانه')) n(Seq, Note)
    UNION ALL
    SELECT p.Id, n.Seq, n.Note FROM (VALUES (41), (42), (46)) p(Id)
    CROSS JOIN (VALUES (1, N'نمک کم'), (2, N'سس جداگانه')) n(Seq, Note)
    UNION ALL
    SELECT p.Id, n.Seq, n.Note FROM (VALUES (43), (44)) p(Id)
    CROSS JOIN (VALUES (1, N'سس جداگانه'), (2, N'بدون پیاز')) n(Seq, Note)
    UNION ALL
    SELECT 45, 1, N'سیر زیاد' UNION ALL SELECT 45, 2, N'خوب برشته شود'
    UNION ALL
    SELECT p.Id, n.Seq, n.Note FROM (VALUES (51), (52), (53), (54), (55)) p(Id)
    CROSS JOIN (VALUES (1, N'بدون یخ'), (2, N'خنک باشد')) n(Seq, Note)
    UNION ALL
    SELECT p.Id, n.Seq, n.Note FROM (VALUES (56), (57), (58), (59)) p(Id)
    CROSS JOIN (VALUES (1, N'شکر جداگانه'), (2, N'داغ باشد')) n(Seq, Note)
    UNION ALL
    SELECT p.Id, n.Seq, n.Note FROM (VALUES (61), (62), (63)) p(Id)
    CROSS JOIN (VALUES (1, N'بسته بندی جداگانه'), (2, N'همراه با شمع تولد')) n(Seq, Note)
    UNION ALL
    SELECT p.Id, n.Seq, n.Note FROM (VALUES (71), (72)) p(Id)
    CROSS JOIN (VALUES (1, N'نان اضافه'), (2, N'کم نمک')) n(Seq, Note))
INSERT mrk.ProductDescriptions (Id, Description, ProductId)
SELECT ROW_NUMBER() OVER (ORDER BY ProductId, Seq), Note, ProductId FROM Notes;
SET IDENTITY_INSERT mrk.ProductDescriptions OFF;

-- Which kitchen printer prints each product's ticket. The second-floor kitchen (5) is closed and prints nothing.
SET IDENTITY_INSERT mrk.PrinterProduct ON;
INSERT mrk.PrinterProduct (Id, ProductId, PrinterId)
SELECT ROW_NUMBER() OVER (ORDER BY p.Id), p.Id,
       CASE WHEN p.CategoryId IN (11, 12) OR p.Id = 45 THEN 2            -- pizza oven
            WHEN p.CategoryId IN (51, 52) THEN 3                          -- drinks and coffee bar
            WHEN p.CategoryId IN (32, 6) OR p.Id IN (43, 44) THEN 4       -- cold sandwiches, salads, desserts
            ELSE 1 END                                                    -- hot kitchen
FROM mrk.Products p;
SET IDENTITY_INSERT mrk.PrinterProduct OFF;

-- Orders of the last week of Aban/early Azar 1405. OrderNumber restarts at 1 every day (OrderService.AddAsync).
-- SettleType: 0 Card, 1 Cash, 2 CardAndCash, 3 Accounting (paid from the customer's account).
-- Cash orders carry the cashier of the user who registered them; other orders have no cashier (OrderService).
-- Phone and online orders are delivered to one of the customer's addresses. Orders 17 and 18 are still open.
-- Totals start at 0 and are computed from the lines further down; Cash holds the cash part of card-and-cash orders.
SET IDENTITY_INSERT mrk.Orders ON;
INSERT mrk.Orders (Id, OrderDate, OrderTime, OrderNumber, OrderType, CustomerId, IsSpecialCustomer, AddressId, SettleType,
                   IsSettled, CashAmount, CardAmount, AccountingAmount, CashierId, DiscountType, PercentDiscount,
                   DiscountAmount, ProductAmount, PaymentAmount, RoundType, RoundAmount, UpsertDate, UpsertUserId)
SELECT o.Id, o.D, CAST(o.T AS time), o.No, o.OrderType, o.CustomerId, ISNULL(c.IsSpecial, 0), o.AddressId, o.SettleType,
       o.IsSettled, o.Cash, 0, 0, o.CashierId, o.DiscountType, o.PercentDiscount,
       o.DiscountAmount, 0, 0, @RoundType, 0, DATEADD(minute, DATEDIFF(minute, '00:00', CAST(o.T AS time)), CAST(o.D AS datetime2)), o.UserId
FROM (VALUES
    -- Id, date, time, number, type, customer, address, settle, settled, cash, cashier, discount type, percent, amount, user
    (1, '2026-11-24', '12:35', 1, 0, NULL, NULL, 0, 1, 0, NULL, 0, 0, 0, @Sara),
    (2, '2026-11-24', '13:10', 2, 1, 1, NULL, 1, 1, 0, 1, 0, 0, 0, @Sara),
    (3, '2026-11-24', '20:45', 3, 2, 3, 5, 3, 1, 0, NULL, 0, 0, 0, @Zahra),
    (4, '2026-11-25', '12:20', 1, 0, 2, NULL, 2, 1, 2000000, 1, 0, 0, 0, @Sara),
    (5, '2026-11-25', '14:05', 2, 3, 5, 8, 0, 1, 0, NULL, 0, 10, 0, @Sara),
    (6, '2026-11-25', '21:30', 3, 0, NULL, NULL, 1, 1, 0, 2, 1, 0, 300000, @Zahra),
    (7, '2026-11-26', '13:15', 1, 2, 7, 10, 3, 1, 0, NULL, 0, 0, 0, @Sara),
    (8, '2026-11-26', '19:40', 2, 0, NULL, NULL, 2, 1, 1000000, 2, 0, 0, 0, @Zahra),
    (9, '2026-11-26', '20:10', 3, 1, NULL, NULL, 0, 1, 0, NULL, 0, 0, 0, @Zahra),
    (10, '2026-11-26', '22:05', 4, 3, 8, 12, 0, 1, 0, NULL, 0, 15, 0, @Zahra),
    (11, '2026-11-27', '13:30', 1, 0, 9, NULL, 1, 1, 0, 1, 0, 0, 0, @Sara),
    (12, '2026-11-27', '20:50', 2, 2, 12, 16, 3, 1, 0, NULL, 0, 0, 0, @Zahra),
    (13, '2026-11-27', '21:15', 3, 0, NULL, NULL, 0, 1, 0, NULL, 0, 0, 0, @Zahra),
    (14, '2026-11-29', '12:45', 1, 1, 10, NULL, 0, 1, 0, NULL, 0, 0, 0, @Sara),
    (15, '2026-11-29', '20:30', 2, 0, NULL, NULL, 1, 1, 0, 2, 0, 10, 0, @Zahra),
    (16, '2026-11-30', '13:05', 1, 0, NULL, NULL, 0, 1, 0, NULL, 0, 0, 0, @Sara),
    (17, '2026-11-30', '20:15', 2, 2, 13, 17, NULL, 0, 0, NULL, 0, 0, 0, @Zahra),
    (18, '2026-11-30', '21:40', 3, 0, NULL, NULL, NULL, 0, 0, NULL, 0, 0, 0, @Zahra)
    ) o(Id, D, T, No, OrderType, CustomerId, AddressId, SettleType, IsSettled, Cash, CashierId, DiscountType, PercentDiscount,
        DiscountAmount, UserId)
LEFT JOIN mrk.Customer c ON c.Id = o.CustomerId;
SET IDENTITY_INSERT mrk.Orders OFF;

-- Line prices come from the menu exactly as the order screen sets them (FactorComponent, checked by OrderService):
-- special customers pay SpecialCustomerPrice without product discount; others pay Price in the salon, TakeOutPrice otherwise.
SET IDENTITY_INSERT mrk.OrderDetails ON;
INSERT mrk.OrderDetails (Id, OrderId, ProductId, Quantity, ToppingAmount, Price, Discount, Description)
SELECT d.Id, d.OrderId, d.ProductId, d.Quantity, 0,
       CASE WHEN o.IsSpecialCustomer = 1 THEN p.SpecialCustomerPrice WHEN o.OrderType = 0 THEN p.Price ELSE p.TakeOutPrice END,
       CASE WHEN o.IsSpecialCustomer = 1 THEN 0 ELSE p.Discount END, d.Description
FROM (VALUES
    (1, 1, 12, 1, NULL), (2, 1, 22, 1, N'بدون پیاز'), (3, 1, 41, 1, NULL), (4, 1, 51, 2, NULL),
    (5, 2, 21, 2, NULL), (6, 2, 41, 1, NULL), (7, 2, 52, 2, NULL),
    (8, 3, 15, 2, N'برش 8 تکه'), (9, 3, 16, 1, NULL), (10, 3, 43, 2, N'سس جداگانه'), (11, 3, 51, 4, NULL),
    (12, 4, 17, 1, NULL), (13, 4, 44, 1, NULL), (14, 4, 57, 2, NULL),
    (15, 5, 11, 1, NULL), (16, 5, 26, 2, N'بدون خیارشور'), (17, 5, 42, 1, NULL), (18, 5, 54, 2, NULL),
    (19, 6, 23, 2, N'گوشت مدیوم پخته شود'), (20, 6, 45, 1, NULL), (21, 6, 51, 2, NULL), (22, 6, 61, 2, NULL),
    (23, 7, 32, 1, N'نان تست شده'), (24, 7, 36, 1, NULL), (25, 7, 55, 1, NULL),
    (26, 8, 13, 1, NULL), (27, 8, 14, 1, NULL), (28, 8, 43, 1, NULL), (29, 8, 53, 2, NULL),
    (30, 9, 31, 2, NULL), (31, 9, 41, 2, NULL), (32, 9, 51, 2, NULL),
    (33, 10, 18, 1, NULL), (34, 10, 25, 1, NULL), (35, 10, 46, 1, NULL), (36, 10, 51, 2, NULL),
    (37, 11, 24, 1, NULL), (38, 11, 52, 1, NULL),
    (39, 12, 22, 4, N'سس جداگانه'), (40, 12, 25, 3, NULL), (41, 12, 41, 4, NULL), (42, 12, 51, 6, NULL),
    (43, 13, 12, 1, N'تند باشد'), (44, 13, 15, 1, NULL), (45, 13, 45, 1, NULL), (46, 13, 51, 3, NULL),
    (47, 14, 33, 1, NULL), (48, 14, 35, 2, NULL), (49, 14, 52, 2, NULL),
    (50, 15, 16, 1, NULL), (51, 15, 21, 1, NULL), (52, 15, 44, 1, NULL), (53, 15, 62, 1, NULL), (54, 15, 56, 2, NULL),
    (55, 16, 34, 1, NULL), (56, 16, 58, 2, NULL),
    (57, 17, 17, 1, N'برش 8 تکه'), (58, 17, 42, 1, NULL), (59, 17, 51, 2, NULL),
    (60, 18, 11, 1, NULL), (61, 18, 23, 1, NULL), (62, 18, 63, 2, NULL), (63, 18, 51, 2, NULL)
    ) d(Id, OrderId, ProductId, Quantity, Description)
JOIN mrk.Orders o ON o.Id = d.OrderId
JOIN mrk.Products p ON p.Id = d.ProductId;
SET IDENTITY_INSERT mrk.OrderDetails OFF;

-- Extra toppings per unit of the line, at the topping's menu price; only toppings the product offers.
SET IDENTITY_INSERT mrk.OrderDetailToppings ON;
INSERT mrk.OrderDetailToppings (Id, OrderDetailId, ToppingId, Price, Quantity)
SELECT x.Id, x.OrderDetailId, x.ToppingId, t.Price, x.Quantity
FROM (VALUES (1, 1, 1, 1), (2, 5, 6, 1), (3, 6, 12, 1), (4, 12, 2, 1), (5, 15, 5, 1), (6, 15, 4, 1), (7, 19, 3, 1),
             (8, 19, 7, 1), (9, 30, 6, 1), (10, 30, 4, 1), (11, 35, 9, 1), (12, 43, 11, 2), (13, 43, 1, 1), (14, 50, 2, 1),
             (15, 51, 10, 1), (16, 61, 6, 1)) x(Id, OrderDetailId, ToppingId, Quantity)
JOIN mrk.Toppings t ON t.Id = x.ToppingId;
SET IDENTITY_INSERT mrk.OrderDetailToppings OFF;

-- Totals, exactly as OrderService validates them.
UPDATE d SET ToppingAmount = ISNULL((SELECT SUM(t.Price * t.Quantity) FROM mrk.OrderDetailToppings t WHERE t.OrderDetailId = d.Id), 0)
FROM mrk.OrderDetails d;

UPDATE o SET ProductAmount = (SELECT SUM(d.Quantity * (d.Price - d.Discount + d.ToppingAmount)) FROM mrk.OrderDetails d WHERE d.OrderId = o.Id)
FROM mrk.Orders o;

UPDATE mrk.Orders SET DiscountAmount = PercentDiscount * ProductAmount / 100 WHERE DiscountType = 0;
UPDATE mrk.Orders SET RoundAmount = -((ProductAmount - DiscountAmount) % @RoundAmount);       -- round down
UPDATE mrk.Orders SET PaymentAmount = ProductAmount - DiscountAmount + RoundAmount;
UPDATE mrk.Orders
SET CardAmount = CASE SettleType WHEN 0 THEN PaymentAmount WHEN 2 THEN PaymentAmount - CashAmount ELSE 0 END,
    CashAmount = CASE SettleType WHEN 1 THEN PaymentAmount WHEN 2 THEN CashAmount ELSE 0 END,
    AccountingAmount = CASE SettleType WHEN 3 THEN PaymentAmount ELSE 0 END
WHERE IsSettled = 1;

-- Account balance = money paid in minus orders paid from the account. The two companies may go negative.
UPDATE c
SET AccountBalance = CAST(ISNULL((SELECT SUM(a.Payment) FROM mrk.CustomersAccountings a WHERE a.CustomerId = c.Id), 0)
                        - ISNULL((SELECT SUM(o.AccountingAmount) FROM mrk.Orders o WHERE o.CustomerId = c.Id), 0) AS int)
FROM mrk.Customer c;

COMMIT TRANSACTION;
