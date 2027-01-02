# macOS kernel for Snapdragon X

Processors like the Snapdragon X2 Elite have no 16 KB translation granule, and Apple's kernel needs it. So under KVM on such
a computer macOS stops before its first line of text. This is Apple's open-source kernel (XNU) changed to use the 4 KB
granule. Programs in macOS still see 16 KB pages.

You need it only if your processor has no 16 KB granule. On other ARM processors keep Apple's kernel.

## What is in the release

`xnu-4k-arm64_12377.101.15-osxpve1.tar.gz`:

| File | What it is |
|---|---|
| `kernel.release.vmapple` | the built kernel |
| `xnu-12377.101.15-4k.patch` | all our changes to Apple's source |
| `build-kernel.sh` | builds the kernel from Apple's source and the patch |
| `make-kernelcache.sh`, `mkim4p.py`, `bootkc-kexts.txt` | make the file that the bootloader loads |
| `APPLE_LICENSE` | the licence of the kernel and of the patch |

Sources, all from Apple:

- XNU: https://github.com/apple-oss-distributions/xnu/tree/xnu-12377.101.15 (macOS 26.4.1)
- libdispatch, for one small library: https://github.com/apple-oss-distributions/libdispatch/tree/libdispatch-1542.100.32
- AvailabilityVersions, only for the build: https://github.com/apple-oss-distributions/AvailabilityVersions/tree/AvailabilityVersions-157.2

The patch and the scripts are also in [kernel-arm64](kernel-arm64). Nothing in this kernel comes from Apple's closed parts:
where Apple's own build links closed objects from the Kernel Debug Kit, ours has small stand-ins.

## Why you have to make one file yourself

The bootloader loads a *kernelcache*: the kernel linked with about 220 kexts. Those kexts are Apple's and are not open
source, so we cannot give them to you. You take them from Apple's Kernel Debug Kits on a Mac, once.

## What you need

- **A Mac with macOS 26.4.1 (25E253).** Another version gives other kexts, and we have not tried that.
- **Two Kernel Debug Kits** from [Apple's downloads](https://developer.apple.com/download/all/) (a free Apple account is enough):
  *26.4.1 build 25E253* and *26.6.2 build 25G83*. Install both.
- **A macOS 26.6.2 (25G83) guest** on the Proxmox computer. That is the version this kernel has been used with.
- **Our build of Ambrosia** from the arm64 graphics package. The original Ambrosia 0.1.3 does not load a kernel from the
  EFI partition. How to make an arm64 macOS VM is described in its [documentation](https://github.com/rdmitry0911/ambrosia/tree/osxpve-1/docs).

## Install

**1. Make the kernelcache, on the Mac.** Unpack the archive, then:

    ./make-kernelcache.sh kernel.release.vmapple kernelcache

If the second kit is not in `/Library/Developer/KDKs`, name its folder: `KDK2=/path ./make-kernelcache.sh ...`. The script asks
for the administrator's password and takes a few minutes. The result is about 80 MB.

**2. Put it on the VM's EFI partition, on the Proxmox computer.** Shut the VM down and make a copy of the disk or file that
holds the EFI partition. The partition needs 100 MB of free space. ESP is that disk or file; `1048576` is right when the
partition starts at 1 MiB, as usual:

    apt install mtools
    mcopy -o -i ESP@@1048576 kernelcache ::/EFI/OC/kernelcache
    mcopy -o -i ESP@@1048576 /opt/uniq-vgpu/uniq-vgpu_1.0.0_arm64/guest/ambrosia-f5/*.efi ::/EFI/BOOT/BOOTAA64.EFI

**3. The VM's options.** KVM on these processors needs these in the VM's `args`:

    -machine highmem=on,highmem-ecam=off,highmem-mmio=off,gic-version=3,msi=gicv2m -cpu host,sve=off,kvm-psci-version=1.1

**4. Start the VM.** Its serial console shows
`ambrosia: kernel collection from the ESP: \EFI\OC\kernelcache`, and then `Darwin Kernel Version 25.4.0`. In macOS
`sysctl kern.uuid` prints `340FDC1F-3E2B-3470-9233-10A44F4F265B`.

**To go back:** remove `EFI/OC/kernelcache` from the partition. Ambrosia then loads the kernel of the installed macOS.

## What has been tested

- This exact kernel, with a kernelcache made by `make-kernelcache.sh`, was started twice on a copy of a macOS 26.6.2 guest,
  without graphics: macOS started its services both times. We did not log in to those starts.
  A third start with the arm64 graphics package also reached macOS, and it drew through the GPU without errors.
- Our own guests have run on earlier builds of this kernel. Those were linked with Apple's closed objects, this one is not.
- Used on one computer: a laptop with a Snapdragon X2 Elite, guest macOS 26.6.2.
- **Do not update an arm64 guest to macOS 27.** Apple already offers 27.3.1 inside 26.6.2 guests. This kernel is made for
  macOS 26 and has not been tried with 27, and with our current Wi-Fi driver (`vAirport.kext`) a guest on 27 does not start.
  Turn automatic updates off: System Settings > General > Software Update.
- An update of macOS in the guest does not update this kernel. Its kexts stay those of 26.4.1 and 26.6.2.
- The kernel runs without two protections of Apple's: branch target checks in the kernel, and different pointer
  authentication keys for each process. KVM offers no counterpart of the calls Apple's kernel uses for the keys.

## What the patch changes

- 4 KB translation granule with 16 KB pages for programs; user addresses of 47 bits, as programs expect.
- The order of memory writes when a page is mapped, and one barrier that these processors need and Apple's do not.
- Time from the physical counter, scaled to Apple's 24 MHz: the virtual counter of these processors is unreliable under
  KVM, and macOS's sound assumes 24 MHz.
- Time during which the VM is paused for sleep does not count in `mach_absolute_time`.
- More than 13 GB of memory for the guest.
- No calls to Apple's hypervisor.
- A rule for work intervals that Apple's own kernel has and the published source lacks; without it many apps quit on the
  first two-finger scroll.
- DTrace probes for local functions.

## Build the kernel yourself

On a Mac with Xcode 26.4.1, the Kernel Debug Kit 26.4.1, `cmake` and `ninja`:

    ./build-kernel.sh

It works in `~/xnu-4k-build` (about 1 GB). It takes a few minutes. The result has another `kern.uuid` than ours.
