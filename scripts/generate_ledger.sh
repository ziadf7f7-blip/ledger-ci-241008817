#!/usr/bin/env bash
set -euo pipefail

target_dir="${1:-batches}"
maintainer_id="241008817"
high_value_limit=850

if [[ ! -d "$target_dir" ]]; then
  echo "Error: target directory '$target_dir' does not exist." >&2
  exit 1
fi

shopt -s nullglob
csv_files=("$target_dir"/*.csv)
shopt -u nullglob

if (( ${#csv_files[@]} == 0 )); then
  echo "Error: no .csv files found in '$target_dir'." >&2
  exit 1
fi

total_tx=0
approved_volume=0
flagged_or_declined=0
high_value_count=0

declare -A cat_tx
declare -A cat_approved
declare -A cat_issues

for filepath in "${csv_files[@]}"; do
  line_num=0
  while IFS=, read -r tx_id category status amount; do
    line_num=$((line_num + 1))
    [[ -z "${tx_id// }" ]] && continue
    if (( line_num == 1 )) && [[ "$tx_id" == "tx_id" ]]; then
      continue
    fi

    tx_id="${tx_id//$'\r'/}"
    category="${category//$'\r'/}"
    status="${status//$'\r'/}"
    amount="${amount//$'\r'/}"

    total_tx=$((total_tx + 1))
    cat_tx["$category"]=$(( ${cat_tx["$category"]:-0} + 1 ))

    if [[ "$status" == "approved" ]]; then
      approved_volume=$((approved_volume + amount))
      cat_approved["$category"]=$(( ${cat_approved["$category"]:-0} + amount ))
    elif [[ "$status" == "flagged" || "$status" == "declined" ]]; then
      flagged_or_declined=$((flagged_or_declined + 1))
      cat_issues["$category"]=$(( ${cat_issues["$category"]:-0} + 1 ))
    fi

    if (( amount > high_value_limit )); then
      high_value_count=$((high_value_count + 1))
    fi
  done < "$filepath"
done

{
  echo "# Payment Ledger Audit Report"
  echo "-Maintainer ID: $maintainer_id"
  echo "-Total Transactions: $total_tx"
  echo "-Approved Volume: \$$approved_volume"
  echo "-Flagged or Declined: $flagged_or_declined"
  echo "-High-Value Transactions (>$high_value_limit): $high_value_count"
  echo ""
  echo "## Breakdown by Category"

  mapfile -t sorted_cats < <(printf '%s\n' "${!cat_tx[@]}" | LC_ALL=C sort)
  for cat in "${sorted_cats[@]}"; do
    tx_c=${cat_tx["$cat"]:-0}
    app_v=${cat_approved["$cat"]:-0}
    iss_c=${cat_issues["$cat"]:-0}
    if (( iss_c > 0 )); then
      badge="[REVIEW]"
    else
      badge="[CLEAR]"
    fi
    echo "-$cat: $tx_c transactions (\$$app_v approved, $iss_c issues) $badge"
  done
} > REPORT.md
