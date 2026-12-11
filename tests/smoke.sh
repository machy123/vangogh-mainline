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

# Task 2: cloud build scaffold
for f in scripts/fetch-kernel.sh scripts/apply-patches.sh scripts/build-kernel.sh \
         .github/workflows/build.yml docs/design.md LICENSE README.md; do
  if [ ! -f "$f" ]; then
    echo "missing: $f"
    fail=1
  fi
done

for f in scripts/fetch-kernel.sh scripts/apply-patches.sh scripts/build-kernel.sh; do
  [ -f "$f" ] && { sh -n "$f" || fail=1; }
done

if [ -f scripts/fetch-kernel.sh ] && ! grep -q 'v7.3-rc7' scripts/fetch-kernel.sh; then
  echo "fetch-kernel.sh does not pin v7.3-rc7"
  fail=1
fi

if [ -f scripts/build-kernel.sh ] && ! grep -q 'sm7250-xiaomi-vangogh.dtb' scripts/build-kernel.sh; then
  echo "build-kernel.sh does not build the vangogh dtb"
  fail=1
fi

if [ -f .github/workflows/build.yml ] && ! grep -q 'ubuntu-24.04' .github/workflows/build.yml; then
  echo "workflow does not run on ubuntu-24.04"
  fail=1
fi

exit "$fail"
