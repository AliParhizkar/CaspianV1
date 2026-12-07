-- Sample data, part 5: Payment and Receipt (par). Provinces and cities, Iranian banks and their branches, the company's
-- own branches, bank account types, currencies, and the company's bank accounts.
-- Validation that shapes this data (PaymentAndReceipt.Service):
--   * names and titles are unique in their table; bank branch names and codes are unique across ALL banks, so no two
--     banks share a branch name such as "Central branch"; a city name is unique within its province;
--   * telephone numbers are 8 to 11 digits, start with 0 and not with 09; web sites are absolute http(s) URLs;
--   * a Sheba (IBAN) number is exactly 26 characters: IR + 24 digits, with no separators. The numbers below carry valid
--     ISO 13616 check digits; the bank code inside each Sheba equals the bank's Code;
--   * a bank account has a reserve balance or a credit limit, never both.
-- BankAccountPage works around a page bug: when it opens an account for editing it loads the account by
-- BankBranchId with SingleAsync and then uses the branch id as the bank id. So every bank branch holds at most one
-- account, and each branch that holds one has the same id as its bank (ids 1 to 15). Other branches start at 101.
-- Bank account 1 and 2 match the bank accounts in 01-accounting.sql (101040001 Bank Melli, 101030001 Bank Mellat).
-- Runs only while every par table is empty, so it never mixes with real data.
SET XACT_ABORT ON;
SET NOCOUNT ON;
IF EXISTS (SELECT 1 FROM par.provinces) OR EXISTS (SELECT 1 FROM par.Cities) OR EXISTS (SELECT 1 FROM par.Banks)
   OR EXISTS (SELECT 1 FROM par.BankBranches) OR EXISTS (SELECT 1 FROM par.Branches) OR EXISTS (SELECT 1 FROM par.BankAccountType)
   OR EXISTS (SELECT 1 FROM par.Currencies) OR EXISTS (SELECT 1 FROM par.BankAccount)
BEGIN
    PRINT 'Payment and receipt already has data; sample data skipped.';
    RETURN;
END;
BEGIN TRANSACTION;

SET IDENTITY_INSERT par.provinces ON;
INSERT par.provinces (Id, Name) VALUES
    (1, N'تهران'), (2, N'اصفهان'), (3, N'خراسان رضوی'), (4, N'آذربایجان شرقی'), (5, N'فارس'),
    (6, N'خوزستان'), (7, N'گیلان'), (8, N'مازندران'), (9, N'البرز'), (10, N'یزد');
SET IDENTITY_INSERT par.provinces OFF;

-- City id = province id followed by a two-digit number.
SET IDENTITY_INSERT par.Cities ON;
INSERT par.Cities (Id, ProvinceId, Name) VALUES
    (101, 1, N'تهران'), (102, 1, N'شهریار'),
    (201, 2, N'اصفهان'), (202, 2, N'کاشان'),
    (301, 3, N'مشهد'), (302, 3, N'نیشابور'),
    (401, 4, N'تبریز'), (402, 4, N'مراغه'),
    (501, 5, N'شیراز'), (502, 5, N'مرودشت'),
    (601, 6, N'اهواز'), (602, 6, N'آبادان'),
    (701, 7, N'رشت'), (702, 7, N'بندر انزلی'),
    (801, 8, N'ساری'), (802, 8, N'بابل'),
    (901, 9, N'کرج'), (902, 9, N'فردیس'),
    (1001, 10, N'یزد'), (1002, 10, N'اردکان');
SET IDENTITY_INSERT par.Cities OFF;

