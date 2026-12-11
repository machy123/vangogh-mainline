#!/bin/sh
# Smoke tests for the vangogh-mainline repo scripts and docs.
set -eu
cd "$(dirname "$0")/.."

fail=0
for f in scripts/fetch-stock.sh scripts/restore-stock.sh; do
  if [ ! -f "$f" ]; then
    echo "missing: $f"
    fail=1
    continue
  fi
  sh -n "$f" || fail=1
done

if [ ! -f .gitignore ]; then
  echo "missing: .gitignore"
  fail=1
elif ! grep -q '^stock/' .gitignore; then
  echo ".gitignore does not ignore stock/"
  fail=1
fi

if [ ! -f docs/device-baseline.md ]; then
  echo "missing: docs/device-baseline.md"
  fail=1
fi

if [ -f scripts/restore-stock.sh ] && ! grep -q 'vangogh' scripts/restore-stock.sh; then
  echo "restore-stock.sh lacks the vangogh product check"
  fail=1
fi

exit "$fail"
