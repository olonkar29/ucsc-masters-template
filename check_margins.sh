#!/usr/bin/env bash
# Verify UCSC thesis margin requirements:
#   left >= 1.5in, right/top/bottom >= 1.25in, no headers.
# Usage: ./check_margins.sh [report.pdf]

set -euo pipefail

PDF="${1:-report.pdf}"
LOG="${PDF%.pdf}.log"
TOL_IN="0.01"   # ink-extent tolerance (~0.7pt, accounts for glyph protrusion)

if [[ ! -f "$PDF" ]]; then
  echo "error: $PDF not found" >&2
  exit 1
fi

for cmd in gs awk; do
  command -v "$cmd" >/dev/null || { echo "error: $cmd not installed" >&2; exit 1; }
done

echo "== Margin check: $PDF =="

gs -dNOPAUSE -dBATCH -dQUIET -sDEVICE=bbox "$PDF" 2>&1 \
  | awk -v tol="$TOL_IN" '
    /^%%HiResBoundingBox/ {
      n++
      left_in   = $2 / 72
      bottom_in = $3 / 72
      right_in  = (612 - $4) / 72
      top_in    = (792 - $5) / 72
      bad = ""
      if (left_in   < 1.5  - tol) bad = bad sprintf(" LEFT=%.3fin",   left_in)
      if (right_in  < 1.25 - tol) bad = bad sprintf(" RIGHT=%.3fin",  right_in)
      if (top_in    < 1.25 - tol) bad = bad sprintf(" TOP=%.3fin",    top_in)
      if (bottom_in < 1.25 - tol) bad = bad sprintf(" BOTTOM=%.3fin", bottom_in)
      if (bad != "") { printf("  page %3d:%s\n", n, bad); violations++ }
    }
    END {
      printf("\n  scanned %d pages, %d page(s) over margin (tol %sin)\n", n, violations+0, tol)
    }'

if [[ -f "$LOG" ]]; then
  echo
  echo "== Overfull hboxes (from $LOG) =="
  if grep -q "Overfull \\\\hbox" "$LOG"; then
    grep -B 1 "Overfull \\\\hbox" "$LOG" | grep -v "^--$"
  else
    echo "  none"
  fi
fi
