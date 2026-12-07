#!/usr/bin/env bash
# Loads the Caspian sample data (see README.md) into a database: runs every NN-*.sql file here in name order.
# Each file is one transaction and skips itself if its module already has data, so re-running is safe.
# Usage: bash .claude/skills/caspian-dev-setup/scripts/sample-data/load-sample-data.sh "<server>" [database]
#   e.g. bash .../load-sample-data.sh "localhost\SQLEXPRESS"            (database defaults to caspian)
set -euo pipefail
server=${1:?'Usage: load-sample-data.sh "<server, e.g. localhost\SQLEXPRESS>" [database]'}
db=${2:-caspian}
cd "$(dirname "$0")"    # sqlcmd -i needs a relative or Windows path under Git Bash

for f in [0-9][0-9]-*.sql; do
  echo "=== $f"
  if ! sqlcmd -S "$server" -E -C -d "$db" -f 65001 -b -i "$f"; then
    echo "FAILED in $f. Nothing from that file was saved (it runs as one transaction); earlier files were." >&2
    exit 1
  fi
done

echo "=== Rows per schema"
sqlcmd -S "$server" -E -C -d "$db" -W -s"|" -Q "SET NOCOUNT ON;
SELECT s.name AS [schema], COUNT(*) AS tables, SUM(CASE WHEN p.rows > 0 THEN 1 ELSE 0 END) AS filled, SUM(p.rows) AS [rows]
FROM sys.tables t JOIN sys.schemas s ON s.schema_id = t.schema_id
JOIN (SELECT object_id, SUM(rows) AS rows FROM sys.partitions WHERE index_id IN (0, 1) GROUP BY object_id) p ON p.object_id = t.object_id
WHERE t.name <> '__EFMigrationsHistory' GROUP BY s.name ORDER BY s.name"