-- BankType: 0 Bank, 1 FinancialInstitution (credit institution), 2 InterestFreeFund. Code: the bank's three-digit
-- identifier in Sheba numbers; the staff loan fund has none.
SET IDENTITY_INSERT par.Banks ON;
INSERT par.Banks (Id, Name, BankType, Code, Tell, WebSite, Description) VALUES
    (1, N'بانک ملی ایران', 0, N'017', N'02164661000', N'https://bmi.ir', N'بانک تجاری دولتی با گسترده ترین شبکه شعب در کشور'),
    (2, N'بانک ملت', 0, N'012', N'02182961000', N'https://www.bankmellat.ir', N'بانک تجاری؛ حساب اصلی دریافت از مشتریان'),
    (3, N'بانک تجارت', 0, N'018', N'02188826690', N'https://www.tejaratbank.ir', N'بانک تجاری؛ سپرده های کوتاه مدت شرکت'),
    (4, N'بانک صادرات ایران', 0, N'019', N'02164641000', N'https://www.bsi.ir', N'بانک تجاری؛ حساب جاری کارخانه اصفهان'),
    (5, N'بانک سپه', 0, N'015', N'02164041000', N'https://www.banksepah.ir', N'قدیمی ترین بانک ایرانی'),
    (6, N'بانک کشاورزی', 0, N'016', N'02184313000', N'https://www.bki.ir', N'بانک تخصصی بخش کشاورزی و صنایع تبدیلی'),
    (7, N'بانک مسکن', 0, N'014', N'02164731000', N'https://www.bank-maskan.ir', N'بانک تخصصی بخش مسکن و ساختمان'),
    (8, N'بانک پاسارگاد', 0, N'057', N'02182890000', N'https://www.bpi.ir', N'بانک خصوصی؛ حساب ارزی یورو برای واردات ماشین آلات'),
    (9, N'بانک سامان', 0, N'056', N'02163481000', N'https://www.sb24.ir', N'بانک خصوصی'),
    (10, N'بانک پارسیان', 0, N'054', N'02181151000', N'https://www.parsian-bank.ir', N'بانک خصوصی'),
    (11, N'بانک اقتصاد نوین', 0, N'055', N'02148032000', N'https://www.enbank.ir', N'بانک خصوصی؛ حساب ارزی درهم'),
    (12, N'بانک قرض الحسنه رسالت', 0, N'070', N'02184328000', N'https://www.rqbank.ir', N'بانک تخصصی قرض الحسنه؛ وام های کارکنان'),
    (13, N'موسسه اعتباری ملل', 1, N'075', N'02142727000', N'https://www.melalbank.ir', N'موسسه اعتباری دارای مجوز بانک مرکزی'),
    (14, N'موسسه اعتباری توسعه', 1, N'051', N'02188718000', NULL, N'موسسه اعتباری دارای مجوز بانک مرکزی'),
    (15, N'صندوق قرض الحسنه کارکنان', 2, NULL, N'02188674520', NULL, N'صندوق قرض الحسنه داخلی کارکنان شرکت');
SET IDENTITY_INSERT par.Banks OFF;

