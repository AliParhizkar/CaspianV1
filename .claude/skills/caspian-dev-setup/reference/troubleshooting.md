# Caspian troubleshooting

Find the symptom, confirm the cause, then apply the fix. Step numbers refer to [SKILL.md](../SKILL.md).

## Build

**`dotnet build` fails: "could not find node.exe" in UIComponent, or MSB4803 `ResolveComReference` in Demo.Web.**
These are expected. Build with Visual Studio's MSBuild (step 2). Don't remove the COM reference or install Node unless the developer asks.

**The build reports `0 Error(s)`, but `UIComponent/wwwroot/caspian.bundle.js` or `Main/wwwroot/Report/ReportGenerator.js` is missing.**
The TypeScript step emitted nothing. Check these in order:
1. `Microsoft.TypeScript.MSBuild` must be 6.x in `UIComponent`, `Main` and `Demo.Web`. Version 7.x removed `outFile`, which builds the bundle. It also ignores `<TypeScriptCompile>` items (how `Main` includes `ReportGenerator.ts`) and hides compiler errors. See package-updates.md.
2. Look for TypeScript errors: `grep -E "TS[0-9]{4}" /tmp/caspian-build.log`.
3. Build again. A build that starts while the file is missing regenerates it, but only registers it as a static web asset on the next build. Otherwise the app gets a 404 for `/_content/UIComponent/caspian.bundle.js`.
4. Last resort: `git checkout -- <file>` restores the committed output.

**Rebuild fails: "No file exists for the asset at either location '...wwwroot\caspian.bundle.js'".**
This is a known issue the team chose not to fix. TypeScript's Clean step deletes the bundle after the static web assets list was built, and that list still expects the file. Run Clean and Build as two separate MSBuild calls (`-t:Clean`, then a normal build). If the bundle is now missing, follow the entry above.

**"Conflicting assets with the same target path ...".**
A referenced library that uses `Microsoft.NET.Sdk.Web` is serving its `wwwroot` at `/`, so its files collide with `Main`'s. Give that library the same two properties as `Demo.Web`, `Engine.Web` and `Accounting.Web`:
```xml
<StaticWebAssetProjectMode>Default</StaticWebAssetProjectMode>
<StaticWebAssetBasePath>_content/<ProjectName></StaticWebAssetBasePath>
```
Pages then reference those assets as `/_content/<ProjectName>/...`.

**TS2451 "Cannot redeclare block-scoped variable 'MonacoEnvironment'" in `Main/wwwroot/node_modules/...`.**
Third-party typings are being compiled. `Main.csproj` must keep `<TypeScriptCompile Remove="wwwroot\node_modules\**" />`.

**TS5101, TS5011, TS2564, TS2531 and similar errors appear, or `"use strict";` appears at the top of the generated JS.**
TypeScript 6 changed several defaults. These overrides restore the TypeScript 5 behavior, and they must stay:
- `UIComponent/tsconfig.json`: `"ignoreDeprecations": "6.0"`, `"strict": false`, `"alwaysStrict": false`, `"rootDir": "./wwwroot/TypeScripts"`.
- `Main/Main.csproj`: `<TypeScriptAdditionalFlags>--ignoreDeprecations 6.0 --strict false --alwaysStrict false</TypeScriptAdditionalFlags>`.

To verify, compare against HEAD. This must print 0:
`diff <(git show HEAD:<file> | tr -d '\r') <(tr -d '\r' < <file>) | wc -l`

**NU1608 "Detected package version outside of dependency constraint: Microsoft.CodeAnalysis.\* ...".**
The Roslyn versions are mixed. See package-updates.md.

**CS1069 `InstalledFontCollection` ... forwarded to `System.Drawing.Common`.**
`Engine.Web` needs a direct `System.Drawing.Common` reference. It used to arrive transitively and stopped when SqlClient was upgraded.

## Database and migrations

**At login or startup: "A network-related or instance-specific error ... error: 26 - Error Locating Server/Instance Specified" (or error 40).**
The server or instance name in `TestDB` (or `ConnectionStrings__TestDB`) doesn't exist on this machine. Redo step 3. Also check that the SQL Server service is running; ask before starting it.

**"Cannot open database "caspian" requested by the login".**
The database hasn't been created yet. Run step 4.

**"Login failed for user '<DOMAIN>\<user>'".**
The developer's Windows account has no login on that SQL Server instance. The developer or a DBA must grant one; don't change server security yourself.

**`PendingModelChangesWarning: The model for context '...' has pending changes`.**
A model changed without a migration. Follow step 4.4. Never add `ConfigureWarnings(... Ignore(PendingModelChangesWarning))`.

**A migration fails with a foreign key error that mentions `pcm.` or `wh.` tables.**
The migrations ran in the wrong order. Use `scripts/migrate.sh`, which interleaves Procurement and Warehouse.

**`dotnet ef`: "More than one DbContext was found".**
Pass `--context` with the full name from the table in step 4.

**`dotnet ef`: "Unable to create a 'DbContext'", missing assemblies, or "No project was found".**
Run it from the repository root, after a Debug build with VS MSBuild, and always with `--no-build --startup-project Main`.

## Login and the demo guest account

