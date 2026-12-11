#!/bin/sh
# Apply the vendored patch series to the kernel tree.
# A missing patches/series is fine: the CI scaffold builds before patches exist.
set -eu

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SERIES="patches/series"
if [ ! -f "$SERIES" ]; then
    echo "no patches/series yet; building the pristine kernel"
    exit 0
fi

git -C build/linux reset --hard
git -C build/linux clean -fdx

while IFS= read -r patch; do
    case "$patch" in
        ''|'#'*) continue ;;
    esac
    patch=$(printf '%s' "$patch" | tr -d '\r')
    echo "applying $patch"
    git -C build/linux apply --index "$ROOT/$patch"
done < "$SERIES"
