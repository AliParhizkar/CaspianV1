-- Sample data, part 6: Investment / fixed assets (ivm). Locations, depreciation rules, the fixed asset coding, insurance
-- companies, exchange rates, asset units and who may use them, organizational units and posts, and service groups.
-- Validation that shapes this data (Investment.Service):
--   * names, titles and codes are unique in their table (location titles per location type, exchange rates per
--     currency and date, unit access per unit and user);
--   * fixed asset codes (InvestmentCodingService.LevelsLength = 1, 2, 3, 3, 3) are 1, 3, 6 ... digits long, start
--     with the parent's code, and Level is 1 for roots and the parent's Level + 1 below;
--   * a location code starts with its parent's code; continents have no parent, countries sit under a continent,
--     provinces under a country, and cities under a province or directly under a country;
--   * service group codes are as long as the sum of the ServiceGroupLevel lengths up to their level, start with the
--     parent's code, and sit one level below the parent; levels are defined in order;
--   * a depreciation rate is 1 to 100 percent and the useful life is above zero, even for the "no method" rules;
--   * every insurance company needs its own leaf accounting code (AccountingCodeId is unique and the page only lets
--     users pick accounts without children).
-- Depreciation rules follow the Iranian tax depreciation table (Direct Taxation Act, article 149): straight-line rules
-- store the useful life and 100 / life as the rate; declining-balance rules store the table's rate and a typical life.
-- Accounting: each insurance company uses its own prepaid-insurance detail account, 104020001 to 104020010,
-- which 01-accounting.sql creates.
-- Runs only while every ivm table is empty, so it never mixes with real data.
SET XACT_ABORT ON;
SET NOCOUNT ON;
IF EXISTS (SELECT 1 FROM ivm.Locations) OR EXISTS (SELECT 1 FROM ivm.DepreciationLawGroups) OR EXISTS (SELECT 1 FROM ivm.DepreciationLaws)
   OR EXISTS (SELECT 1 FROM ivm.InvestmentsCoding) OR EXISTS (SELECT 1 FROM ivm.InsuranceCompanies) OR EXISTS (SELECT 1 FROM ivm.Exchanges)
   OR EXISTS (SELECT 1 FROM ivm.ExchangeRates) OR EXISTS (SELECT 1 FROM ivm.InvestmentUnits) OR EXISTS (SELECT 1 FROM ivm.InvestmentUnitAccess)
   OR EXISTS (SELECT 1 FROM ivm.OrganUnits) OR EXISTS (SELECT 1 FROM ivm.OrganPosts) OR EXISTS (SELECT 1 FROM ivm.ServiceGroupLevel)
   OR EXISTS (SELECT 1 FROM ivm.ServiceGroups)
BEGIN
    PRINT 'Investment already has data; sample data skipped.';
    RETURN;
END;

DECLARE @Ahmadi int = (SELECT Id FROM cmn.Users WHERE UserName = N'h.ahmadi'),
        @Rezaei int = (SELECT Id FROM cmn.Users WHERE UserName = N'a.rezaei'),
        @Jafari int = (SELECT Id FROM cmn.Users WHERE UserName = N'n.jafari'),
        @Karimi int = (SELECT Id FROM cmn.Users WHERE UserName = N'r.karimi'),
        @Sadeghi int = (SELECT Id FROM cmn.Users WHERE UserName = N'm.sadeghi'),
        @PrepaidInsurance int = (SELECT Id FROM acc.AccountingCodes WHERE Code = N'10402');
IF @Ahmadi IS NULL OR @Rezaei IS NULL OR @Jafari IS NULL OR @Karimi IS NULL OR @Sadeghi IS NULL OR @PrepaidInsurance IS NULL
BEGIN
    PRINT 'Investment sample data needs 00-common.sql and 01-accounting.sql first; sample data skipped.';
    RETURN;
END;
BEGIN TRANSACTION;

