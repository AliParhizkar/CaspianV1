---
name: caspian-dev-setup
description: Set up, build, run, or troubleshoot the Caspian solution (Caspian.sln) on a developer's Windows machine. Use when asked to build Caspian, run it locally, create or migrate its database, fix a SQL Server connection error such as error 26, fix Guest/demo login problems, fill an empty sidebar menu, load sample/demo data into the forms, fix Caspian build or migration errors, or update Caspian's NuGet packages.
---

# Caspian developer setup

Gets `Caspian.sln` building, its database created, and the `Main` web app running on a developer's Windows machine. Work through the steps in order. Each step starts with a check, so skip whatever is already done. Run commands from the repository root in Git Bash.

For errors, read [reference/troubleshooting.md](reference/troubleshooting.md). For package upgrades, read [reference/package-updates.md](reference/package-updates.md) first.

## Facts that shape every step

- Everything targets `net10.0`. The startup project is `Main`, a Blazor web app.
- Each module (Engine, Accounting, Demo, Institute, Investment, Marketing, PaymentAndReceipt, Procurement, Warehouse) has a `*.Model` project with its own DbContext, its own SQL schema and its own `__EFMigrationsHistory`. All modules share one database through the static `CS.Con`.
- Outside Production, `Main/Program.cs` uses the `TestDB` connection string from `Main/appsettings.json`. Production uses `ServerDb`. `Main/Properties/launchSettings.json` sets `Development` for every profile.
- **Build with Visual Studio's MSBuild, not `dotnet build`.** `dotnet build` fails on this solution for two reasons:
  - `Demo.Web` has an unused Office COM reference, which .NET's MSBuild can't resolve (MSB4803).
  - The TypeScript step needs `node.exe`, which only Visual Studio supplies.

  The team decided to keep both as they are, so don't remove the COM reference or install Node unless the developer asks.
- `appsettings.json` also holds connection strings with passwords (`OnlineDB`). Never print them; mask `Password=`/`Pwd=` values when showing connection strings.

## 1. Check prerequisites

```bash
dotnet --list-sdks                      # need a 10.0.x SDK
VSW="/c/Program Files (x86)/Microsoft Visual Studio/Installer/vswhere.exe"
"$VSW" -latest -prerelease -products '*' -requires Microsoft.Component.MSBuild -find 'MSBuild\**\Bin\MSBuild.exe'
sc query state= all | grep -i -E "SERVICE_NAME: MSSQL" ; sqllocaldb info 2>/dev/null
```

The solution needs three things:
- the .NET 10 SDK;
- Visual Studio 2026 (version 18) or later, with the ASP.NET and web development workload;
- a SQL Server instance: Express, Developer or LocalDB.

If one is missing, tell the developer what to install. Don't install an SDK, Visual Studio or SQL Server yourself. The first restore needs access to nuget.org.

## 2. Build

```bash
MSB="$(cygpath -u "$("/c/Program Files (x86)/Microsoft Visual Studio/Installer/vswhere.exe" -latest -prerelease -products '*' -requires Microsoft.Component.MSBuild -find 'MSBuild\**\Bin\MSBuild.exe' | head -1)")"
"$MSB" Caspian.sln -restore -m -nologo -v:minimal -clp:Summary > /tmp/caspian-build.log 2>&1; echo "exit=$?"
grep -E ": error |warning NU1(1|6)|TS[0-9]{4}" /tmp/caspian-build.log | sort -u | head -40; tail -4 /tmp/caspian-build.log
ls UIComponent/wwwroot/caspian.bundle.js Main/wwwroot/Report/ReportGenerator.js
```

- A first build with a cold NuGet cache can take more than 10 minutes, so run it in the background. Later builds take under a minute.
- Done means `0 Error(s)` and both generated JavaScript files exist. MSBuild can report success while the TypeScript output is missing, so always run the `ls` check. If a file is missing, see troubleshooting.
- About 100 warnings are normal. The `MSB3284` warning about type library `2df8d04c-...` comes from the unused COM reference and is harmless.
- Use **Build**. A single-step **Rebuild** fails on this solution, and the team chose not to fix it. Run Clean and then Build as two separate commands instead.

## 3. Point `TestDB` at the local SQL Server

1. List the running instances. A default instance has the service `MSSQLSERVER` and server name `localhost`. A named instance has the service `MSSQL$NAME` and server name `localhost\NAME`. LocalDB is `(localdb)\MSSQLLocalDB`.
2. Compare that with the `Server=` part of `TestDB` in `Main/appsettings.json`. If they match, go to step 4.
3. If they don't match, ask the developer which fix they want:
   - **Machine-only override (recommended, no repo change).** Set a user environment variable, then restart Visual Studio:
     ```bash
     setx ConnectionStrings__TestDB "Server=localhost\NAME;Database=caspian;Integrated Security=true;Encrypt=false"
     export ConnectionStrings__TestDB="Server=localhost\NAME;Database=caspian;Integrated Security=true;Encrypt=false"   # for this shell / dotnet ef
     ```
   - **Edit `TestDB` in `Main/appsettings.json`.** This changes it for every developer who pulls the change.
