#!/bin/bash
# SPDX-License-Identifier: GPL-2.0-or-later
# build-kernel.sh [WORKDIR] : builds the 4 KB-granule XNU of this folder on a Mac, from Apple's published sources and
# xnu-12377.101.15-4k.patch. Default WORKDIR: ~/xnu-4k-build (about 1 GB). Nothing outside WORKDIR is changed.
#
# Needs: Xcode 26.4.1, the Kernel Debug Kit 26.4.1 (25E253) in /Library/Developer/KDKs, cmake and ninja in PATH.
# The kernel links nothing from the Kernel Debug Kit; XNU's makefiles only want its path.
set -euo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
W=${1:-$HOME/xnu-4k-build}
KDK=/Library/Developer/KDKs/KDK_26.4.1_25E253.kdk
PATCH=$HERE/xnu-12377.101.15-4k.patch
die() { echo "build-kernel.sh: $*" >&2; exit 1; }
[ "$(uname -s)" = Darwin ] || die "run this on macOS"
[ -d "$KDK" ] || die "$KDK is missing: install the Kernel Debug Kit 26.4.1 (25E253) from developer.apple.com/download/all"
CMAKE=$(command -v cmake) && NINJA=$(command -v ninja) || die "cmake and ninja must be in PATH"
[ -f "$PATCH" ] || die "$PATCH is missing"
mkdir -p "$W/src" "$W/log" "$W/sdk"
step() { echo "$(date +%H:%M:%S) $*"; }

fetch() { # repository tag
	[ -d "$W/src/$1/.git" ] || git -c advice.detachedHead=false clone -q --depth 1 -b "$2" "https://github.com/apple-oss-distributions/$1" "$W/src/$1"
}
step "Apple's sources"
fetch xnu xnu-12377.101.15
fetch AvailabilityVersions AvailabilityVersions-157.2
fetch libdispatch libdispatch-1542.100.32

step "a private copy of the SDK"
SDK0=$(xcrun -sdk macosx -show-sdk-path)
SDK=$W/sdk/MacOSX.sdk
[ -d "$SDK" ] || ditto "$SDK0" "$SDK"
export SDKROOT_RESOLVED=$SDK HOST_SDKROOT_RESOLVED=$SDK0 SDKVERSION
SDKVERSION=$(xcrun -sdk macosx -show-sdk-version)
PLATFORMPATH=$(xcrun -sdk macosx -show-sdk-platform-path); export PLATFORMPATH

step "AvailabilityVersions"
(cd "$W/src/AvailabilityVersions" && make install DSTROOT="$PWD/dst" CMAKE="$CMAKE" NINJA="$NINJA") >"$W/log/availability.log" 2>&1 \
	|| die "AvailabilityVersions failed, see $W/log/availability.log"
ditto "$W/src/AvailabilityVersions/dst/usr/local/libexec" "$SDK/usr/local/libexec"

cd "$W/src/xnu"
if [ ! -f .osxpve-patched ]; then
	step "the patch"
	patch -p1 -s <"$PATCH"
	touch .osxpve-patched
fi

headers() { # log name
	make SDKROOT="$SDK" KDKROOT="$KDK" ARCH_CONFIGS="X86_64 ARM64" OBJROOT="$W/hdrs/obj" SYMROOT="$W/hdrs/sym" DSTROOT="$W/hdrs/dst" \
		installhdrs >"$W/log/$1.log" 2>&1 || die "XNU's headers failed, see $W/log/$1.log"
	chmod -R u+w "$SDK"
	ditto "$W/hdrs/dst" "$SDK"
}
step "XNU's headers"
headers installhdrs

step "libfirehose_kernel (from libdispatch)"
K=$SDK/System/Library/Frameworks/Kernel.framework
(cd "$W/src/libdispatch" && xcodebuild install -sdk macosx ARCHS='x86_64 arm64e' VALID_ARCHS='x86_64 arm64e' \
	HEADER_SEARCH_PATHS="$PWD $K/PrivateHeaders $K/Headers $SDK/usr/local/include/os $SDK/usr/local/include/firehose $SDK/usr/local/include" \
	-target libfirehose_kernel PRODUCT_NAME=firehose_kernel DSTROOT="$PWD/dst") >"$W/log/firehose.log" 2>&1 \
	|| die "libfirehose_kernel failed, see $W/log/firehose.log"
ditto "$W/src/libdispatch/dst/usr/local" "$SDK/usr/local"

step "the kernel"
# clang without its warnings: XNU asks for all of them, and writing millions of lines takes most of the build's time
export CCC_OVERRIDE_OPTIONS="#+-w"
make SDKROOT="$SDK" KDKROOT="$KDK" TARGET_CONFIGS="RELEASE ARM64 VMAPPLE" BUILD_LTO=0 BUILD_WERROR=0 CONCISE=1 \
	OBJROOT="$W/out/obj" SYMROOT="$W/out/sym" DSTROOT="$W/out/dst" -j"$(sysctl -n hw.ncpu)" >"$W/log/kernel.log" 2>&1 \
	|| die "the kernel failed, see $W/log/kernel.log"
cp "$W/out/obj/RELEASE_ARM64_VMAPPLE/kernel.release.vmapple.unstripped" "$W/kernel.release.vmapple"
step "done: $W/kernel.release.vmapple"
dwarfdump --uuid "$W/kernel.release.vmapple" 2>/dev/null || true