-- LocationType: 0 Continent, 1 Country, 2 Province, 3 City.
SET IDENTITY_INSERT ivm.Locations ON;
INSERT ivm.Locations (Id, ParentId, Title, Code, LocationType) VALUES
    (1, NULL, N'آسیا', N'1', 0),
    (2, NULL, N'اروپا', N'2', 0),
    (11, 1, N'ایران', N'101', 1),
    (12, 1, N'ترکیه', N'102', 1),
    (13, 1, N'امارات متحده عربی', N'103', 1),
    (14, 1, N'چین', N'104', 1),
    (21, 2, N'آلمان', N'201', 1),
    (22, 2, N'ایتالیا', N'202', 1),
    (101, 11, N'تهران', N'10101', 2),
    (102, 11, N'اصفهان', N'10102', 2),
    (103, 11, N'خراسان رضوی', N'10103', 2),
    (104, 11, N'آذربایجان شرقی', N'10104', 2),
    (105, 11, N'فارس', N'10105', 2),
    (106, 11, N'خوزستان', N'10106', 2),
    (107, 11, N'البرز', N'10107', 2),
    (108, 11, N'گیلان', N'10108', 2),
    (1011, 101, N'تهران', N'1010101', 3),
    (1012, 101, N'شهریار', N'1010102', 3),
    (1021, 102, N'اصفهان', N'1010201', 3),
    (1022, 102, N'کاشان', N'1010202', 3),
    (1031, 103, N'مشهد', N'1010301', 3),
    (1032, 103, N'نیشابور', N'1010302', 3),
    (1041, 104, N'تبریز', N'1010401', 3),
    (1042, 104, N'مراغه', N'1010402', 3),
    (1051, 105, N'شیراز', N'1010501', 3),
    (1052, 105, N'مرودشت', N'1010502', 3),
    (1061, 106, N'اهواز', N'1010601', 3),
    (1062, 106, N'آبادان', N'1010602', 3),
    (1071, 107, N'کرج', N'1010701', 3),
    (1072, 107, N'فردیس', N'1010702', 3),
    (1081, 108, N'رشت', N'1010801', 3),
    (1082, 108, N'بندر انزلی', N'1010802', 3),
    -- Cities directly under a country
    (121, 12, N'استانبول', N'10201', 3),
    (131, 13, N'دبی', N'10301', 3),
    (141, 14, N'شانگهای', N'10401', 3),
    (211, 21, N'هامبورگ', N'20101', 3),
    (221, 22, N'میلان', N'20201', 3);
SET IDENTITY_INSERT ivm.Locations OFF;

SET IDENTITY_INSERT ivm.DepreciationLawGroups ON;
INSERT ivm.DepreciationLawGroups (Id, Name, Description) VALUES
    (1, N'ساختمان ها و تاسیسات', N'گروه ساختمان ها و تاسیسات جدول استهلاکات ماده 149 قانون مالیات های مستقیم'),
    (2, N'ماشین آلات و تجهیزات صنعتی', N'ماشین آلات تولیدی، ابزارآلات و تجهیزات آزمایشگاهی'),
    (3, N'وسایط نقلیه', N'خودروهای سواری، باری و ماشین آلات حمل مواد'),
    (4, N'اثاثه و منصوبات اداری', N'مبلمان، لوازم اداری و وسایل سرمایشی و گرمایشی'),
    (5, N'رایانه و تجهیزات ارتباطی', N'سخت افزار، شبکه و نرم افزارهای رایانه ای'),
    (6, N'دارایی های غیر قابل استهلاک', N'زمین و دارایی های در جریان تکمیل که مستهلک نمی شوند');
SET IDENTITY_INSERT ivm.DepreciationLawGroups OFF;