4. Check that you can connect: `sqlcmd -S "localhost\NAME" -E -C -Q "SELECT @@SERVERNAME"`. If `sqlcmd` isn't installed, skip this check; step 4 will show any connection problem. Local connections to a named instance work without the SQL Browser service.

SQL error 26 ("Error Locating Server/Instance Specified") at login means this step is wrong: the instance name in `TestDB` doesn't exist.

## 4. Create or update the database

1. Install `dotnet-ef` at the same version as `Microsoft.EntityFrameworkCore.Tools` in `Main/Main.csproj`. Tell the developer you're installing a global tool.
   ```bash
   V=$(grep -o 'Microsoft.EntityFrameworkCore.Tools" Version="[^"]*' Main/Main.csproj | grep -o '[0-9][^"]*$')
   dotnet tool update --global dotnet-ef --version "$V"    # installs if missing
   ```
2. Make sure step 2's build is current. Every `dotnet ef` command here uses `--no-build`, because letting `dotnet ef` build would hit the `dotnet build` failures above.
3. Run `bash .claude/skills/caspian-dev-setup/scripts/migrate.sh`. It creates the `caspian` database if needed and applies every module in dependency order. Procurement and Warehouse reference each other, so the script interleaves them. It's safe to re-run, and it stops at the first failure.
4. If it stops with **`PendingModelChangesWarning`**, someone changed a model without adding a migration. Never suppress the warning: the database would then not match the code. Instead:
   1. Run `git status <Module>.Model/Migrations`. If `ContextModelSnapshot.cs` already has uncommitted changes, copy it somewhere safe first.
   2. Scaffold a throwaway migration to see the difference:
      `dotnet ef migrations add PendingCheck --project <Module>/<Module>.Model --startup-project Main --context <Context> --no-build`
   3. Read its `Up()` method and summarize the changes for the developer.
   4. Delete both `*_PendingCheck*.cs` files and restore the snapshot, using `git checkout -- <snapshot>` or your copy.
   5. **Never undo with `dotnet ef migrations remove --no-build`.** The compiled assembly doesn't contain the new migration, so it would remove the previous real one instead.
   6. With the developer's agreement, add the real migration using the module's naming pattern (for example, the next `V<n>`). Rebuild (step 2) and re-run the script.
5. Check the result: `dotnet ef migrations has-pending-model-changes --project <Module>/<Module>.Model --startup-project Main --context <Context> --no-build` reports no changes for every module. The database should have the schemas `cmn, acc, demo, ins, ivm, mrk, par, pcm, wh`.
6. Fill the sidebar menus. Migrations create the menu tables empty, so after sign-in the sidebar is blank until `cmn.MenuCategories` and `cmn.Menus` have rows:
   ```bash
   bash .claude/skills/caspian-dev-setup/scripts/generate-menus-sql.sh    # only if pages were added or renamed; review the diff
   sqlcmd -S "localhost\NAME" -E -C -d caspian -f 65001 -b -i .claude/skills/caspian-dev-setup/scripts/seed-menus.sql
   ```
   - `seed-menus.sql` is generated from each page's `@page` route and `[Source(id, "title")]` attribute. The menu groups, their icons and which folder goes where are the rules at the top of `generate-menus-sql.sh`.
   - The script only inserts rows that are missing, so it's safe to re-run. It never updates or deletes, so it won't overwrite menus someone has edited in the Menu Management page.
   - `-f 65001` is required. Without it, the Persian titles are stored as `?`.
   - Restart the app afterwards, because menus are cached at startup.
   - The generator warns when two pages share a `[Source]` id. Only the first page gets a menu row; fix the id in the page.
7. Optional: load sample data, so every form shows realistic records. Do this only on a developer or demo database, and only if the developer asks:
   ```bash
   bash .claude/skills/caspian-dev-setup/scripts/sample-data/load-sample-data.sh "localhost\NAME"    # database defaults to caspian
   ```
   - It runs `scripts/sample-data/NN-*.sql` in order: users and roles, then one file per module. [scripts/sample-data/README.md](scripts/sample-data/README.md) explains what each file holds and the rules for changing them.
   - Run it after step 6, so that the sample roles get access to their menus.
   - Each module's file skips itself if that module already has data, so it never mixes with real records, and re-running it changes nothing.
   - To test a change to a script, use a scratch database: set `ConnectionStrings__TestDB` to it for `migrate.sh`, then pass its name as the second argument.

