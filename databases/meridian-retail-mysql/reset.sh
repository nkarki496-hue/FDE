#!/usr/bin/env bash
# Rebuild the Meridian Retail database from scratch: drop, recreate, reload.
# Run it any time you've changed or deleted data while practising
# (and once on an existing codespace, to create the database the first time).
#
#   bash databases/meridian-retail-mysql/reset.sh
set -euo pipefail
cd "$(dirname "$0")"
echo "Recreating meridian_practice tables..."
mysql -h mysql -uroot -prootpass < init/01_schema.sql
echo "Loading data..."
mysql -h mysql -uroot -prootpass meridian_practice < init/02_load_data.sql
echo "Done. Connect with: mysql meridian_practice"