-- CalculateMethod: 0 Linear (straight-line), 1 Remain (declining balance), 2 None. The service requires a rate of 1 to
-- 100 and a useful life above zero even for method None, so the non-depreciable rules carry 1 percent and 99 years.
SET IDENTITY_INSERT ivm.DepreciationLaws ON;
INSERT ivm.DepreciationLaws (Id, DepreciationLawGroupId, Name, CalculateMethod, Rate, UsefulLife) VALUES
    (1, 1, N'ساختمان اسکلت بتنی و فلزی', 0, 4, 25),
    (2, 1, N'ساختمان آجری و سنگی', 1, 8, 20),
    (3, 1, N'سوله و ساختمان پیش ساخته', 0, 10, 10),
    (4, 1, N'تاسیسات ساختمانی و آسانسور', 1, 12, 15),
    (5, 2, N'ماشین آلات صنعتی عمومی', 0, 10, 10),
    (6, 2, N'ماشین آلات سنگین و راهسازی', 1, 25, 8),
    (7, 2, N'ابزارآلات و قالب های صنعتی', 0, 25, 4),
    (8, 2, N'تجهیزات آزمایشگاهی و اندازه گیری', 0, 20, 5),
    (9, 3, N'خودروی سواری و ون', 1, 25, 6),
    (10, 3, N'وانت، کامیونت و کامیون', 1, 25, 8),
    (11, 3, N'لیفتراک و جرثقیل', 1, 20, 10),
    (12, 4, N'مبلمان و اثاثه اداری', 0, 10, 10),
    (13, 4, N'لوازم سرمایشی و گرمایشی اداری', 0, 20, 5),
    (14, 5, N'رایانه و تجهیزات جانبی', 0, 33, 3),
    (15, 5, N'تجهیزات شبکه و مخابراتی', 0, 20, 5),
    (16, 5, N'نرم افزارهای رایانه ای', 0, 33, 3),
    (17, 6, N'زمین', 2, 1, 99),
    (18, 6, N'دارایی در جریان تکمیل', 2, 1, 99);
SET IDENTITY_INSERT ivm.DepreciationLaws OFF;

-- Fixed asset coding: level 1 = 1 digit, level 2 = 3 digits, level 3 = 6 digits.
SET IDENTITY_INSERT ivm.InvestmentsCoding ON;
INSERT ivm.InvestmentsCoding (Id, Code, Name, ParentId, Level, DepreciationLawId, Description) VALUES
    (1, N'1', N'زمین', NULL, 1, 17, N'زمین مستهلک نمی شود'),
    (2, N'2', N'ساختمان', NULL, 1, 1, NULL),
    (3, N'3', N'تاسیسات', NULL, 1, 4, NULL),
    (4, N'4', N'ماشین آلات و تجهیزات', NULL, 1, 5, NULL),
    (5, N'5', N'وسایط نقلیه', NULL, 1, 9, NULL),
    (6, N'6', N'اثاثه و منصوبات', NULL, 1, 12, NULL),
    (7, N'7', N'رایانه و تجهیزات ارتباطی', NULL, 1, 14, NULL),
    (8, N'8', N'دارایی های در جریان تکمیل', NULL, 1, 18, N'پس از بهره برداری به گروه مربوط منتقل می شود'),
    (11, N'101', N'زمین کارخانه', 1, 2, 17, N'شهرک صنعتی مورچه خورت اصفهان'),
    (12, N'102', N'زمین ساختمان اداری', 1, 2, 17, N'دفتر مرکزی تهران'),
    (21, N'201', N'ساختمان اداری', 2, 2, 1, NULL),
    (22, N'202', N'سوله تولیدی', 2, 2, 3, NULL),
    (23, N'203', N'ساختمان انبار', 2, 2, 2, N'انبار مرکزی کرج'),
    (31, N'301', N'تاسیسات برق و برق اضطراری', 3, 2, 4, NULL),
    (32, N'302', N'تاسیسات سرمایش و گرمایش', 3, 2, 4, NULL),
    (41, N'401', N'ماشین آلات خط تولید', 4, 2, 5, NULL),
    (42, N'402', N'تجهیزات آزمایشگاه کنترل کیفیت', 4, 2, 8, NULL),
    (51, N'501', N'خودروی سواری', 5, 2, 9, NULL),
    (52, N'502', N'وانت و کامیون', 5, 2, 10, NULL),
    (53, N'503', N'لیفتراک', 5, 2, 11, NULL),
    (61, N'601', N'مبلمان اداری', 6, 2, 12, NULL),
    (62, N'602', N'کولر و بخاری', 6, 2, 13, NULL),
    (71, N'701', N'رایانه و لپ تاپ', 7, 2, 14, NULL),
    (72, N'702', N'تجهیزات شبکه', 7, 2, 15, NULL),
    (73, N'703', N'نرم افزار', 7, 2, 16, N'نرم افزارهای دارای مجوز دائمی'),
    (81, N'801', N'توسعه سوله تولیدی', 8, 2, 18, N'پروژه توسعه خط تولید دو، پیشرفت فیزیکی 60 درصد'),
    (411, N'401001', N'دستگاه تزریق پلاستیک', 41, 3, 5, NULL),
    (412, N'401002', N'دستگاه پرس هیدرولیک', 41, 3, 5, NULL),
    (413, N'401003', N'کمپرسور هوای صنعتی', 41, 3, 5, NULL),
    (511, N'501001', N'دنا پلاس', 51, 3, 9, NULL),
    (512, N'501002', N'پژو پارس', 51, 3, 9, NULL),
    (521, N'502001', N'وانت نیسان زامیاد', 52, 3, 10, NULL),
    (522, N'502002', N'کامیونت ایسوزو', 52, 3, 10, NULL),
    (611, N'601001', N'میز و صندلی مدیریتی', 61, 3, 12, NULL),
    (711, N'701001', N'رایانه رومیزی', 71, 3, 14, NULL),
    (712, N'701002', N'لپ تاپ', 71, 3, 14, NULL),
    (713, N'701003', N'چاپگر و اسکنر', 71, 3, 14, NULL);
