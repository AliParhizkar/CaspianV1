#!/usr/bin/env bash
# Writes seed-menus.sql: the cmn.MenuCategories and cmn.Menus rows the sidebar needs, built from the
# @page routes and [Source(id, "title")] attributes of every page in the *.Web projects.
# Re-run it after adding or renaming pages. It only reads source files; it never touches the database.
# Usage, from the repository root: bash .claude/skills/caspian-dev-setup/scripts/generate-menus-sql.sh
set -euo pipefail
export LC_ALL=C.UTF-8
cd "$(git rev-parse --show-toplevel)"
here=.claude/skills/caspian-dev-setup/scripts
out=$here/seed-menus.sql
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

# Web project : SubsystemKind name : SubsystemKind value (see Caspian.common/SubSystemKind.cs)
projects="Demo/Demo.Web:Demo:2 Marketing/Marketing.Web:Marketing:3 warehouse/Warehouse.Web:Warehouse:4
Accounting/Accounting.Web:Accounting:5 Investment/Investment.Web:Investment:6 Procurement/Procurement.Web:Procurement:7
PaymentAndReceipt/PaymentAndReceipt.Web:PaymentAndReceipt:8 Institute/Institute.Web:Institute:9"

# Menu groups (cmn.MenuCategories). Columns, separated by ";": SubsystemKind values; folder regex; page class regex; group title;
# Font Awesome 4.7 icon (title and icon must be unique per subsystem); group order. The first matching line wins.
# Pages that match no line, home pages, and pages whose routes all need a parameter get a menu row with ShowOnMenu = 0:
# they are not listed in the sidebar, but users other than Id 1 still need that row to be granted access to the page.
cat > "$tmp/rules" <<'EOF'
2;^Pages/Controls_Data$;.;Data Controls;fa-table;1
2;^Pages/Controls-Input$;.;Input Controls;fa-keyboard-o;2
2;^Pages/Controls-Other$;.;Other Controls;fa-puzzle-piece;3
2;^Pages/Tree$;.;Tree;fa-sitemap;4
2;^Pages/Forms/(Crud|Access)$;.;CRUD Forms;fa-pencil-square-o;5
2;^Pages/Forms/MasterDetails/;.;Master-Details;fa-columns;6
2;^Pages/Forms/Custom$;.;Custom Forms;fa-wrench;7
2;^Pages/Forms/OtherPages$;.;Other Forms;fa-file-text-o;8
2;^Pages/ServiceAndValidation$;.;Service & Validation;fa-check-square-o;9
2;^Pages/Engine$;.;Engines;fa-cogs;10
2;^Pages/SystemManagement$;.;System Management;fa-cog;11
2;^Pages/UserManagement$;.;User Management;fa-users;12
3;.;^ConfigPage$;مدیریت سیستم;fa-cogs;3
3;.;^OrderPage$;عملیات;fa-exchange;2
3,4,5,6,7,8;/(BaseDefinitions|BaseDefinations|BaseInformation)$;.;تعاریف پایه;fa-database;1
3,4,5,6,7,8;^(Components/)?Pages$;.;تعاریف پایه;fa-database;1
3,4,5,6,7,8;/(WarehouseFlows|DocumentsFlows)$;.;عملیات;fa-exchange;2
3,4,5,6,7,8;/SystemManagement$;.;مدیریت سیستم;fa-cogs;3
3,4,5,6,7,8;/UserManagement$;.;کاربران و دسترسی ها;fa-users;4
9;/BaseDefinitions$;.;Definitions;fa-database;1
9;/Classes$;.;Classes;fa-calendar;2
9;/SystemManagement$;.;System Management;fa-cogs;3
9;/UserManagement$;.;Users and Access;fa-users;4
EOF

