# osxpve-cam: the laptop's own camera in macOS

Some laptops have a camera that is not a USB device (a MIPI sensor, as on Snapdragon X), so it cannot be passed to a
VM. osxpve-cam takes the pictures on the Proxmox host and shows them to macOS as an ordinary USB camera, 1280x720 or
640x480, up to 30 frames a second. No driver in macOS, except as noted below. The camera is on only while a program in
macOS uses it.

    camera -> libcamera -> GStreamer -> osxpve-uvcd (USB/IP device on vhci-hcd) -> QEMU usb-host -> macOS

Run on: ASUS Zenbook A16 (Snapdragon X2), Proxmox VE 9 arm64, kernel 7.3.5-1-pve, macOS 26 arm64, this package's 1.0.1
together with the patched vhci-hcd: 4 times 151 frames in 10 s at 1280x720, none dropped, the program killed each time; 20
more kills on the test pattern; the service stopped while the picture ran. No fault. Not tried: the package on an arm64
host without the patch, other laptops.

## Install

1. The camera must work on the host: `cam -l` (package libcamera-tools) lists it. For the Zenbook A16 see below.
2. `apt install ./osxpve-cam_1.0.2_all.deb gstreamer1.0-tools gstreamer1.0-plugins-base gstreamer1.0-libcamera`
   (the A16 needs libcamera 0.7: `-t trixie-backports`).
3. Give the VM a USB controller for the camera, in its `args`, and start the VM again:
   `-device qemu-xhci,id=osxpve-xhci`
4. `osxpve-cam-setup enable --vm VMID`. Without `--vm` the camera follows the laptop's screen from VM to VM.
   `--test` shows a test pattern instead of the camera.
5. `osxpve-cam-setup status` says what is missing.

Settings: `/etc/default/osxpve-cam`.

## macOS started with DriverKit off (dk=0)

arm64 guests that boot with `dk=0` ignore every USB camera: the property `CameraAssistantBundleID` is set by Apple's
DriverKit driver. v-aux 0.1.4 and newer has a small kext for that, VAuxCamera, in its guest kit; its `install.sh`
installs it by itself in such a guest (`--with camera` elsewhere).

## Do not kill the service

**On an arm64 host load the patched vhci-hcd first** (next section). With the kernel's own module the host crashes
(seen twice on kernel 7.3.5) when a request is taken back before it was answered: vhci-hcd then unmaps memory it had never
mapped. This package avoids that while it runs, but not when it is killed or the connection breaks. So the service first
takes the camera out of the VM and stops only then, however long that takes. x86 hosts are not affected.
- Stop it with `osxpve-cam-setup disable` or `systemctl stop osxpve-uvcd`, never with `kill -9`.
- After an update of the package the old service goes on; `systemctl restart osxpve-uvcd` when it suits you.
- `apt remove` stops it first, and refuses while a VM does not let the camera go.

## The patched vhci-hcd (arm64 hosts)

`/usr/share/osxpve-cam/kernel` has the patch (GPL-2.0, source only) and `build.sh`, which fetches vhci-hcd's source from
kernel.org and builds the module for the running kernel. With no VM holding the camera and the service stopped, as root:

    /usr/share/osxpve-cam/kernel/build.sh "$(uname -r)" /tmp/vhci
    install -D -m 644 /tmp/vhci/vhci-hcd.ko "/lib/modules/$(uname -r)/updates/vhci-hcd.ko"
    depmod && modprobe -r vhci-hcd && modprobe vhci-hcd

**After every kernel update do it again:** the new kernel starts with its own, unpatched module. `modinfo -n vhci-hcd`
must name a file in `updates/`. With Secure Boot the module must be signed.

## Zenbook A16

Proxmox's 7.3 kernels have no drivers for this laptop's cameras. `/usr/share/osxpve-cam/a16-modules` has the patches
(GPL-2.0) and `build.sh`, which fetches the kernel's sources from kernel.org and builds eight modules on the laptop. Its
README has the details and the risks. The device tree needs the camera nodes too: the patch
`lab/dts-patches/0003-arm64-dts-qcom-glymur-a16-cameras.patch` of https://github.com/rdmitry0911/zbm-openwrt-clevis,
tag 0.96. The boot images of that release are built with that folder's patches; look there for the one with
Proxmox's kernel.