SET IDENTITY_INSERT ivm.InvestmentsCoding OFF;

-- InsuranceCompanyType: 0 Main (insurer), 1 Agancy (agency). ProvinceId and CityId are Locations.
SET IDENTITY_INSERT ivm.InsuranceCompanies ON;
INSERT ivm.InsuranceCompanies (Id, Code, Name, AccountingCodeId, InsuranceCompanyType, NationalCode, EconomicCode, ProvinceId, CityId,
                               Tell, Fax, Email, Address, Description)
SELECT i.Id, i.Code, i.Name, ac.Id, i.CompanyType, i.NationalCode, i.EconomicCode, i.ProvinceId, i.CityId, i.Tell, i.Fax, i.Email, i.Address, i.Description
FROM (VALUES
    (1, N'101', N'بیمه ایران', N'104020001', 0, N'10100835071', N'411111173845', 101, 1011, N'02188954712', N'02188954713', N'info@iraninsurance.ir',
        N'تهران، خیابان استاد نجات اللهی، ساختمان مرکزی بیمه ایران', N'بیمه نامه آتش سوزی ساختمان ها و ماشین آلات کارخانه اصفهان'),
    (2, N'102', N'بیمه آسیا', N'104020002', 0, N'10101243902', N'411113564829', 101, 1011, N'02188901234', N'02188901235', N'info@bimehasia.ir',
        N'تهران، خیابان طالقانی، نبش خیابان بندر انزلی', N'بیمه بدنه و شخص ثالث ناوگان خودرویی شرکت'),
    (3, N'103', N'بیمه البرز', N'104020003', 0, N'10102361548', N'411114789236', 101, 1011, N'02188803311', N'02188803312', N'info@alborzins.ir',
        N'تهران، خیابان سهروردی شمالی، کوچه برازنده', N'بیمه مهندسی و شکست ماشین آلات خط تولید'),
    (4, N'104', N'بیمه دانا', N'104020004', 0, N'10101962773', N'411136547812', 101, 1011, N'02188707766', N'02188707767', N'info@dana-insurance.ir',
        N'تهران، خیابان شهید بهشتی، خیابان پاکستان', N'بیمه آتش سوزی و سرقت انبار مرکزی کرج'),
    (5, N'105', N'بیمه پارسیان', N'104020005', 0, N'10102487316', N'411145896321', 101, 1011, N'02188723450', N'02188723451', N'info@parsianinsurance.ir',
        N'تهران، خیابان ولیعصر، بالاتر از پارک ساعی', N'بیمه تجهیزات الکترونیک و رایانه ای'),
    (6, N'106', N'بیمه کارآفرین', N'104020006', 0, N'10102691054', N'411155478963', 101, 1011, N'02188334455', N'02188334456', N'info@karafarin-insurance.ir',
        N'تهران، خیابان سید جمال الدین اسدآبادی، نبش کوچه 41', N'بیمه باربری واردات ماشین آلات'),
    (7, N'107', N'بیمه معلم', N'104020007', 0, N'10102915638', N'411165824179', 101, 1011, N'02188826677', N'02188826678', N'info@bimehmoallem.ir',
        N'تهران، خیابان کریمخان زند، نبش خیابان ایرانشهر', N'بیمه مسئولیت مدنی کارفرما'),
    (8, N'201', N'نمایندگی بیمه ایران اصفهان', N'104020008', 1, N'10861045217', N'411316598742', 102, 1021, N'03136624455', N'03136624456', N'isfahan@iraninsurance.ir',
        N'اصفهان، خیابان شیخ صدوق شمالی، طبقه دوم ساختمان پارسیان', N'نمایندگی کد 4521؛ صدور و تمدید بیمه نامه های کارخانه'),
    (9, N'202', N'نمایندگی بیمه آسیا مشهد', N'104020009', 1, N'10380563291', N'411485263971', 103, 1031, N'05137681122', N'05137681123', N'mashhad@bimehasia.ir',
        N'مشهد، بلوار سجاد، بین سجاد 14 و 16', N'نمایندگی کد 3318؛ بیمه بدنه خودروهای شعبه مشهد'),
    (10, N'203', N'نمایندگی بیمه البرز تبریز', N'104020010', 1, N'10200874165', N'411247851369', 104, 1041, N'04135554433', N'04135554434', N'tabriz@alborzins.ir',
        N'تبریز، خیابان امام خمینی، روبروی بیمارستان امام', N'نمایندگی کد 2705؛ بیمه آتش سوزی دفتر تبریز')
) i (Id, Code, Name, AccountCode, CompanyType, NationalCode, EconomicCode, ProvinceId, CityId, Tell, Fax, Email, Address, Description)
JOIN acc.AccountingCodes ac ON ac.Code = i.AccountCode;
SET IDENTITY_INSERT ivm.InsuranceCompanies OFF;

