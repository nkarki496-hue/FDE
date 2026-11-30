#!/usr/bin/env bash
# Run the Meridian Retail MySQL dataset pack in its required order.
#
# Put the pack's .sql files in databases/meridian-retail-mysql/ (next to this script) and run one stage
# at a time. Each stage needs the ones before it:
#
#    bash databases/meridian-retail-mysql/run_pack.sh base          # 00, 01, 02  five connected tables + verify
#    bash databases/meridian-retail-mysql/run_pack.sh model         # 03          normalised model, view, snapshot
#    bash databases/meridian-retail-mysql/run_pack.sh acid          # 04          inventory, payments, stored procedure
#    bash databases/meridian-retail-mysql/run_pack.sh performance   # 06          250,000 events, plans, indexes
#    bash databases/meridian-retail-mysql/run_pack.sh security      # 07          masked views, audit triggers, roles
#    bash databases/meridian-retail-mysql/run_pack.sh verify        # 08          counts, orphans, reconciliations
#    bash databases/meridian-retail-mysql/run_pack.sh all           # everything above, in order
#
# 05 (transaction labs) is interactive: open it and run the exercises by hand,
# in two terminals (`mysql meridian_retail` in each) for the locking ones.
#
# Each file runs as a complete script in its own single connection and must finish
# before the next starts, like running a whole file in one MySQL Workbench tab, so
# DELIMITER blocks work. Runs as root, because the security stage needs CREATE ROLE / GRANT.
set -euo pipefail
PACK="$(cd "$(dirname "$0")" && pwd)"   # the .sql files sit next to this script
MYSQL=(mysql -h "${MYSQL_HOST:-127.0.0.1}" -uroot -prootpass --default-character-set=utf8mb4 --table)

declare -A STAGE=(
  [base]="00 01 02"
  [model]="03"
  [acid]="04"
  [performance]="06"
  [security]="07"
  [verify]="08"
)
ORDER=(base model acid performance security verify)

run_prefix() {
  local prefix=$1 file
  file=$(ls "$PACK"/"${prefix}"_*.sql 2>/dev/null | head -n 1 || true)
  if [[ -z "$file" ]]; then
    echo "!! No file starting with ${prefix}_ in $PACK. Upload that .sql file to databases/meridian-retail-mysql/ first." >&2
    exit 1
  fi
  echo
  echo "=== $(basename "$file") ==="
  local start=$SECONDS
  "${MYSQL[@]}" < "$file" 2> >(grep -v "Using a password on the command line" >&2)
  echo "--- finished in $((SECONDS - start))s"
}

stage=${1:-}
if [[ "$stage" == "all" ]]; then
  for s in "${ORDER[@]}"; do for p in ${STAGE[$s]}; do run_prefix "$p"; done; done
elif [[ -n "$stage" && -n "${STAGE[$stage]:-}" ]]; then
  for p in ${STAGE[$stage]}; do run_prefix "$p"; done
else
  echo "usage: $0 {base|model|acid|performance|security|verify|all}" >&2
  exit 2
fi
echo
echo "Done: $stage"
