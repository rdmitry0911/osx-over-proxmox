# osx-over-proxmox

Host packages and macOS drivers for running macOS in a Proxmox VE virtual machine with the computer's own devices.

**Early release, for people who already have a working macOS VM.** There is no installer here yet.

## The idea

Proxmox acts as one big firmware for the guest. The host keeps its Linux drivers. Each device the guest sees is a
PCI function served by its own process on the host, and a small driver in macOS hands it to Apple's own software.
QEMU is the stock one from Proxmox VE, without patches.

## What is here

| Package | Where | What it does |
|---|---|---|
| **Uni-Q vGPU** 1.0.0 | host, with the macOS part inside | a Metal graphics card for macOS, drawn by the host's GPU; hardware video decoding on amd64. See [GRAPHICS.md](GRAPHICS.md) |
| **QSM Direct** | host | the VM's screen, keyboard, mouse and clipboard in the browser, from the Proxmox page |
| **qsm-desktop-agent** | macOS | the clipboard between macOS and the QSM Direct console |
| **macOS kernel for Snapdragon X** | arm64 VM | Apple's open-source kernel, changed to start under KVM on these processors. See [KERNEL-ARM64.md](KERNEL-ARM64.md) |
| **uniq-vgpu-apple-files** | macOS and host | takes two files that the graphics needs from your own macOS. See [APPLE-FILES.md](APPLE-FILES.md) |
| **qdev-host**, **qdev-host-pve** 0.6.10 | host | runs the device processes and connects them to the VM; `qdevctl` and a section in the Proxmox Hardware panel |
| **pve-ui-overlays** 0.1.1 | host | lets packages add to the Proxmox web interface; qdev-host-pve needs it |
| **v-airport** 0.1.3 | host | the host's Wi-Fi card and Bluetooth as native macOS Wi-Fi (Wi-Fi 6 and 7) and Bluetooth |
| **vAirport.kext**, **VAPBluetooth.kext** | macOS | their drivers |
| **v-aux** 0.1.4 | host, with the macOS kit inside | battery, trackpad, keyboard, sound, panel brightness, SD card reader, fingerprint sensor |
| **osxpve-cam** 1.0.2 | host | a laptop camera that is not a USB device, shown to macOS as a USB camera. See [CAMERA.md](CAMERA.md) |
| **HostUSB** | macOS | menu bar app that moves the host's USB devices into the VM; experimental |
| **GPU status** (uniq-vgpu-gpumon) 0.4 | macOS and host | menu bar app that shows how busy the host's GPU is; preview |

## Source code

A large part of the source code is already open:

- [qdev-host](https://github.com/rdmitry0911/qdev-host): the device host, its Proxmox part and GPU status;
- [vAirport](https://github.com/rdmitry0911/vAirport): Wi-Fi, both the host part and the macOS driver;
- [qsm-rd](https://github.com/rdmitry0911/qsm-rd): QSM Direct and its clipboard agent;
- [pve-ui-overlays](https://github.com/rdmitry0911/pve-ui-overlays);
- [ambrosia](https://github.com/rdmitry0911/ambrosia/tree/osxpve-1): our build of the arm64 bootloader;
- [kernel-arm64](kernel-arm64): our changes to Apple's open-source kernel.

The rest will be opened once we have chosen a licence for it. Until then it comes as binaries, free to use on your own
machines. [THIRD-PARTY.md](THIRD-PARTY.md) says which is which, file by file.

## You need

- Proxmox VE 9, amd64 or arm64.
- A macOS 26 VM that starts: with OpenCore on x86-64, with Ambrosia on arm64. We ship no OpenCore. Our build of Ambrosia
  comes with the arm64 graphics package.
- **On arm64:** Apple's kernel does not start under KVM on Snapdragon X processors. For them there is our build of Apple's
  open-source kernel, with the patch and instructions: [KERNEL-ARM64.md](KERNEL-ARM64.md). You need a Mac once to
  prepare one file.
- Kext signing turned off in the VM's SIP settings.
- For Bluetooth, macOS must not see that it runs in a VM (`sysctl kern.hv_vmm_present` gives 0).
- **Wi-Fi on x86-64 needs one extra step.** A stock OpenCore cannot inject vAirport.kext: macOS panics. Choose one:
  - With the stock OpenCore 1.0.8: `sudo ./install.sh --auxkc install`. It puts the kexts into macOS itself. Checked on macOS 26.2 with a simulated card, not on 26.4 to 26.7. After an update from 26.3
    to 26.4 or later, install again with the other file.
  - With your own OpenCorePkg 1.0.8, built with the patch from
    [vAirport/guest/opencore](https://github.com/rdmitry0911/vAirport/tree/main/guest/opencore):
    `sudo ./install.sh --opencore DIR --opencore-patched install`. Without the patch macOS will not start, so take a
    snapshot of the VM first.
- On x86-64, vAirport.kext must fit the macOS version:

| macOS | File |
|---|---|
| 26.2, 26.3 | `vAirport-2502.kext.tgz` |
| 26.4, 26.6, 26.7 | `vAirport-2506.kext.tgz` |
| 26.4, 26.6, 26.7 on arm64 | `vAirport-arm64e.kext.tgz` |

On macOS 26.5 none of them starts.

## Install

Download the files from Releases and check them: `sha256sum -c SHA256SUMS --ignore-missing`.

On the host (`amd64` or `arm64`):

    apt install ./pve-ui-overlays_0.1.1_all.deb ./qdev-host_0.6.10_amd64.deb ./qdev-host-pve_0.6.10_all.deb
    apt install ./v-aux_0.1.4_amd64.deb ./v-airport_0.1.3_amd64.deb

Graphics has its own page: [GRAPHICS.md](GRAPHICS.md).

QSM Direct on amd64 comes from its [signed APT repository](https://rdmitry0911.github.io/qsm-rd/). On arm64 use the
files from this release:

    apt install ./qsm-pve-direct_0.4.0+stock4.14.exp252.panel12_arm64.deb \
                ./qsm-pve-direct-standalone_0.4.0+stock4.14.exp252.panel12_all.deb
    systemctl enable --now qsm-pve-direct-terminal qsm-pve-direct-signal

For the clipboard, unpack `qsm-desktop-agent-macos.tar.gz` in macOS and run in that folder:

    sudo install -d /usr/local/bin
    sudo install -m 755 qsm-desktop-agent /usr/local/bin/
    mkdir -p ~/Library/LaunchAgents
    cp org.qsm.desktop-agent.plist ~/Library/LaunchAgents/
    launchctl bootstrap gui/$(id -u) ~/Library/LaunchAgents/org.qsm.desktop-agent.plist

and add its channel to the VM's `args`, on a free slot:

    -chardev socket,id=qsm-direct-agent,path=/run/qsm-pve-direct/VMID/qsm-agent.sock,server=on,wait=off
    -device virtio-serial-pci,id=qsm-direct-serial,bus=pcie.0,addr=0x6
    -device virtserialport,chardev=qsm-direct-agent,name=org.qsm.direct.agent

The packages alone change nothing in a VM. Add the devices you want, for example the battery, Wi-Fi and Bluetooth of VM 100:

    v-aux-host-setup enable battery
    qdevctl add 100 bat0 --plugin v-aux --args backend=battery --no-display
    v-airport-card-setup wlan0 --persist
    qdevctl add 100 wifi0 --plugin v-airport --args backend=nl80211,ifname=wlan0 --no-display
    qdevctl add 100 bt0 --plugin v-airport --args backend=hci,hci=0 --no-display

The Wi-Fi card and the Bluetooth controller then belong to the VM: the host cannot use them at the same time.

HostUSB: run `v-aux-host-setup enable usb --vm 100` on the host, give the VM a virtio-serial controller
(`-device virtio-serial-pci,id=vaux-serial` in its `args`, if it has none), start the VM again, then unpack
`HostUSB.tar.gz` in macOS and run `sudo ./install.sh install`.

**Camera.** A laptop camera that is a USB 2 device works in macOS when you move it into the VM with HostUSB; this needs
v-aux 0.1.3 or later. The VM must have an EHCI controller, which Proxmox's q35 VMs have. While macOS has the camera, the host cannot
use it.

A camera that is not a USB device, as in Snapdragon X laptops, needs the package osxpve-cam: [CAMERA.md](CAMERA.md). It
works on the ASUS Zenbook A16. **arm64 hosts need the patched vhci-hcd module first**, or the host can crash; the page says
how to build it. Other laptops have not been tried.

GPU status has a part on the host and an app in macOS. On the host, unpack `uniq-vgpu-gpumon-host.tar.gz` and run in that
folder, with your VM's number instead of 100:

    install -D -m 755 uniq-vgpu-gpumon /usr/lib/qdev-host/pve/uniq-vgpu-gpumon
    install -D -m 644 gpumon.conf /etc/uniq-vgpu/gpumon.conf
    install -m 644 uniq-vgpu-gpumon.service /etc/systemd/system/
    sed -i 's/^VMS=.*/VMS=100/' /etc/uniq-vgpu/gpumon.conf
    systemctl daemon-reload
    systemctl enable --now uniq-vgpu-gpumon

It needs a virtio-serial controller in the VM too. The one for HostUSB or the clipboard will do, or
`-device virtio-serial-pci,id=uvgpu-serial` in `args`. In macOS, unpack `uniq-vgpu-gpumon.tar.gz` and run
`sudo ./install.sh install`; "GPU" with the load then appears in the menu bar. `sudo ./install.sh remove` takes it away.

Copy two things from the host into macOS:

- `/usr/share/v-aux/guest/v-aux-guest.tar.gz`: unpack it, everything is inside.
- `/usr/share/v-airport/guest/install.sh`: put it in one folder with the unpacked `vAirport.kext`, `VAPBluetooth.kext` and
  `vapbtctl` for your Mac version. `vapbtctl` is in the VAPBluetooth archive; Bluetooth may stay off without it.

In each folder, look at the plan first, then install:

    sudo ./install.sh --dry-run install
    sudo ./install.sh install

The installers put the kexts into the bootloader's configuration and keep a backup; `sudo ./install.sh restore` undoes
it. Make your own copy of the EFI partition first. Restart macOS afterwards.

macOS 26.7.3 needs OpenCore 1.0.8 for the v-aux kexts; OpenCore 1.0.0 does not load the trackpad driver.

## Known problems

- **macOS sometimes does not power off.** Seen twice in five shutdowns on one x86-64 laptop on 31 December 2026, with
  a development build of qdev-host 0.6.10, Uni-Q vGPU and all of these devices attached. Programs had already ended;
  the VM then has to be stopped from Proxmox. The cause is not known.
- v-airport for amd64 has only passed its self-test since 0.1.2, not yet run on a real card. The arm64 package was
  used on one.
- The arm64 build of VAPBluetooth.kext in this release has not been run.
- The fingerprint sensor is for `sudo` and the lock screen. The lock screen was tested only with an emulated sensor.
  It is not Touch ID and does not work with Apple Pay. For the lock screen the login password is typed once after each
  start or login and then kept in memory, never on disk, until logout. `sudo ./install.sh install --no-lock-screen` leaves
  the lock screen out.
- The arm64 package of v-aux 0.1.4 as a whole has only passed its tests under emulation; on a real arm64 machine only
  parts of it were run (see the SD card reader below).
- arm64 guests have no brightness slider.
- The SD card reader works on arm64 too (ASUS Zenbook A16, USB reader 0bda:0329): a real card is recognised when it is
  inserted, mounts by itself and can be read. Writing was checked with one 200 MB file. The real card was tested with
  v-aux 0.1.1 on the host and an earlier build of the macOS driver; the driver in 0.1.4 was tested with the reader without
  a card and with a card image. Not tested: pulling a mounted card, formatting, other cards.
- The camera was tested with one model only (04f2:b7c0, 1920x1080, about 30 frames a second), on an amd64 host with macOS
  26.7.5. USB 3 cameras, other models and arm64 VMs have not been tested with HostUSB.
- osxpve-cam was tested on one laptop only, the ASUS Zenbook A16, as version 1.0.1 with the patched vhci-hcd. Version 1.0.2
  has the same programs; its own build script was run there and builds that module, but the module it built was not loaded.
- GPU status has run on one amd64 host only (RTX 3080, macOS 26.7.3), before this release. It has not been run on arm64, on
  an AMD card, or together with the packages of this release.
- Take a backup of the VM before you try this.

## Licence

Several licences apply: see [THIRD-PARTY.md](THIRD-PARTY.md). Our own closed parts are free to use on your own machines
under [LICENSE-BINARY.txt](LICENSE-BINARY.txt). macOS is Apple's, and its licence is between you and Apple.