**The Guest button shows "Error: Invalid login attempt."**
The `guest` user doesn't exist. Check these in order:
1. `Demo:GuestUser:Enabled` must be `true` for the current environment (`Main/appsettings.Development.json` on developer machines).
2. Look in the app log for "Created the demo guest user" or "Could not create the demo guest user".
3. Fix the cause shown there, then restart the app. The seeder runs once per start.

See "Demo guest account" in SKILL.md.

**When creating a user: "The column "Name" cannot be modified because it is either a computed column ...".**
`ApplicationDbContext` must declare `User.Name` with `HasComputedColumnSql("[FName] + ' ' + [LName]")`. Without it, Identity tries to insert into the computed column.

**When creating a user: "String or binary data would be truncated in table 'caspian.cmn.Users', column 'PasswordHash'".**
The database was created before the `CaspianMigrationsSqlGenerator` fix. The old generator silently skipped string `ALTER COLUMN` statements on empty tables, so Engine `V4`'s widening of `PasswordHash` (50 → 200) never ran. Other string column changes from migrations were skipped too.
- If the database holds no data you need: drop it and re-run `scripts/migrate.sh`. Check the data first and ask the developer before dropping.
- Otherwise: compare each migration's `AlterColumn<string>` with the actual column types and fix them by hand.

**After sign-in: "String or binary data would be truncated in table 'caspian.cmn.UsersLogins', column 'UserAgent'".**
Engine migration `V7` hasn't been applied. It widens `UserAgent` from Caspian's default `nvarchar(50)` to 200, the length `Login.razor` truncates to. Run `scripts/migrate.sh`.
More generally: any string column without `[MaxLength]` or `[Column(TypeName=...)]` becomes `nvarchar(50)` (see `CaspianContext.OnModelCreating`). For a "would be truncated" error, give the property an explicit `[MaxLength]` and add a migration.

**Visual Studio breaks at sign-in on "Exception of type 'Microsoft.AspNetCore.Components.NavigationException' was thrown" in `IdentityRedirectManager`.**
Before .NET 10, Blazor redirected from statically rendered pages by throwing this exception, and the framework caught it. The debugger stops because the exception is thrown inside project code. `Main.csproj` now sets `<BlazorDisableThrowNavigationException>true</BlazorDisableThrowNavigationException>`, as the .NET 10 Blazor template does, so no exception is thrown. If it still appears, check that the property is still in `Main.csproj` and that `Main/bin/Debug/net10.0/Main.runtimeconfig.json` contains `DisableThrowNavigationException`, then rebuild.
Because of this switch, `IdentityRedirectManager.RedirectTo*` returns normally and the rest of the caller's code keeps running. Put `return;` straight after every redirect that isn't already the last statement. `IdentityUserAccessor.GetRequiredUserAsync` returns `null` after redirecting, so callers must check for it.

**Signed in, the page shows, but the sidebar is empty.**
Check the following:
- **Rows:** the sidebar lists `cmn.Menus` rows with `ShowOnMenu = 1`, a `URL`, and a `MenuCategoryId` in the current subsystem; empty groups are hidden. If the tables are empty, run step 4.6.
- **App restart:** the menus are read once at startup (`SingletonMenuService`, registered in `Main/Program.cs`). Restart the app after changing them, or press "Load menus" on the Menu Management page.
- **User access:** user Id 1 sees every menu. Every other user needs `cmn.MenusAccessibility` rows, given directly or through a role. The User Access and Role Access pages manage them.
- **Testing:** pages render over the Blazor Server circuit without prerendering, so `curl` never shows the sidebar; check in a browser.

**A grid that has data shows nothing, and the log has "TargetParameterCountException: Parameter count mismatch" under `PropertyInfo.GetValue`.**
The code read the indexer of a type that System.Linq.Dynamic.Core generated for a grid, aggregate or report projection. Filter those properties with `IsDynamicDataProperty()` (in `TypeExtension.cs`), or with `GetIndexParameters().Length == 0`. Two changes cause this: on .NET 10, `IsCollectible` is true for that indexer too, and System.Linq.Dynamic.Core 1.8 renamed it from `Item`. Grids with no rows never reach this code, so test with data (`scripts/sample-data`).

**A master-details page fails with "There are any service that implement IDetailService<...>".**
`MasterDetailsService<TMaster, TDetail>` needs the service registered for `TDetail` to derive from `DetailService<TDetail>`. A detail service that still derives from `BaseService<TDetail>` makes the master page fail on load, whatever the data.

**A page shows "You do not have access to this page".**
The user isn't Id 1, and has no `cmn.MenusAccessibility` row for the page's menu. That menu is the `cmn.Menus` row whose `SourceId` matches the page's `[Source]` id. Pages that aren't in the sidebar still need such a row (with `ShowOnMenu = 0`), which `seed-menus.sql` creates.

**At sign-in: "Invalid object name 'cmn.UserClaims'".**
Engine migration `V6` hasn't been applied. It moves `dbo.UserClaim` to `cmn.UserClaims`, the table ASP.NET Identity reads at sign-in. Run `scripts/migrate.sh`.
On a database where `cmn.UserClaims` was already created some other way, for example by hand, `V6` fails because the name is taken. Ask the developer which table holds data before changing anything.
