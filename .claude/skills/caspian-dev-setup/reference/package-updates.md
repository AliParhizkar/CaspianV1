# Updating Caspian's NuGet packages

These rules come from the .NET 8 → .NET 10 upgrade (December 2026). Follow them whenever you change package versions.

## Finding versions

- Only projects in `Caspian.sln` count. `Finantial.Web` isn't in the solution; leave it alone.
- Check versions and supported frameworks on NuGet directly. Use a lowercase package ID:
  ```bash
  curl -s https://api.nuget.org/v3-flatcontainer/<id>/index.json                  # all versions
  curl -s https://api.nuget.org/v3-flatcontainer/<id>/<ver>/<id>.nuspec | grep -o 'targetFramework="[^"]*"'
  ```
  "Latest" means the newest stable version whose package supports `net10.0`, or `netstandard2.0` or older targets.

## Version rules

| Packages | Rule |
|---|---|
| `Microsoft.AspNetCore.*`, `Microsoft.EntityFrameworkCore.*`, `Microsoft.Extensions.*`, `Microsoft.Bcl.AsyncInterfaces`, `Microsoft.JSInterop`, `System.Drawing.Common` | Use the latest **10.0.x** patch, all on the same patch. Never 11.x: it targets .NET 11, or it would override the .NET 10 shared framework. |
| `EFCore.BulkExtensions` | Its major version must equal EF Core's (10.x). 11.x targets `net11.0` only. |
| `Microsoft.CodeAnalysis.*` (Roslyn) | One version everywhere: `Engine.Service`, `Engine.Web`, and the two pins in `Main.csproj` (`Microsoft.CodeAnalysis.VisualBasic` and `Microsoft.CodeAnalysis.Workspaces.MSBuild`). Stimulsoft and EF Core Design pin exact Roslyn versions, and mixing Roslyn assemblies can fail at runtime. The build must show no NU1608 warnings. |
| `Microsoft.TypeScript.MSBuild` | Stay on **6.x**. 7.x removed `outFile`, which builds `UIComponent`'s `caspian.bundle.js`. Its MSBuild package also ignores `<TypeScriptCompile>` items and hides compiler errors, so the build "succeeds" while the JS is deleted. Moving to 7 means converting the UIComponent scripts to ES modules with a bundler, so ask the developer first. Keep the TypeScript 6 overrides listed in troubleshooting.md. |
| `Microsoft.Data.SqlClient` | You can go newer than EF Core's own dependency, and it compiles, but test database access at runtime. |
| `Aspose.Words` | Read only the `<SubscriptionExpiry>` element of `Main/Aspose.Total.NET.lic`, never the whole file. It must be later than the new version's release date, or Aspose runs in evaluation mode. |
| `Syncfusion.*`, `Stimulsoft.*` | Commercial packages with large API jumps between majors. Test the workflow designer (Syncfusion Diagram) and the reports. |
| `System.Linq.Dynamic.Core` | Grids, aggregates and reports read the types it generates through reflection. Code must skip `DynamicClass`'s indexer by checking `GetIndexParameters()`, never by name: 1.8 renamed it from `Item` to `System_Linq_Dynamic_Core_DynamicClass_Indexer`. After an upgrade, open a grid with data and the Demo "Aggregate Grid" page. |

## Procedure

1. Update the versions in the `.csproj` files (skip `bin`, `obj` and `Finantial.Web`).
2. Restore and build with VS MSBuild (SKILL.md step 2). The first restore can take more than 10 minutes.
3. Fix compile errors. Known kinds from the last upgrade:
   - **EF Core API changes in `Caspian.common/Migrations/CaspianMigrationsSqlGenerator.cs`.** It overrides `SqlServerMigrationsSqlGenerator`; EF Core 10 added a `defaultConstraintName` parameter to `DropDefaultConstraint`.
   - **Packages that used to arrive transitively disappear.** For example, `System.Drawing.Common` for `Engine.Web`. Add a direct reference.
4. Check `grep -E "warning NU1(1|6)" /tmp/caspian-build.log` and resolve version conflicts.
5. Check that `caspian.bundle.js` and `ReportGenerator.js` exist and are unchanged against HEAD (see troubleshooting.md).
6. After an EF Core upgrade, run `dotnet ef migrations has-pending-model-changes` for every context (SKILL.md step 4). New EF versions can surface model differences.
7. Tell the developer which runtime areas to test. Mention database access, Syncfusion and Stimulsoft screens, and validation, depending on which packages changed.