SET IDENTITY_INSERT ivm.Exchanges ON;
INSERT ivm.Exchanges (Id, Name, Description) VALUES
    (1, N'دلار آمریکا', N'USD؛ ارز مرجع ثبت بهای ماشین آلات وارداتی'),
    (2, N'یورو', N'EUR؛ خرید ماشین آلات از آلمان و ایتالیا'),
    (3, N'پوند انگلیس', N'GBP'),
    (4, N'درهم امارات', N'AED؛ خرید قطعات و تجهیزات از دبی'),
    (5, N'یوان چین', N'CNY؛ خرید قالب ها و تجهیزات از چین'),
    (6, N'لیر ترکیه', N'TRY؛ خرید مواد و تجهیزات از ترکیه');
SET IDENTITY_INSERT ivm.Exchanges OFF;

-- IRR per unit of currency, on 1404/04/01, 1404/10/01, 1405/04/01 and 1405/08/01.
SET IDENTITY_INSERT ivm.ExchangeRates ON;
INSERT ivm.ExchangeRates (Id, ExchangeId, Date, Rate) VALUES
    (1, 1, '2025-06-22', 930000), (2, 1, '2025-12-22', 1300000), (3, 1, '2026-06-22', 1420000), (4, 1, '2026-10-23', 1530000),
    (5, 2, '2025-06-22', 1070000), (6, 2, '2025-12-22', 1520000), (7, 2, '2026-06-22', 1650000), (8, 2, '2026-10-23', 1780000),
    (9, 3, '2025-06-22', 1260000), (10, 3, '2025-12-22', 1750000), (11, 3, '2026-06-22', 1920000), (12, 3, '2026-10-23', 2060000),
    (13, 4, '2025-06-22', 253000), (14, 4, '2025-12-22', 354000), (15, 4, '2026-06-22', 387000), (16, 4, '2026-10-23', 417000),
    (17, 5, '2025-06-22', 129000), (18, 5, '2025-12-22', 181000), (19, 5, '2026-06-22', 197000), (20, 5, '2026-10-23', 213000),
    (21, 6, '2025-06-22', 23800), (22, 6, '2025-12-22', 30600), (23, 6, '2026-06-22', 31600), (24, 6, '2026-10-23', 32600);
