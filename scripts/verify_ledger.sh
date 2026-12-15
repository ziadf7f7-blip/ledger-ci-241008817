#!/usr/bin/env bash
set -euo pipefail

./scripts/generate_ledger.sh tests/sample_batches

test -s REPORT.md
grep -q '^# Payment Ledger Audit Report$' REPORT.md
grep -q '^-Maintainer ID: 241008817$' REPORT.md
grep -q '^## Breakdown by Category$' REPORT.md
grep -qE '^-[a-z0-9_-]+: [0-9]+ transactions \(\$[0-9]+ approved, [0-9]+ issues\) \[(REVIEW|CLEAR)\]$' REPORT.md
diff -u tests/expected_output.txt REPORT.md
