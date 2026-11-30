#!/usr/bin/env bash
# Run the Meridian Retail MySQL dataset pack in its required order.
#
# 1. Put the pack's .sql files (00_... to 08_...) in databases/meridian-retail-mysql/pack/
#    That folder is git-ignored: the files stay in your codespace and never reach GitHub.
# 2. Run one stage at a time (each stage needs the ones before it):
#
#    bash databases/meridian-retail-mysql/run_pack.sh base          # 00, 01, 02  five connected tables + verify
#    bash databases/meridian-retail-mysql/run_pack.sh model         # 03          normalised model, view, snapshot
#    bash databases/meridian-retail-mysql/run_pack.sh acid          # 04          inventory, payments, stored procedure
#    bash databases/meridian-retail-mysql/run_pack.sh performance   # 06          250,000 events, plans, indexes
#    bash databases/meridian-retail-mysql/run_pack.sh security      # 07          masked views, audit triggers, roles
#    bash databases/meridian-retail-mysql/run_pack.sh verify        # 08          final counts, orphans, reconciliations
#    bash databases/meridian-retail-mysql/run_pack.sh all           # everything above, in order
#
# 05 (transaction labs) is not run here. Open it and run its exercises step by step,
# ideally in TWO terminals (`mysql` in each) so you can watch the locks block each other.
#
# Each file runs in its own single connection and must finish before the next starts,
# which is the same as running a complete file in one MySQL Workbench tab. Runs as root, because the
# security stage needs CREATE ROLE / GRANT.
set -euo pipefail
PACK="$(cd "$(dirname "$0")" && pwd)/pack"
MYSQL=(mysql -h mysql -uroot -prootpass --default-character-set=utf8mb4 --table)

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
    echo "!! No file starting with ${prefix}_ in $PACK. Copy the pack's .sql files there first." >&2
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