SET IDENTITY_INSERT ivm.ExchangeRates OFF;

SET IDENTITY_INSERT ivm.InvestmentUnits ON;
INSERT ivm.InvestmentUnits (Id, Code, Title) VALUES
    (1, N'01', N'اموال دفتر مرکزی تهران'),
    (2, N'02', N'اموال کارخانه اصفهان'),
    (3, N'03', N'اموال شعبه مشهد'),
    (4, N'04', N'اموال شعبه تبریز'),
    (5, N'05', N'اموال شعبه شیراز'),
    (6, N'06', N'اموال انبار مرکزی کرج'),
    (7, N'07', N'اموال ناوگان حمل و نقل'),
    (8, N'08', N'تجهیزات فناوری اطلاعات');
SET IDENTITY_INSERT ivm.InvestmentUnits OFF;

-- h.ahmadi (Asset Manager) may use every unit; accountants and warehouse keepers the units they work with.
SET IDENTITY_INSERT ivm.InvestmentUnitAccess ON;
INSERT ivm.InvestmentUnitAccess (Id, UserId, InvestmentUnitId) VALUES
    (1, @Ahmadi, 1), (2, @Ahmadi, 2), (3, @Ahmadi, 3), (4, @Ahmadi, 4), (5, @Ahmadi, 5), (6, @Ahmadi, 6), (7, @Ahmadi, 7), (8, @Ahmadi, 8),
    (9, @Rezaei, 1), (10, @Rezaei, 2), (11, @Rezaei, 8),
    (12, @Jafari, 1), (13, @Jafari, 3), (14, @Jafari, 4), (15, @Jafari, 5),
    (16, @Karimi, 2), (17, @Karimi, 6),
    (18, @Sadeghi, 6), (19, @Sadeghi, 7);
SET IDENTITY_INSERT ivm.InvestmentUnitAccess OFF;

-- ActiveStatus: 0 Active, 1 Deactivate. Unit id = parent id followed by one digit.
SET IDENTITY_INSERT ivm.OrganUnits ON;
INSERT ivm.OrganUnits (Id, Title, Descript, ActiveStatus, ParentOrganUnitId) VALUES
    (1, N'مدیریت عامل', N'بالاترین واحد سازمانی شرکت', 0, NULL),
    (2, N'معاونت مالی و اداری', NULL, 0, 1),
    (3, N'معاونت بازرگانی', NULL, 0, 1),
    (4, N'معاونت تولید', N'مستقر در کارخانه اصفهان', 0, 1),
    (5, N'دفتر حسابرسی داخلی', N'زیر نظر مستقیم مدیرعامل', 0, 1),
    (21, N'امور مالی', N'حسابداری، خزانه داری و اموال', 0, 2),
    (22, N'منابع انسانی', NULL, 0, 2),
    (23, N'امور اداری و پشتیبانی', NULL, 0, 2),
    (24, N'فناوری اطلاعات', NULL, 0, 2),
    (31, N'فروش داخلی', NULL, 0, 3),
    (32, N'بازاریابی و تبلیغات', NULL, 0, 3),
    (33, N'خرید و تدارکات', NULL, 0, 3),
    (34, N'واحد صادرات', N'از سال 1404 غیرفعال؛ وظایف به فروش داخلی منتقل شد', 1, 3),
    (41, N'برنامه ریزی و کنترل تولید', NULL, 0, 4),
    (42, N'کنترل کیفیت', NULL, 0, 4),
    (43, N'نگهداری و تعمیرات', NULL, 0, 4),
    (44, N'انبار و لجستیک', NULL, 0, 4);