SET IDENTITY_INSERT par.BankBranches ON;
INSERT par.BankBranches (Id, BankId, Name, Code, CityId, Tel, Website, Address) VALUES
    -- One branch per bank with the bank's own id; the company's accounts are held here.
    (1, 1, N'شعبه ونک', N'0170', 101, N'02188771234', N'https://bmi.ir', N'تهران، میدان ونک، ابتدای خیابان ملاصدرا، پلاک 12'),
    (2, 2, N'شعبه مرکزی', N'65731', 101, N'02188306011', N'https://www.bankmellat.ir', N'تهران، خیابان طالقانی، نبش خیابان شهید موسوی'),
    (3, 3, N'شعبه میدان آرژانتین', N'0251', 101, N'02188723344', N'https://www.tejaratbank.ir', N'تهران، میدان آرژانتین، ابتدای خیابان الوند'),
    (4, 4, N'شعبه چهارباغ', N'3105', 201, N'03132224455', N'https://www.bsi.ir', N'اصفهان، خیابان چهارباغ عباسی، نبش کوچه شهید اشرفی'),
    (5, 5, N'شعبه بلوار کشاورز', N'0211', 101, N'02188962233', N'https://www.banksepah.ir', N'تهران، بلوار کشاورز، نبش خیابان قدس'),
    (6, 6, N'شعبه خیابان آمادگاه', N'3112', 201, N'03132211876', N'https://www.bki.ir', N'اصفهان، خیابان آمادگاه، روبروی هتل عباسی'),
    (7, 7, N'شعبه احمدآباد', N'5108', 301, N'05138412255', N'https://www.bank-maskan.ir', N'مشهد، خیابان احمدآباد، نبش عارف 2'),
    (8, 8, N'شعبه میرداماد', N'2071', 101, N'02122254410', N'https://www.bpi.ir', N'تهران، بلوار میرداماد، نرسیده به میدان مادر'),
    (9, 9, N'شعبه آبرسان', N'8491', 401, N'04133345566', N'https://www.sb24.ir', N'تبریز، چهارراه آبرسان، ابتدای خیابان پاستور جدید'),
    (10, 10, N'شعبه خیابان زند', N'4701', 501, N'07132334455', N'https://www.parsian-bank.ir', N'شیراز، خیابان زند، روبروی بیمارستان نمازی'),
    (11, 11, N'شعبه بلوار آفریقا', N'1158', 101, N'02126201122', N'https://www.enbank.ir', N'تهران، بلوار آفریقا، بالاتر از چهارراه جهان کودک'),
    (12, 12, N'شعبه قائم مقام فراهانی', N'1074', 101, N'02188530987', N'https://www.rqbank.ir', N'تهران، خیابان قائم مقام فراهانی، نبش کوچه دوازدهم'),
    (13, 13, N'شعبه سعادت آباد', N'0451', 101, N'02122087766', N'https://www.melalbank.ir', N'تهران، سعادت آباد، میدان کاج، ابتدای خیابان سرو'),
    (14, 14, N'شعبه یوسف آباد', N'5120', 101, N'02188712345', NULL, N'تهران، یوسف آباد، خیابان سید جمال الدین اسدآبادی'),
    (15, 15, N'دفتر مرکزی صندوق', NULL, 101, N'02188674520', NULL, N'تهران، خیابان ولیعصر، ساختمان دفتر مرکزی شرکت، طبقه همکف'),
    -- Other branches
    (101, 1, N'شعبه بازار تهران', N'0103', 101, N'02155612233', N'https://bmi.ir', N'تهران، خیابان پانزده خرداد، ورودی بازار بزرگ'),
    (102, 1, N'شعبه میدان امام اصفهان', N'3001', 201, N'03132215566', N'https://bmi.ir', N'اصفهان، میدان امام، ضلع شمالی'),
    (103, 1, N'شعبه کوهسنگی', N'5010', 301, N'05138443322', N'https://bmi.ir', N'مشهد، بلوار کوهسنگی، نبش کوهسنگی 15'),
    (104, 2, N'شعبه چهارراه نادری', N'60112', 601, N'06132224477', N'https://www.bankmellat.ir', N'اهواز، چهارراه نادری، ابتدای خیابان سلمان فارسی'),
    (105, 2, N'شعبه گلسار', N'60215', 701, N'01332116688', N'https://www.bankmellat.ir', N'رشت، بلوار گیلان، ابتدای گلسار'),
    (106, 3, N'شعبه میدان ساعت', N'4120', 401, N'04135567788', N'https://www.tejaratbank.ir', N'تبریز، میدان ساعت، جنب شهرداری'),
    (107, 3, N'شعبه بلوار جمهوری', N'2610', 901, N'02634412233', N'https://www.tejaratbank.ir', N'کرج، بلوار جمهوری اسلامی، نبش خیابان بهار'),
    (108, 4, N'شعبه میدان ولیعصر', N'0190', 101, N'02188904411', N'https://www.bsi.ir', N'تهران، میدان ولیعصر، ابتدای بلوار کشاورز'),
    (109, 5, N'شعبه بلوار امامت', N'5150', 301, N'05137623344', N'https://www.banksepah.ir', N'مشهد، بلوار امامت، نبش امامت 20'),
    (110, 6, N'شعبه میدان شهدا ساری', N'1160', 801, N'01133245566', N'https://www.bki.ir', N'ساری، میدان شهدا، ابتدای خیابان جمهوری'),
    (111, 8, N'شعبه چهارراه ملاصدرا', N'7105', 501, N'07136271122', N'https://www.bpi.ir', N'شیراز، خیابان ملاصدرا، نبش کوچه 5'),
    (112, 9, N'شعبه خیابان کاشانی', N'3510', 1001, N'03536285544', N'https://www.sb24.ir', N'یزد، خیابان آیت الله کاشانی، روبروی پارک آزادی'),
    (113, 10, N'شعبه کیانپارس', N'6105', 601, N'06133365544', N'https://www.parsian-bank.ir', N'اهواز، کیانپارس، خیابان پنجم غربی'),
    (114, 11, N'شعبه دروازه شیراز', N'3115', 201, N'03136693322', N'https://www.enbank.ir', N'اصفهان، میدان آزادی (دروازه شیراز)، ابتدای خیابان چمران');
SET IDENTITY_INSERT par.BankBranches OFF;

