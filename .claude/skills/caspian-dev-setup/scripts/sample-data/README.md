# Caspian sample data

Realistic demo data, so that every form shows meaningful content on a developer machine or a demo server. This is
demo data: it is never part of a migration, and applications built on Caspian don't get it.

Load it with `bash load-sample-data.sh "<server>" [database]` (database defaults to `caspian`). The script runs the
`NN-*.sql` files in name order. Seed the menus first (`seed-menus.sql`, step 4.6 of SKILL.md) so that the roles in
`00-common.sql` get their menu access.

## Order

| File | Schema | Depends on |
|---|---|---|
| `00-common.sql` | cmn: Persian calendar, sample users, roles, role memberships, role menu access | menus (optional) |
| `01-accounting.sql` | acc | 00 |
| `02-engine.sql` | cmn engine tables (report, rule, workflow, data model groups ...) | 00 |
| `03-demo.sql` | demo | 00 |
| `04-marketing.sql` | mrk | 00 |
| `05-payment-and-receipt.sql` | par | 00 |
| `06-investment.sql` | ivm | 00, 01 |
| `07-warehouse-procurement.sql` | wh and pcm, interleaved (they reference each other) | 00, 01 |

## Rules every script follows

- **Shape.** Start with `SET XACT_ABORT ON; SET NOCOUNT ON;`. Next comes a guard: if any table the script fills already has rows, `PRINT` a message and `RETURN`, so sample data never mixes with real data. Then one `BEGIN TRANSACTION` ... `COMMIT TRANSACTION`. Use no `GO`, because the whole file must be one batch for `RETURN` to work. `00-common.sql` is the exception: it fills shared tables, so it skips existing rows one by one instead.
- **Ids.** Insert explicit ids with `SET IDENTITY_INSERT <table> ON` ... `OFF`, one table at a time, so child rows can reference parents by number. Inside a module, number ids from 1. Leave gaps (for example 1xx, 2xx) where they make a hierarchy readable.
- **Cross-module references.**
  - Users: look them up by `UserName` into variables. Never hard-code user ids, and don't reference `guest`.
  - Accounting: look up accounts and cost centers by `Code`, for example `(SELECT Id FROM acc.AccountingCodes WHERE Code = N'70303')`.
- **Must pass the app's own validation**, so that users can edit and save sample records without errors. That means:
  - the column types, lengths, `NOT NULL`s, unique indexes and foreign keys in the database. Strings without `[MaxLength]` are `nvarchar(50)`;
  - enum values taken from the C# enums (check explicit numbering and `[Flags]`);
  - every `RuleFor(...)` in the module's `*.Service` classes (required, unique, custom checks).

  Never insert into computed columns.
- **Language.** The Demo module is English. Every other module is Persian: use Persian text, Iranian company, person, city and bank names, and `IRR` amounts with realistic magnitudes. Use Latin digits in codes and numbers.
- **Dates.** Use dates between 2025-03-21 (1404/01/01) and 2026-11-30, within `cmn.PersianDatesTable`, which covers 2024-03-20 to 2027-03-20.
- **Volume.** Grids show 5 rows per page by default. List pages get 8 to 20 rows; detail tables get 2 to 6 rows per master row. Fill every lookup that a form's combo boxes need.
- **Consistency.** Totals equal the sum of their lines, statuses match dates, trees are shallow and sensible, and codes follow the module's coding rules.
- **Binary columns** such as images or files stay `NULL`.

## Sample users (`00-common.sql`)

| UserName | Name | Roles |
|---|---|---|
| a.rezaei | Ali Rezaei | Accountant, Treasurer |
| s.mohammadi | Sara Mohammadi | Sales Manager |
| r.karimi | Reza Karimi | Warehouse Keeper |
| m.hosseini | Maryam Hosseini | Purchasing Agent |
| h.ahmadi | Hamid Ahmadi | Asset Manager |
| n.jafari | Neda Jafari | Accountant |
| m.sadeghi | Mohammad Sadeghi | Warehouse Keeper, Purchasing Agent |
| z.moradi | Zahra Moradi | Sales Manager |

They have no password, so nobody can sign in with them.

`07-warehouse-procurement.sql` adds more users the same way, skipping any that already exist:
- the purchasing staff `p.alavi` (Parisa Alavi) and `k.nouri` (Kamran Nouri);
- one user per supplier company, `sup.*`. `pcm.Suppliers.UserId` is required, and the pages show the supplier's name from its user.

## Accounting codes worth referencing (`01-accounting.sql`)

- **Cash and bank:** 10101 cash, 10103 Bank Mellat, 10104 Bank Melli, 101030001 / 101040001 bank accounts.
- **Receivables, customers:** 10201; detail accounts 102010001 to 102010003.
- **Inventory:** 10301 raw materials, 10302 finished goods, 10303 spare parts.
- **Fixed assets:** 20101 land, 20102 buildings, 20103 machinery, 20104 vehicles, 20105 furniture, 20106 accumulated depreciation.
- **Payables, suppliers:** 30101; detail accounts 301010001 to 301010003.
- **Costs:** 70303 asset insurance expense, 70401 to 70403 depreciation expense, 70305 transport.
- **Cost centers:**
  - 1 Production: 11, 12 production lines, 13 QC, 14 maintenance.
  - 2 Admin: 21 finance, 22 HR, 23 IT.
  - 3 Sales: 31, 32, 33.
  - 4 Logistics: 41 central warehouse, 42 purchasing, 43 transport.