SET IDENTITY_INSERT ivm.OrganUnits OFF;

-- Post code = unit (two digits) followed by a two-digit sequence.
SET IDENTITY_INSERT ivm.OrganPosts ON;
INSERT ivm.OrganPosts (Id, Title, Code, ActiveStatus, Description, OrganUnitId) VALUES
    (1, N'مدیرعامل', N'0101', 0, NULL, 1),
    (2, N'مسئول دفتر مدیرعامل', N'0102', 0, NULL, 1),
    (3, N'معاون مالی و اداری', N'0201', 0, NULL, 2),
    (4, N'معاون بازرگانی', N'0301', 0, NULL, 3),
    (5, N'معاون تولید', N'0401', 0, NULL, 4),
    (6, N'مدیر حسابرسی داخلی', N'0501', 0, NULL, 5),
    (7, N'حسابرس داخلی', N'0502', 0, NULL, 5),
    (8, N'مدیر امور مالی', N'2101', 0, NULL, 21),
    (9, N'کارشناس حسابداری', N'2102', 0, NULL, 21),
    (10, N'کارشناس اموال', N'2103', 0, N'ثبت و برچسب گذاری اموال، محاسبه استهلاک و پیگیری بیمه اموال', 21),
    (11, N'مدیر منابع انسانی', N'2201', 0, NULL, 22),
    (12, N'کارشناس حقوق و دستمزد', N'2202', 0, NULL, 22),
    (13, N'مسئول امور اداری', N'2301', 0, NULL, 23),
    (14, N'کارپرداز', N'2302', 0, NULL, 23),
    (15, N'مدیر فناوری اطلاعات', N'2401', 0, NULL, 24),
    (16, N'کارشناس شبکه', N'2402', 0, NULL, 24),
    (17, N'مدیر فروش', N'3101', 0, NULL, 31),
    (18, N'کارشناس فروش', N'3102', 0, NULL, 31),
    (19, N'کارشناس بازاریابی', N'3201', 0, NULL, 32),
    (20, N'مدیر خرید', N'3301', 0, NULL, 33),
    (21, N'کارشناس خرید', N'3302', 0, NULL, 33),
    (22, N'کارشناس صادرات', N'3401', 1, N'همراه با واحد صادرات غیرفعال شد', 34),
    (23, N'مدیر برنامه ریزی تولید', N'4101', 0, NULL, 41),
    (24, N'سرپرست خط تولید', N'4102', 0, NULL, 41),
    (25, N'مدیر کنترل کیفیت', N'4201', 0, NULL, 42),
    (26, N'بازرس کنترل کیفیت', N'4202', 0, NULL, 42),
    (27, N'مدیر نگهداری و تعمیرات', N'4301', 0, NULL, 43),
    (28, N'تکنسین تعمیرات', N'4302', 0, NULL, 43),
    (29, N'مدیر انبار', N'4401', 0, NULL, 44),
    (30, N'انباردار', N'4402', 0, NULL, 44);
SET IDENTITY_INSERT ivm.OrganPosts OFF;