-- The company's own branches. ActiveType: 0 Enable, 1 Disable.
SET IDENTITY_INSERT par.Branches ON;
INSERT par.Branches (Id, Name, ActiveType, Address, Description) VALUES
    (1, N'دفتر مرکزی تهران', 0, N'تهران، خیابان ولیعصر، بالاتر از میدان ونک، پلاک 2450', N'ستاد مرکزی شرکت؛ خزانه داری و امور مالی'),
    (2, N'کارخانه اصفهان', 0, N'اصفهان، شهرک صنعتی مورچه خورت، خیابان پنجم، پلاک 18', N'واحد تولیدی؛ پرداخت به تامین کنندگان مواد اولیه'),
    (3, N'شعبه مشهد', 0, N'مشهد، بلوار سجاد، نبش سجاد 12', N'دفتر فروش استان های شمال شرق'),
    (4, N'شعبه تبریز', 0, N'تبریز، خیابان ولیعصر، فلکه بزرگ', N'دفتر فروش استان های شمال غرب'),
    (5, N'شعبه شیراز', 0, N'شیراز، بلوار چمران، نبش کوچه 21', N'دفتر فروش استان های جنوب'),
    (6, N'شعبه اهواز', 0, N'اهواز، کیانپارس، خیابان هفتم شرقی', N'دفتر فروش استان خوزستان'),
    (7, N'انبار مرکزی کرج', 0, N'کرج، جاده مخصوص، کیلومتر 5، شهرک صنعتی سیمین دشت', N'انبار مرکزی و توزیع کالا'),
    (8, N'شعبه رشت', 1, N'رشت، خیابان امام خمینی، نبش کوچه گلشن', N'از ابتدای سال 1405 غیرفعال شده است');
SET IDENTITY_INSERT par.Branches OFF;

SET IDENTITY_INSERT par.BankAccountType ON;
INSERT par.BankAccountType (Id, Title, HasCheckbook) VALUES
    (1, N'حساب جاری', 1),
    (2, N'حساب قرض الحسنه جاری', 1),
    (3, N'حساب قرض الحسنه پس انداز', 0),
    (4, N'سپرده سرمایه گذاری کوتاه مدت', 0),
    (5, N'سپرده سرمایه گذاری بلند مدت', 0),
    (6, N'حساب ارزی', 0);
SET IDENTITY_INSERT par.BankAccountType OFF;

SET IDENTITY_INSERT par.Currencies ON;
INSERT par.Currencies (Id, Title, ActiveType) VALUES
    (1, N'ریال ایران', 0), (2, N'دلار آمریکا', 0), (3, N'یورو', 0), (4, N'درهم امارات', 0),
    (5, N'یوان چین', 0), (6, N'لیر ترکیه', 0), (7, N'پوند انگلیس', 1), (8, N'روبل روسیه', 1);
SET IDENTITY_INSERT par.Currencies OFF;

-- ReserveBalance and CreditLimit are IRR (int columns, so at most about 2.1 billion rials).
SET IDENTITY_INSERT par.BankAccount ON;
INSERT par.BankAccount (Id, BranchId, BankAccountTypeId, BankBranchId, AccountNumber, CurrencyId, Shaba, ReserveBalance, CreditLimit) VALUES
    (1, 1, 1, 1, N'7654321', 1, N'IR840170000000000007654321', 300000000, NULL),
    (2, 1, 1, 2, N'1234567', 1, N'IR350120000000000001234567', NULL, 2000000000),
    (3, 1, 4, 3, N'1452369874', 1, N'IR250180000000001452369874', 1000000000, NULL),
    (4, 2, 1, 4, N'0218845963', 1, N'IR960190000000000218845963', NULL, 1500000000),
    (5, 2, 2, 6, N'854123697', 1, N'IR450160000000000854123697', NULL, NULL),
    (6, 3, 1, 7, N'4100845612', 1, N'IR310140000000004100845612', 100000000, NULL),
    (7, 1, 6, 8, N'207-110-9876543-1', 3, N'IR930570000020711098765431', NULL, NULL),
    (8, 4, 1, 9, N'849-810-1458963-1', 1, N'IR030560000084981014589631', 100000000, NULL),
    (9, 5, 1, 10, N'47001256398601', 1, N'IR620540000047001256398601', NULL, 500000000),
    (10, 1, 6, 11, N'115-850-4521369-1', 4, N'IR550550000011585045213691', NULL, NULL),
    (11, 1, 3, 12, N'1074581201', 1, N'IR060700000000001074581201', 50000000, NULL),
    (12, 1, 5, 13, N'0451236987', 1, N'IR660750000000000451236987', NULL, NULL);
SET IDENTITY_INSERT par.BankAccount OFF;

COMMIT TRANSACTION;
