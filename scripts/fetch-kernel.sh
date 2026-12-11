#!/bin/sh
# Fetch the pinned mainline kernel tree (shallow clone).
set -eu

KERNEL_VERSION="${KERNEL_VERSION:-v7.3-rc7}"
mkdir -p build

if [ ! -d build/linux/.git ]; then
    git clone --depth 1 --branch "$KERNEL_VERSION" \
        https://github.com/torvalds/linux.git build/linux
fi

git -C build/linux rev-parse HEAD > build/kernel-commit.txt
echo "kernel: $KERNEL_VERSION ($(cat build/kernel-commit.txt))"