-- ServiceGroupLevelType: 0 Level1 ... 6 Level7. Code lengths 1 + 2 + 3, so codes are 1, 3 and 6 digits.
SET IDENTITY_INSERT ivm.ServiceGroupLevel ON;
INSERT ivm.ServiceGroupLevel (Id, Name, Length, LevelType, Description) VALUES
    (1, N'گروه اصلی', 1, 0, N'نوع کلی خدمات مرتبط با اموال'),
    (2, N'گروه فرعی', 2, 1, N'تفکیک هر گروه اصلی بر اساس نوع دارایی'),
    (3, N'نوع خدمت', 3, 2, N'خدمت قابل سفارش به پیمانکار');
SET IDENTITY_INSERT ivm.ServiceGroupLevel OFF;

SET IDENTITY_INSERT ivm.ServiceGroups ON;
INSERT ivm.ServiceGroups (Id, Code, Name, ServiceGroupLevelType, ParentId, Description) VALUES
    (1, N'1', N'خدمات تعمیر و نگهداری', 0, NULL, NULL),
    (2, N'2', N'خدمات بیمه و ارزیابی اموال', 0, NULL, NULL),
    (3, N'3', N'خدمات حمل و جابجایی اموال', 0, NULL, NULL),
    (4, N'4', N'خدمات پشتیبانی فناوری اطلاعات', 0, NULL, NULL),
    (5, N'5', N'خدمات ساختمان و تاسیسات', 0, NULL, NULL),
    (11, N'101', N'تعمیرات ماشین آلات تولیدی', 1, 1, NULL),
    (12, N'102', N'سرویس و تعمیر خودرو', 1, 1, NULL),
    (13, N'103', N'کالیبراسیون تجهیزات', 1, 1, NULL),
    (21, N'201', N'کارشناسی و ارزیابی اموال', 1, 2, NULL),
    (22, N'202', N'بازدید و برآورد خسارت', 1, 2, NULL),
    (31, N'301', N'حمل درون شهری', 1, 3, NULL),
    (32, N'302', N'حمل برون شهری', 1, 3, NULL),
    (41, N'401', N'پشتیبانی سخت افزار', 1, 4, NULL),
    (42, N'402', N'پشتیبانی شبکه و ارتباطات', 1, 4, NULL),
    (51, N'501', N'تعمیرات ساختمان', 1, 5, NULL),
    (52, N'502', N'سرویس تاسیسات سرمایشی و گرمایشی', 1, 5, NULL),
    (111, N'101001', N'تعمیر الکتروموتور', 2, 11, NULL),
    (112, N'101002', N'تعمیر سیستم هیدرولیک', 2, 11, NULL),
    (113, N'101003', N'تعویض قطعات مکانیکی', 2, 11, NULL),
    (121, N'102001', N'سرویس دوره ای خودرو', 2, 12, N'هر 10000 کیلومتر'),
    (122, N'102002', N'صافکاری و نقاشی خودرو', 2, 12, NULL),
    (131, N'103001', N'کالیبراسیون ترازو و باسکول', 2, 13, N'سالانه، با گواهی سازمان ملی استاندارد'),
    (211, N'201001', N'ارزیابی کارشناس رسمی دادگستری', 2, 21, N'برای تجدید ارزیابی و فروش اموال'),
    (221, N'202001', N'برآورد خسارت آتش سوزی', 2, 22, NULL),
    (311, N'301001', N'جابجایی اثاثه اداری', 2, 31, NULL),
    (321, N'302001', N'حمل ماشین آلات سنگین با کمرشکن', 2, 32, NULL),
    (411, N'401001', N'تعمیر رایانه و چاپگر', 2, 41, NULL),
    (421, N'402001', N'نگهداری شبکه و سرورها', 2, 42, N'قرارداد سالانه'),
    (511, N'501001', N'تعمیر سقف و عایق کاری', 2, 51, NULL),
    (521, N'502001', N'سرویس چیلر و هواساز', 2, 52, N'دو بار در سال، پیش از تابستان و زمستان');
SET IDENTITY_INSERT ivm.ServiceGroups OFF;

COMMIT TRANSACTION;
