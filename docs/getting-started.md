# Getting started with Caspian

This guide takes you from a fresh clone to a running application. It then shows how to add your own page, with
business rules, to a module. It assumes you know C#, Blazor and Entity Framework Core.

Contents:

1. [Prerequisites](#1-prerequisites)
2. [Build](#2-build)
3. [Create the database](#3-create-the-database)
4. [Menus and sample data](#4-menus-and-sample-data)
5. [Run](#5-run)
6. [How a Caspian application is organized](#6-how-a-caspian-application-is-organized)
7. [Your first page](#7-your-first-page)
8. [Business rules](#8-business-rules)
9. [Languages and right-to-left layout](#languages-and-right-to-left-layout)
10. [Troubleshooting](#10-troubleshooting)

The commands below are for Git Bash, run from the repository root (the folder that contains `Caspian.sln`).

## 1. Prerequisites

- Windows.
- The [.NET 10 SDK](https://dotnet.microsoft.com/download/dotnet/10.0).
- Visual Studio 2026 (version 18) or later, with the **ASP.NET and web development** workload.
- SQL Server: Express, Developer or LocalDB.
- Internet access for the first NuGet restore.

## 2. Build

Open `Caspian.sln` in Visual Studio and choose **Build > Build Solution**. Or build from the command line with
Visual Studio's MSBuild:

```bash
MSB="$(cygpath -u "$("/c/Program Files (x86)/Microsoft Visual Studio/Installer/vswhere.exe" -latest -products '*' \
  -requires Microsoft.Component.MSBuild -find 'MSBuild\**\Bin\MSBuild.exe' | head -1)")"
"$MSB" Caspian.sln -restore -m -nologo -v:minimal
```

The first build restores many packages and can take more than 10 minutes. Later builds take under a minute. About
100 warnings are normal.

Two things to know:

- **Don't use `dotnet build`.** `Demo.Web` has a COM reference that only Visual Studio's MSBuild can resolve, and the
  TypeScript step needs the Node.js that comes with Visual Studio.
- **Use Build, not Rebuild.** A one-step Rebuild fails on this solution. To start clean, run Clean and then Build.

## 3. Create the database

### Connection string

Outside Production, the app uses the `TestDB` connection string in `Main/appsettings.json`. Its default server is
`localhost\SQLEXPRESS`. If your server is different, either edit `TestDB`, or override it for your machine only with
an environment variable:

```bash
setx ConnectionStrings__TestDB "Server=localhost\MYINSTANCE;Database=caspian;Integrated Security=true;Encrypt=false"
```

Restart Visual Studio after `setx`, so that it sees the variable.

### Migrations

Every module has its own DbContext, SQL schema and migrations, and some modules reference each other's tables. The
`migrate.sh` script applies them all in the right order, and creates the database if it doesn't exist:

```bash
# Once: the EF Core tools, at the version Main uses
V=$(grep -o 'Microsoft.EntityFrameworkCore.Tools" Version="[^"]*' Main/Main.csproj | grep -o '[0-9][^"]*$')
dotnet tool update --global dotnet-ef --version "$V"

bash .claude/skills/caspian-dev-setup/scripts/migrate.sh
```

The script uses `dotnet ef ... --no-build`, so build first (step 2). It's safe to re-run.

The database ends up with one schema per module: `cmn` (Engine), `acc`, `demo`, `ins` (Institute), `ivm`, `mrk`,
`par`, `pcm` and `wh`.

## 4. Menus and sample data

Migrations create the menu tables empty, so fill them:

```bash
sqlcmd -S "localhost\SQLEXPRESS" -E -C -d caspian -f 65001 -b -i .claude/skills/caspian-dev-setup/scripts/seed-menus.sql
```

`-f 65001` (UTF-8) is required. Without it, Persian menu titles are stored as question marks.

Optionally, load sample data, so that every form shows realistic records. Do this only on a development or demo
database:

```bash
bash .claude/skills/caspian-dev-setup/scripts/sample-data/load-sample-data.sh "localhost\SQLEXPRESS"
```

[The sample data README](../.claude/skills/caspian-dev-setup/scripts/sample-data/README.md) describes what each
script adds.

## 5. Run

In Visual Studio, set `Main` as the startup project and press F5. From the command line:

```bash
dotnet run --no-build --project Main --launch-profile http
```

Then open <http://localhost:5207>.

On the sign-in page, click **Guest**. The guest account is demo data, created at startup on development machines
only (see `Demo:GuestUser` in `Main/appsettings.Development.json`). Applications built on Caspian don't get it.

The grid icon at the top of the sidebar switches between modules. Start with **Demo**. Each Demo page shows one
feature, and its tabs show the page's Razor code, service and model.

Then look at **Institute** (under **Education**), a small application where the features work together:

| Relationship | Where to see it |
|---|---|
| One-to-many lookups, with deletes blocked while children exist | Instructors and courses each belong to a department (`InstructorPage`, `CoursePage`) |
| Tree (self-reference) | Departments and sub-departments in a `TreeView`, and a `LookupTree` on the instructor form (`DepartmentPage`) |
| Master-details, saved together | A class and its weekly sessions in one window (`ClassPage`, `CourseClassService : MasterDetailsService`) |
| Many-to-many with data | Students enrolled in a class with a date and grade (`ClassStudentsPage`, `GradesPage`); instructors qualified to teach courses (`CourseInstructorsPage`) |

Its services also show rules that span entities, such as "the instructor must be qualified to teach the course" and
"the class is full".

## 6. How a Caspian application is organized

### Modules

A module (Caspian also calls it a subsystem) is three projects:

| Project | Contains |
|---|---|
| `<Module>.Model` | Entities, and a DbContext that derives from `CaspianContext` |
| `<Module>.Service` | One service per entity, derived from `BaseService<T>`, holding the business rules |
| `<Module>.Web` | Pages, the module's `App.razor` and its layout |

Each module is a member of the `SubsystemKind` enum (`Caspian.common/SubSystemKind.cs`), which gives its SQL schema.
`Main` hosts all modules:

- `Main/Program.cs` registers each module's services with `InjectServices` and its DbContext with `AddScoped`;
- it sends each URL prefix to the module's `App` with `MapCaspianProjectWhen`, for example `/Demo` to `Demo.Web.App`.

### The parts of a page

| Part | What it does |
|---|---|
| Entity | A class with `[Table("Name", Schema = "...")]`. The module's DbContext picks it up automatically, without a `DbSet`. `[DisplayName]` gives the label used by form fields, grid headers and validation messages. |
| `BaseService<T>` | Data access (`GetAll()`, `SingleAsync(id)`, `AddAsync`, `Remove`, `SaveChangesAsync`) plus the business rules, written with FluentValidation in the constructor. |
| `IUIService<T>` | Connects the components on a page: the search panel filters the grid, the grid opens the window, the form saves through the service. Caspian creates one for every service. |
| `BasePage` | The base class of every page. It provides the signed-in user, the page language and helpers such as `ShowMessage` and `Confirm`. |
| `[Source(id, "title")]` | The page's id in the menu system. Ids must be unique within a module. |

## 7. Your first page

This walkthrough adds a **Suppliers** page to the Demo module. Suppliers have a name, an email address, a country
and a status.

### 7.1 The entity

Create `Demo/Demo.Model/Supplier.cs`:

```csharp
using Caspian.Common;
using System.ComponentModel;
using System.ComponentModel.DataAnnotations;
using System.ComponentModel.DataAnnotations.Schema;

namespace Demo.Model
{
    [Table("Suppliers", Schema = "demo")]
    public class Supplier
    {
        [Key]
        public int Id { get; set; }

        [DisplayName("Name"), MaxLength(100)]
        public string Name { get; set; }

        [DisplayName("Email"), MaxLength(100)]
        public string Email { get; set; }

        [DisplayName("Country")]
        public int CountryId { get; set; }

        [ForeignKey(nameof(CountryId))]
        public Country Country { get; set; }

        [DisplayName("Status")]
        public ActiveType ActiveType { get; set; }
    }
}
```

- A `string` without `[MaxLength]` becomes `nvarchar(50)`.
- Caspian checks foreign keys and enum values on save automatically. You don't write rules for them.

Every collection property needs a `[CheckOnDelete]` attribute. It says what to tell the user when they try to delete
a row that other rows still reference. So add the reverse side to `Demo/Demo.Model/Country.cs`:

```csharp
[CheckOnDelete("The country has suppliers, so it cannot be deleted")]
public IList<Supplier> Suppliers { get; set; }
```

### 7.2 The migration

Build (step 2), then add a migration. Name it after the module's latest one: the Demo module's last migration is
`V2`, so this one is `V3`.

```bash
dotnet ef migrations add V3 --project Demo/Demo.Model --startup-project Main --context Demo.Model.Context --no-build
```

Read the generated `Up()` method: it should only create `demo.Suppliers`. Then build again and apply the migration
with `migrate.sh`.

Always pass `--no-build` (see step 2). If you need to undo a migration you just added, delete its two files and
restore `ContextModelSnapshot.cs` with git. Don't run `dotnet ef migrations remove --no-build`: the compiled
assembly doesn't contain your new migration yet, so the command would remove the previous one.

### 7.3 The service

Create `Demo/Demo.Service/SupplierService.cs`:

```csharp
using System;
using Demo.Model;
using Caspian.Common;
using Caspian.Common.Service;

namespace Demo.Service
{
    public class SupplierService : BaseService<Supplier>
    {
        public SupplierService(IServiceProvider provider)
            : base(provider)
        {
            RuleFor(t => t.Name).Required().UniqueAsync("A supplier with this name already exists");
            RuleFor(t => t.Email).CheckEmail();
        }
    }
}
```

The Demo module is already registered in `Main/Program.cs`, so the service is found and registered automatically.
Its rules run every time a supplier is saved, whether from a page or from code.

### 7.4 The page

Create `Demo/Demo.Web/Pages/Forms/SupplierPage.razor`:

```razor
@page "/Demo/Supplier"
@attribute [Source(90, "Suppliers")]
@inherits BasePage
@inject IUIService<Supplier> Service
@{
    base.BuildRenderTree(__builder);
}
<div class="p-4 pb-0">
    <EntitySearch Service="Service">
        <StringTextBox @bind-Value="context.Name" ColSpan="8" />
    </EntitySearch>
</div>
<div class="p-4 pt-1">
    <DataGrid TEntity="Supplier" Service="Service">
        <Columns>
            <GridColumn Field="t => t.Name" />
            <GridColumn Field="t => t.Country.Title" Title="Country" />
            <GridColumn Field="t => t.Email" />
            <GridColumn Field="t => t.ActiveType.EnumText()" />
            <GridCommandColumns />
        </Columns>
    </DataGrid>
</div>
<Window Service="Service" Title="Supplier" Style="width:500px">
    <CaspianForm TEntity="Supplier" Service="Service">
        <StringTextBox @bind-Value="context.Name" ColSpan="8" />
        <StringTextBox @bind-Value="context.Email" ColSpan="8" />
        <ComboBox TEntity="Country" TValue="int" @bind-Value="context.CountryId" TextExpression="t => t.Title" ColSpan="8" />
        <DropdownList @bind-Value="context.ActiveType" ColSpan="8" />
        <WindowCommandButtons ColSpan="8" />
    </CaspianForm>
</Window>
```

What each part does:

- `EntitySearch` filters the grid by the fields it contains.
- `DataGrid` pages through the rows and loads only the page it shows. `GridCommandColumns` adds the edit and delete
  buttons. The grid's add button opens the `Window`.
- `CaspianForm` validates each field when the user changes it, and validates everything again on save. Errors
  appear on the fields.
- `ColSpan` sets a field's width, out of 12 columns.
- `ComboBox` loads its options from the `Country` service. `DropdownList` lists the values of an enum, using their
  `[Display(Name = ...)]` texts.

### 7.5 Open it

Build and run. Signed in as Guest, open <http://localhost:5207/Demo/Supplier>.

To give the page a menu item:

1. Open the module's **Menu management** page (`/Demo/SystemManagement/MenuManagement`) and click **Update
   menus**. It adds a menu row for every page that has a `[Source]` attribute.
2. Edit the new row: choose a menu group, tick **Show on menu**, and choose the page's URL.
3. Restart the app, because menus are cached at startup.

The first user (Id 1, which is `guest` on a development database) can open every page. Other users can open a page
only if one of their roles, or the user directly, has access to its menu. Grant access in the module's role
management page.

## 8. Business rules

Write rules in the service constructor. Caspian's rules are extension methods on FluentValidation's `RuleFor`, and
you can mix them with FluentValidation's own rules.

| Rule | Checks |
|---|---|
| `Required()` | The value is set. Its message uses the property's `[DisplayName]`. |
| `Required(t => condition)` | The value is set when the condition is true. |
| `UniqueAsync("message")` | No other row has the same value. |
| `UniqueAsync(t => t.ParentId, "message")` | Unique within the same parent. Up to three scope expressions are allowed. |
| `Range(min, max)` | The value is between `min` and `max`. |
| `Custom(t => isInvalid, "message")` | Fails when the function returns true. |
| `CustomValue(value => isInvalid, "message")` | The same, but the function gets only the property's value. |
| `CustomAsync(async t => isInvalid, "message")` | An asynchronous check, for example a query. |
| `CheckEmail()`, `CheckUrl()`, `CheckRegularExpressions(pattern, "message")` | Text formats. |

Rules that run on delete:

- `[CheckOnDelete("message")]` on a collection property: the row can't be deleted while that collection has rows.
- `RuleForRemove()` in the constructor starts a rule that runs only on delete. For example,
  `RuleForRemove().CustomAsync(async t => await IsInUse(t), "The item is in use")`.

To change what happens on save or delete, override `AddAsync`, `UpdateAsync` or `RemoveAsync` in the service. For
example, fill in a field, or also update another entity.

## Languages and right-to-left layout

### Layout direction

A module chooses its direction in its layout (`<Module>.Web/.../MainLayout.razor`):

```razor
<MainLayoutComponent RightToLeft PageId="pageId">
```

With `RightToLeft`, the module is laid out right to left and Caspian shows its own texts in Persian. Without it, the
layout is left to right and the texts are in English.

### Caspian's texts

Caspian's own texts are written in English in the code, and the English text is also the key of the translation.
Translations are `.resx` resource files:

| File | Holds |
|---|---|
| `Caspian.common/Localization/CaspianTexts.resx` | Every English text of the framework: validation messages, buttons, pager, ... |
| `Caspian.common/Localization/CaspianTexts.fa.resx` | Their Persian translations |
| `Engine/Engine.Service/Localization/EngineTexts.resx` and `.fa.resx` | The Engine's messages |

When there is no translation, the English text is shown. Missing translations never cause errors.

Your own messages are translated the same way. Every message you pass to a validation rule or `[CheckOnDelete]` is
looked up when it's shown. So is the `[DisplayName]` that Caspian puts into its messages, as in "Please specify the
Name". Form labels and grid headers are not translated yet.

### Translating a module's texts

1. Add `Localization/<Module>Texts.resx` to the module's **Service** project. Give each entry the English text as both
   its name and its value.
2. Add `Localization/<Module>Texts.fa.resx` with the same names and the Persian values.
3. In the project file, give both files a fixed resource name:

   ```xml
   <ItemGroup>
     <EmbeddedResource Update="Localization\DemoTexts.resx" LogicalName="Demo.Service.Localization.DemoTexts.resources" />
     <EmbeddedResource Update="Localization\DemoTexts.fa.resx" LogicalName="Demo.Service.Localization.DemoTexts.fa.resources" />
   </ItemGroup>
   ```

`InjectServices` in `Main/Program.cs` registers every `Localization/*Texts` resource of a service assembly, so no code
is needed. In your own code, translate a text with
`CaspianTexts.Get("English text", language)`, or with `CaspianTexts.Format("There are {0} rows", language, count)`
for a text with placeholders (namespace `Caspian.Common.Localization`). On a page, the language is
`DataService.Language`.

### Adding a language

1. Add the language to the `Language` enum (`Caspian.common/Enume.cs`). Map it to its culture in
   `CaspianTexts.GetCulture` (`Caspian.common/Localization/CaspianTexts.cs`).
2. Add a `.<culture>.resx` file next to each existing `.fa.resx` file, with the same names.
3. Choose the language in `MainLayoutComponent.OnParametersSet` (`Engine/Engine.Web/Shared`), which today chooses
   between English and Persian from `RightToLeft`.

Some texts are outside this mechanism:

- the Persian calendar components;
- the titles and labels on the Engine's own admin pages (`Engine/Engine.Web`);
- the texts of the Persian business modules.

## 10. Troubleshooting

[.claude/skills/caspian-dev-setup/reference/troubleshooting.md](../.claude/skills/caspian-dev-setup/reference/troubleshooting.md)
covers the errors seen so far: build failures, SQL Server connection errors, migration warnings and sign-in
problems.

The most common problems:

- **`PendingModelChangesWarning` from `migrate.sh`:** a model changed without a migration. Add one (section 7.2).
- **SQL error 26 when the app starts:** the server in `TestDB` doesn't exist. Check the instance name (step 3).
- **The sidebar is empty:** the menus aren't seeded (step 4), or the app wasn't restarted after seeding.
- **"Error: On type X property Y must has CheckOnDelete Attribute" on delete:** a collection property is missing
  `[CheckOnDelete]` (section 7.1).
