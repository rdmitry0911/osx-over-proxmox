#!/bin/bash
# SPDX-License-Identifier: GPL-2.0-or-later
# make-kernelcache.sh KERNEL [OUT] : makes the file \EFI\OC\kernelcache from our kernel and the kexts of Apple's Kernel
# Debug Kits. It contains Apple's kexts, so everyone makes it for themselves; please do not pass it on.
#
# Run it on a Mac with macOS 26.4.1 (25E253). kmutil takes the kexts from the Kernel Debug Kit of the running system, so
# another version of macOS gives another set of kexts, which has not been tried.
# Needs two Kernel Debug Kits from developer.apple.com/download/all: 26.4.1 (25E253) installed, and 26.6.2 (25G83),
# installed too or unpacked, with KDK2=/path/to/it. Asks for the administrator's password: kmutil accepts only kexts that
# belong to root, so a read-only image with both kits' kexts is mounted over the installed kit while kmutil runs. The
# installed kit is not changed.
set -euo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
KERNEL=${1:?usage: make-kernelcache.sh KERNEL [OUT]}
OUT=${2:-kernelcache}
KD=/Library/Developer/KDKs/KDK_26.4.1_25E253.kdk
KDK2=${KDK2:-/Library/Developer/KDKs/KDK_26.6.2_25G83.kdk}
FROM2="IOGPUFamily IOSurface AppleParavirtGPUIOGPUFamily AppleParavirtIOSurface"
die() { echo "make-kernelcache.sh: $*" >&2; exit 1; }
[ "$(uname -s)" = Darwin ] || die "run this on macOS"
[ "$(sw_vers -buildVersion)" = 25E253 ] || die "this Mac runs $(sw_vers -buildVersion); it must be macOS 26.4.1 (25E253)"
[ -f "$KERNEL" ] || die "$KERNEL is missing"
[ -d "$KD/System/Library/Extensions" ] || die "$KD is missing"
for k in $FROM2; do [ -d "$KDK2/System/Library/Extensions/$k.kext" ] || die "$k.kext is missing in $KDK2"; done
mount | grep -q " on $KD " && die "something is mounted on $KD already"
T=$(mktemp -d); MOUNTED=0
finish() {
	[ $MOUNTED = 0 ] || sudo hdiutil detach "$KD" -quiet || sudo hdiutil detach "$KD" -force -quiet
	sudo rm -rf "$T"
}
trap finish EXIT

echo "Preparing the kexts..."
sudo cp -cR "$KD" "$T/kdk" 2>/dev/null || sudo cp -R "$KD" "$T/kdk"
for k in $FROM2; do
	sudo rm -rf "$T/kdk/System/Library/Extensions/$k.kext"
	sudo cp -R "$KDK2/System/Library/Extensions/$k.kext" "$T/kdk/System/Library/Extensions/"
done
sudo chown -R 0:0 "$T/kdk"
sudo hdiutil create -quiet -srcfolder "$T/kdk" -srcowners on -volname KDK4K -format UDRO -o "$T/kdk.dmg"
sudo hdiutil attach -nobrowse -readonly -noautoopen -owners on -mountpoint "$KD" "$T/kdk.dmg" >/dev/null
MOUNTED=1

echo "Linking the kernel collection..."
# shellcheck disable=SC2046
kmutil create -a arm64e -z -V release -n boot -B "$T/kc" -k "$KERNEL" \
	-r /System/Library/Extensions -r "$KD/System/Library/Extensions" -r /System/Library/DriverExtensions \
	-x $(sed 's/^/ -b /' "$HERE/bootkc-kexts.txt")
/usr/bin/python3 "$HERE/mkim4p.py" "$T/kc" "$OUT"
shasum -a 256 "$OUT"
