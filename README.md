# Caspian

Caspian is a framework for building business applications (ERP-style back-office software) with .NET 10, Blazor Server
and SQL Server. You describe an entity once, as a C# class, and write its business rules once, in a service. Caspian
then provides the parts that every business form needs: grids with paging and search, data-entry windows, lookups,
validation shown next to each field, delete checks, menus, and user and role access.

The repository also contains business modules built with the framework, so you can see it at work on real forms.

## What's in the repository

| Folder | What it is |
|---|---|
| `Caspian.common` | Core: `BaseService<T>` (data access plus business rules), validation rules, EF Core conventions, localization (`CaspianTexts`) |
| `UIComponent` | Blazor components: `DataGrid`, `EntitySearch`, `Window`, `CaspianForm`, `ComboBox`, `Lookup`, `TreeView`, `DatePicker`, `Fileupload`, ... |
| `Engine` | Shared services and admin pages: users, roles, menus, error log, plus a report designer, a rule engine, a workflow engine and dynamic forms |
| `Demo` | English sample module. Each page demonstrates one feature and shows its own Razor, service and model code in tabs |
| `Institute` | English sample application: departments, instructors, courses, classes, students and enrollments, showing lookups, a tree, master-details and many-to-many pages working together |
| `Accounting`, `Marketing`, `Warehouse`, `Procurement`, `Investment`, `PaymentAndReceipt` | Business modules (Persian, right-to-left) |
| `Report` | Blazor WebAssembly client of the report designer |
| `Main` | The web app that hosts every module |

Each module has three projects: `<Module>.Model` (entities and the module's DbContext, in its own SQL schema),
`<Module>.Service` (business rules) and `<Module>.Web` (pages). All modules share one database.

## A complete form in three files

The model:

```csharp
[Table("Countries", Schema = "demo")]
public class Country
{
    [Key]
    public int Id { get; set; }

    [DisplayName("Title")]
    public string Title { get; set; }

    [CheckOnDelete("The country has cities, so it cannot be deleted")]
    public IList<City> Cities { get; set; }
}
```

The service, with the business rules. They run on every save and delete, whichever page or code does them:

```csharp
public class CountryService : BaseService<Country>
{
    public CountryService(IServiceProvider provider) : base(provider)
    {
        RuleFor(t => t.Title).Required().UniqueAsync("A country with this title already exists");
    }
}
```

The page: a searchable grid with edit and delete buttons, and a window to add or edit a row:

```razor
@page "/Demo/Country"
@attribute [Source(90, "Countries")]
@inherits BasePage
@inject IUIService<Country> Service
@{
    base.BuildRenderTree(__builder);
}
<EntitySearch Service="Service">
    <StringTextBox @bind-Value="context.Title" ColSpan="8" />
</EntitySearch>
<DataGrid TEntity="Country" Service="Service">
    <Columns>
        <GridColumn Field="t => t.Title" />
        <GridCommandColumns />
    </Columns>
</DataGrid>
<Window Service="Service" Title="Country" Style="width:450px">
    <CaspianForm TEntity="Country" Service="Service">
        <StringTextBox @bind-Value="context.Title" ColSpan="8" />
        <WindowCommandButtons ColSpan="8" />
    </CaspianForm>
</Window>
```

There is no controller, repository, DTO or registration code to write. The framework registers every service in a
module, and the DbContext picks up every class that has a `[Table]` attribute.

## Getting started

You need Windows, the .NET 10 SDK, Visual Studio 2026 with the ASP.NET and web development workload, and SQL Server
(Express, Developer or LocalDB).

1. Build `Caspian.sln` in Visual Studio. (`dotnet build` doesn't work for this solution; see the guide.)
2. Point the `TestDB` connection string in `Main/appsettings.json` at your SQL Server.
3. Create the database: `bash .claude/skills/caspian-dev-setup/scripts/migrate.sh`
4. Run `Main` and click **Guest** on the sign-in page.

[docs/getting-started.md](docs/getting-started.md) explains each step, the sample data, and how to build your first
page and module.

## Languages

Caspian shows its own texts (validation messages, buttons, the grid pager, ...) in English by default. Persian
translations are included, and right-to-left layout is one switch per module. Translations are ordinary `.resx`
resource files, so adding a language doesn't touch the components. See
[Languages and right-to-left layout](docs/getting-started.md#languages-and-right-to-left-layout).

## Third-party components

Some features use commercial libraries, which need their own licenses for production use:

- **Stimulsoft Reports** (`Main`): report rendering;
- **Syncfusion Blazor Diagram** (`Engine.Web`): the workflow designer;
- **Aspose.Words** (`Main`, `Demo.Web`): Word document generation.

The core framework (`Caspian.common`, `UIComponent`) doesn't depend on them.

## Status

Caspian is under active development and hasn't been used in a production project yet. There are no automated tests
yet. No license has been published, so ask the maintainers before you use the code in a product.

Source: <https://github.com/AliParhizkar/CaspianV1>
