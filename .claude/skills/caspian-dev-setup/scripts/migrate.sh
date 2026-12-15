#!/usr/bin/env bash
# Applies every Caspian module's EF Core migrations to the TestDB database, in the order that the
# cross-module foreign keys require. Safe to re-run: applied migrations are skipped.
#
# Prerequisites: run from the repository root, after building the solution with Visual Studio MSBuild
# (Debug), with dotnet-ef installed. The connection string comes from Main's configuration exactly as the
# app sees it (TestDB, or the ConnectionStrings__TestDB environment variable if set).
#
# Usage: bash .claude/skills/caspian-dev-setup/scripts/migrate.sh
set -u
export PATH="$PATH:$HOME/.dotnet/tools"

if [ ! -f Caspian.sln ]; then
  echo "Run this from the repository root (the folder containing Caspian.sln)." >&2
  exit 2
fi
if ! dotnet ef --version >/dev/null 2>&1; then
  echo "dotnet-ef is not installed. See step 4 of SKILL.md." >&2
  exit 2
fi

# step <project> <context> [target-migration]
step() {
  local project=$1 context=$2 target=${3:-} log
  echo "=== $context ${target:-(latest)}"
  log=$(mktemp)
  if ! dotnet ef database update $target --project "$project" --startup-project Main \
         --context "$context" --no-build >"$log" 2>&1; then
    grep -v "dbug" "$log" | grep -E "rror|xception|PendingModelChanges" | head -20
    echo "FAILED at $context. Fix the error above (see SKILL.md / troubleshooting.md), rebuild, and re-run." >&2
    rm -f "$log"
    exit 1
  fi
  grep -E "Applying migration|No migrations were applied|Done\." "$log"
  rm -f "$log"
}

# is_pending <project> <context> <migration-id>: true if that migration is not yet applied
is_pending() {
  dotnet ef migrations list --project "$1" --startup-project Main --context "$2" --no-build 2>/dev/null \
    | grep -q -E "^$3 \(Pending\)"
}

# Engine (cmn) and Accounting (acc) first: the other modules have foreign keys to their tables.
step Engine/Engine.Model Caspian.Engine.Model.Context
step Accounting/Accounting.Model Accounting.Model.Context
step Demo/Demo.Model Demo.Model.Context
step Investment/Investment.Model Investment.Model.Context
step Marketing/Marketing.Model Marketing.Model.MarketingContext
step PaymentAndReceipt/PaymentAndReceipt.Model PaymentAndReceipt.Model.Context
step Institute/Institute.Model Institute.Model.Context

# Procurement (pcm) and Warehouse (wh) reference each other. Procurement 'First' creates pcm.Suppliers,
# which Warehouse 'First' needs; Procurement 'Second' adds foreign keys to wh.* tables.
# Only stop at 'First' while 'Second' is still pending: targeting 'First' on a database that already has
# 'Second' would roll 'Second' back.
if is_pending Procurement/Procurement.Model Procurement.Model.Context 20260723111405_Second; then
  step Procurement/Procurement.Model Procurement.Model.Context 20260723110842_First
fi
step warehouse/Warehouse.Model Warehouse.Model.Context
step Procurement/Procurement.Model Procurement.Model.Context

echo "All module migrations applied."