| Module | Project | Context | Schema |
|---|---|---|---|
| Engine | `Engine/Engine.Model` | `Caspian.Engine.Model.Context` | cmn |
| Accounting | `Accounting/Accounting.Model` | `Accounting.Model.Context` | acc |
| Demo | `Demo/Demo.Model` | `Demo.Model.Context` | demo |
| Institute | `Institute/Institute.Model` | `Institute.Model.Context` | ins |
| Investment | `Investment/Investment.Model` | `Investment.Model.Context` | ivm |
| Marketing | `Marketing/Marketing.Model` | `Marketing.Model.MarketingContext` | mrk |
| PaymentAndReceipt | `PaymentAndReceipt/PaymentAndReceipt.Model` | `PaymentAndReceipt.Model.Context` | par |
| Procurement | `Procurement/Procurement.Model` | `Procurement.Model.Context` | pcm |
| Warehouse | `warehouse/Warehouse.Model` | `Warehouse.Model.Context` | wh |

`Engine.Model` also contains the Identity context `Engine.Model.ApplicationDbContext`, which has no migrations. Always pass `--context`.

## 5. Run the app

- **Visual Studio:** set `Main` as the startup project and press F5. Restart the app (and Visual Studio, if you used `setx`) after changing the connection string.
- **Command line, to check it starts:** first make sure port 5207 is free. If the developer already has the app running, use that instance rather than starting or killing anything.
  ```bash
  netstat -ano | grep -E ":5207 .*LISTENING"          # must print nothing
  (dotnet run --no-build --project Main --launch-profile http > /tmp/caspian-app.log 2>&1 &)
  curl -s -o /dev/null -w "%{http_code}\n" --retry 40 --retry-connrefused --retry-delay 3 --max-time 200 http://localhost:5207/Account/Login
  grep -E "Now listening|fail:|Exception" /tmp/caspian-app.log | head
  taskkill //F //PID "$(netstat -ano | grep -E ':5207 .*LISTENING' | awk '{print $NF}' | head -1)"   # stop only the instance you started
  ```
  Success is HTTP 200 and no `fail:` or exception lines in the log.

## Demo guest account

The login page's **Guest** button signs in as `guest`, with credentials hard-coded in `Engine/Engine.Web/Pages/Account/Login.razor`. That account is **demo data only**. Applications built on the Caspian framework must not get it, so it is deliberately not created by any migration.

How it's created:
- `Demo/Demo.Web/Services/DemoGuestUser.cs` is a startup hosted service. It creates the user through ASP.NET Identity's `UserManager` if it doesn't exist yet.
- `Main/Program.cs` registers it with `builder.Services.AddDemoGuestUser(builder.Configuration)`.
- It does nothing unless configuration enables it. `Main/appsettings.Development.json` enables it on developer machines:
  ```json
  "Demo": { "GuestUser": { "Enabled": true, "UserName": "guest", "Password": "<same password as Login.razor>" } }
  ```
- To enable the guest account on a demo server, set the same section in that environment's configuration. Keep the user name and password in step with `Login.razor`.
- If creation fails (for example, the database isn't migrated yet), the app still starts and logs a warning containing "Could not create the demo guest user". Restart the app after fixing the cause.

To check it: the app log shows `Created the demo guest user 'guest'` once, and `cmn.Users` contains `guest`. Then either click Guest in the browser, or post the form:
```bash
# Send a real browser User-Agent: login stores it in cmn.UsersLogins, and curl's short default hides length bugs.
UA="Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/140.0.0.0 Safari/537.36 Edg/140.0.0.0"
J=/tmp/cj.txt; curl -s -A "$UA" -c $J -b $J -o /tmp/login.html http://localhost:5207/Account/Login
tok=$(grep -o 'name="__RequestVerificationToken" value="[^"]*"' /tmp/login.html | tail -1 | sed 's/.*value="//; s/"$//')
curl -s -A "$UA" -c $J -b $J -o /dev/null -D - -X POST http://localhost:5207/Account/Login --data-urlencode "_handler=guestlogin" \
  --data-urlencode "__RequestVerificationToken=$tok" --data-urlencode "gustModel.Username=guest" | grep -i -E "^HTTP|^location"
```
Success is `302` with `Location: .../Demo`, and no `fail:` lines in the app log. Guest login depends on Engine migrations `V6` (which created `cmn.UserClaims`) and `V7` (which widened `cmn.UsersLogins.UserAgent`), the `Name` computed-column mapping in `ApplicationDbContext`, and the NULL-safe string `ALTER` in `CaspianMigrationsSqlGenerator`. If login fails, see troubleshooting.md.

`ApplicationDbContext` also maps `cmn.RoleClaims`, `cmn.UserLogins` and `cmn.UserTokens`, which no migration creates. Password sign-in doesn't use them; roles, two-factor sign-in and external logins would.