# 1. One line per page: subsystem, kind, source id, title, master page, routes (|-separated), folder, class.
for p in $projects; do
  IFS=: read -r dir name kind <<< "$p"
  grep -rl --include=*.razor -E '@attribute[[:space:]]*\[Source\(' "$dir" | sort | while read -r f; do
    awk -v sub_="$name" -v kind="$kind" -v file="$f" -v dir="$dir" '
      { sub(/^\xef\xbb\xbf/, "") }
      /^[ \t]*@page[ \t]+"/ { r = $0; sub(/^[^"]*"/, "", r); sub(/".*$/, "", r); routes = routes (routes == "" ? "" : "|") r }
      /@attribute[ \t]*\[Source\(/ {
        s = $0; sub(/.*Source\([ \t]*/, "", s); id = s; sub(/[^0-9].*$/, "", id)
        t = ""; if (s ~ /"/) { t = s; sub(/^[^"]*"/, "", t); sub(/".*$/, "", t) }
        m = ""; if (s ~ /MasterPage/) { m = s; sub(/.*typeof\(/, "", m); sub(/\).*/, "", m) } }
      END {
        rel = file; sub("^" dir "/", "", rel); folder = rel
        if (folder ~ /\//) sub(/\/[^\/]*$/, "", folder); else folder = ""
        n = split(file, a, "/"); cls = a[n]; sub(/\.razor$/, "", cls)
        printf "%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n", sub_, kind, id, t, m, routes, folder, cls }' "$f"
  done
done > "$tmp/pages"

# 2. Decide each page's menu row: kind, shown, group order, source id, title, url, group, icon, subsystem, class.
awk -F'\t' -v OFS='\t' -v rules="$tmp/rules" '
  BEGIN { while ((getline line < rules) > 0) { nr++; split(line, f, ";"); rk[nr] = "," f[1] ","; rf[nr] = f[2]; rc[nr] = f[3]; rt[nr] = f[4]; ri[nr] = f[5]; ro[nr] = f[6] } }
  $5 != "" { next }   # detail page: shares its master page id, so it has no row of its own
  {
    key = $2 SUBSEP $3
    if (key in seen) { printf "WARNING: %s pages %s and %s both use [Source(%s)]; skipped %s\n", $1, seen[key], $8, $3, $8 > "/dev/stderr"; next }
    seen[key] = $8
    url = ""; home = 0; n = split($6, r, "|")
    for (i = 1; i <= n; i++) {
      if (tolower(r[i]) ~ "^/" tolower($1) "/?$") home = 1
      if (url == "" && r[i] !~ /\{/) url = r[i]
    }
    group = ""; icon = ""; order = 0
    if (!home && url != "")
      for (i = 1; i <= nr; i++)
        if (index(rk[i], "," $2 ",") && $7 ~ rf[i] && $8 ~ rc[i]) { group = rt[i]; icon = ri[i]; order = ro[i]; break }
    if (group == "") url = ""
    if (length($4) > 50 || length(url) > 50) printf "WARNING: %s %s: title or URL longer than nvarchar(50)\n", $1, $8 > "/dev/stderr"
    if (($2 SUBSEP $4) in titles) printf "WARNING: %s pages %s and %s have the same title\n", $1, titles[$2 SUBSEP $4], $8 > "/dev/stderr"
    titles[$2 SUBSEP $4] = $8
    print $2, (group == "" ? 0 : 1), order, $3, $4, url, group, icon, $1, $8
  }' "$tmp/pages" | sort -t$'\t' -k1,1n -k2,2r -k3,3n -k4,4n > "$tmp/menus"

# 3. Emit the SQL.
{
printf '\xef\xbb\xbf'
awk -F'\t' '
  function q(s) { if (s == "") return "NULL"; gsub(/\x27/, "\x27\x27", s); return "N\x27" s "\x27" }
  BEGIN { nc = 0; nm = 0 }
  {
    if ($2 == 1 && !(($1 SUBSEP $7) in cat)) { cat[$1 SUBSEP $7] = 1; perSub[$1]++; nc++; cats[nc] = sprintf("(%s, %s, %s, %d)", $1, q($7), q($8), perSub[$1]); catSub[nc] = $9 " (" $1 ")" }
    nm++
    menus[nm] = sprintf("(%s, %s, %s, %s, %s, %d)", $1, $4, q($5), q($6), q($7), nm)
    menuHead[nm] = ($1 != prevKind || $2 != prevShown) ? sprintf("    -- %s (%s): %s", $9, $1, $2 == 1 ? "shown in the sidebar" : "not shown: home page, pages that need a route parameter, test pages") : ""
    prevKind = $1; prevShown = $2
  }
  END {
    print "-- Menu data for the Caspian sidebar. Generated by generate-menus-sql.sh from the pages'"'"' [Source] and @page attributes; don'"'"'t edit by hand."
    print "-- Run from the repository root (-f 65001 reads the file as UTF-8, -b stops on the first error):"
    print "--   sqlcmd -S \"localhost\\SQLEXPRESS\" -E -C -d caspian -f 65001 -b -i .claude/skills/caspian-dev-setup/scripts/seed-menus.sql"
    print "-- Safe to re-run: it only inserts groups (matched on subsystem + title) and menus (subsystem + SourceId) that don'"'"'t exist yet."
    print "-- It never updates or deletes rows. Restart the app afterwards: menus are cached at startup (SingletonMenuService)."
    print ""
    print "SET XACT_ABORT ON;"
    print "SET NOCOUNT ON;"
    print "BEGIN TRANSACTION;"
    print ""
    print "-- 1. Menu groups. Title and IconFont must be unique per subsystem (MenuCategoryService)."
    print "DECLARE @Categories TABLE (SubsystemKind tinyint NOT NULL, Title nvarchar(50) NOT NULL, IconFont nvarchar(50) NOT NULL, Ordering int NOT NULL);"
    print "INSERT @Categories (SubsystemKind, Title, IconFont, Ordering) VALUES"
    for (i = 1; i <= nc; i++) { if (catSub[i] != catSub[i-1]) print "    -- " catSub[i]; print "    " cats[i] (i < nc ? "," : ";") }
    print ""
    print "INSERT cmn.MenuCategories (Title, SubsystemKind, IconFont, Ordering)"
    print "SELECT c.Title, c.SubsystemKind, c.IconFont,"
    print "       c.Ordering + ISNULL((SELECT MAX(x.Ordering) FROM cmn.MenuCategories x WHERE x.SubsystemKind = c.SubsystemKind), 0)"
    print "FROM @Categories c"
    print "WHERE NOT EXISTS (SELECT 1 FROM cmn.MenuCategories x WHERE x.SubsystemKind = c.SubsystemKind AND x.Title = c.Title);"
    print ""
    print "-- 2. One row per page. SourceId is the page'"'"'s [Source] id. ShowOnMenu = 1 needs a URL and a group; ShowOnMenu = 0 needs no group."
    print "--    Ordering continues after the current maximum, as MenuService.AddAsync does."
    print "DECLARE @Menus TABLE (SubsystemKind tinyint NOT NULL, SourceId int NOT NULL, Title nvarchar(50) NOT NULL, URL nvarchar(50) NULL, Category nvarchar(50) NULL, Ordering int NOT NULL);"
    print "INSERT @Menus (SubsystemKind, SourceId, Title, URL, Category, Ordering) VALUES"
    for (i = 1; i <= nm; i++) { if (menuHead[i] != "") print menuHead[i]; print "    " menus[i] (i < nm ? "," : ";") }
    print ""
    print "DECLARE @MaxOrdering int = ISNULL((SELECT MAX(Ordering) FROM cmn.Menus), 0);"
    print "INSERT cmn.Menus (SubsystemKind, Title, SourceId, URL, MenuCategoryId, Ordering, ShowOnMenu, IsDropped)"
    print "SELECT m.SubsystemKind, m.Title, m.SourceId, m.URL, c.Id, @MaxOrdering + m.Ordering,"
    print "       CASE WHEN m.Category IS NULL THEN 0 ELSE 1 END, 0"
    print "FROM @Menus m"
    print "LEFT JOIN cmn.MenuCategories c ON c.SubsystemKind = m.SubsystemKind AND c.Title = m.Category"
    print "WHERE NOT EXISTS (SELECT 1 FROM cmn.Menus x WHERE x.SubsystemKind = m.SubsystemKind AND x.SourceId = m.SourceId);"
    print ""
    print "-- 3. Demo data only: menu access for the demo guest account (Demo/Demo.Web/Services/DemoGuestUser.cs)."
    print "--    User Id 1 sees every menu without access rows (MenuAccessibilityService.GetUserMenus), so this adds nothing when guest is user 1."
    print "DECLARE @GuestId int = (SELECT Id FROM cmn.Users WHERE UserName = N\x27guest\x27);"
    print "IF @GuestId IS NOT NULL AND @GuestId <> 1"
    print "    INSERT cmn.MenusAccessibility (MenuId, UserId)"
    print "    SELECT x.Id, @GuestId FROM cmn.Menus x"
    print "    WHERE NOT EXISTS (SELECT 1 FROM cmn.MenusAccessibility a WHERE a.MenuId = x.Id AND a.UserId = @GuestId);"
    print ""
    print "COMMIT TRANSACTION;"
    print ""
    print "SELECT m.SubsystemKind, COUNT(*) AS Menus, SUM(CAST(m.ShowOnMenu AS int)) AS ShownInSidebar,"
    print "       (SELECT COUNT(*) FROM cmn.MenuCategories c WHERE c.SubsystemKind = m.SubsystemKind) AS Groups"
    print "FROM cmn.Menus m GROUP BY m.SubsystemKind ORDER BY m.SubsystemKind;"
  }' "$tmp/menus"
} > "$out"
echo "Wrote $out: $(grep -c '^    ([0-9]*, [0-9]*, N' "$out") menu rows."
