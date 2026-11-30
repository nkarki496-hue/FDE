#!/usr/bin/env bash
# Rebuild the practice database from scratch (drop tables, recreate, reload CSVs).
# Use it after you've changed or deleted data while practising.
#
#   bash databases/annapurna-mysql/reset.sh
set -euo pipefail
cd "$(dirname "$0")"
echo "Recreating tables..."
mysql -h mysql -uroot -prootpass < init/01_schema.sql
echo "Loading data..."
mysql -h mysql -uroot -prootpass annapurna < init/02_load_data.sql
echo "Done."
