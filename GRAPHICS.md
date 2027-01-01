# Uni-Q vGPU: graphics for the macOS VM

Uni-Q vGPU gives macOS a graphics card with Metal. The computer's own GPU draws, and the host keeps its driver: the GPU
is shared, not passed through. There is no installer yet, so this page lists every step.

Copy the VM's disk or take a snapshot first, and make a copy of its EFI partition.

## What you need

| | amd64 | arm64 |
|---|---|---|
| Host GPU | NVIDIA with NVIDIA's own driver, AMD, or Intel | a GPU with a Vulkan driver in Mesa; used on Adreno (Turnip) |
| macOS | 26.2 (25C56), 26.7.3 (25G342) | see "arm64" below |
| Bootloader | your OpenCore, with Lilu | our build of Ambrosia, in the package |
| qdev-host | 0.6.10 or newer | 0.6.10 or newer |

`sw_vers -buildVersion` shows your macOS build. The macOS part refuses builds it does not know. The shader files of 26.7.3
(25G342) and 26.7.5 (25G450) are accepted, but no picture has been shown with them yet; 26.7.5 has not been started with
this package at all. 26.4.1 (25E253) does not work yet: the host does not know its shader file. If you have that version,
please open an issue with the sum that `uniq-vgpu-apple-files` prints.

In SIP, kext signing and the file system protection must be off.

**What has been run.** Earlier builds of this graphics ran on GeForce RTX 3080 and RTX 4080 Laptop, Radeon RX 6600, and
on a laptop with a Snapdragon X2 Elite (Adreno). The arm64 package of this release was started once on that laptop with
our kernel: macOS 26.6.2 booted and drew through the GPU without errors, but nobody looked at the picture. In a later
start the Metal plug-in was installed in the guest by this package's script, and GravityMark, a program that needs it,
ran for about 80 seconds until we closed it, with no error in the virtual GPU's log and no GPU fault in the host's
kernel log; that guest was our test system, not a clean installation (it still had an OpenGL part from earlier work,
which this package does not contain), and again nobody looked at the picture. Of the amd64 package, the host part was
started once on an RTX 4080 Laptop, with Apple's own driver in macOS: it booted and drew without errors, again with
nobody looking at the picture. Our macOS driver from that package was installed by step 3 below and started once on a
Radeon RX 6600 host, in a macOS 26.2 (25C56) guest that we had prepared before: after a reboot the drivers were loaded,
and the desktop came up and was drawn through the GPU, with no error lines in the host or guest logs. That host was
started by our test launcher with its own LLVM build, not by `qdevctl`. This was a single test, not a guarantee.

## amd64

`VMID` is the number of your VM. Run the host steps as root.

**1. Host packages.** Debian 13 has no LLVM 20, so add the repository of [apt.llvm.org](https://apt.llvm.org) first:

    apt install curl gpg
    curl -fsSL https://apt.llvm.org/llvm-snapshot.gpg.key | gpg --dearmor -o /usr/share/keyrings/apt.llvm.org.gpg
    gpg --show-keys /usr/share/keyrings/apt.llvm.org.gpg

The fingerprint must be `6084F3CF814B57C1CF12EFD515CF4D18AF4F7421`. Then:

    echo 'deb [signed-by=/usr/share/keyrings/apt.llvm.org.gpg] http://apt.llvm.org/trixie/ llvm-toolchain-trixie-20 main' \
        > /etc/apt/sources.list.d/llvm20.list
    apt update

Install what the package needs, and the package:

    apt install zstd libllvm20 libvulkan1 libglfw3 libegl1 libdrm-amdgpu1 libelf1t64 libexpat1 \
        libjemalloc2 libjson-c5 libfdt1 libva2 libva-drm2
    mkdir -p /opt/uniq-vgpu
    tar --zstd -xf uniq-vgpu_1.0.0_amd64.tar.zst -C /opt/uniq-vgpu
    cd /opt/uniq-vgpu/uniq-vgpu_1.0.0_amd64 && sha256sum -c --quiet SHA256SUMS
    cp qdev/plugins/*.so qdev/plugins/*.json /usr/lib/qdev-host/plugins/
    mkdir -p /run/uniq-vgpu /var/lib/qdev-host/uniq-vgpu-cache
    echo 'd /run/uniq-vgpu 0755 root root -' > /etc/tmpfiles.d/uniq-vgpu.conf
    echo 'w /sys/module/udmabuf/parameters/list_limit - - - - 1048576' >> /etc/tmpfiles.d/uniq-vgpu.conf
    systemd-tmpfiles --create /etc/tmpfiles.d/uniq-vgpu.conf

For Intel also `apt install mesa-vulkan-drivers`.

**2. Two files from your macOS.** See [APPLE-FILES.md](APPLE-FILES.md).

**3. macOS part.** Copy `bin/uniq-vgpu-guest-install` and the folders `guest/bundle-uniqvgpu` and `guest/bundle-video` into
macOS, into one folder. Look first, then install:

    sudo bash uniq-vgpu-guest-install bundle-uniqvgpu --dry-run --yes
    sudo bash uniq-vgpu-guest-install bundle-uniqvgpu --no-reboot --yes
    sudo bash uniq-vgpu-guest-install bundle-video --no-reboot --yes

The second bundle is hardware video decoding (H.264 and HEVC). It is optional. The first one also replaces the animated
wallpaper by a still picture; `--no-wallpaper` leaves yours.

**4. OpenCore.** Unpack `guest/esp-kexts/PVGPluginFix.kext.tar` into `EFI/OC/Kexts`. In `config.plist` add it to
`Kernel > Add` right after Lilu, with `MinKernel` 25.0.0 and `MaxKernel` 25.99.99. If you have no Lilu, take the one from
the same folder.

**5. The device.** Shut macOS down. Create `/etc/systemd/system/qdev-host-device@VMID-pvg0.service.d/uniq-vgpu.conf`:

    [Service]
    ExecStart=
    ExecStart=/opt/uniq-vgpu/uniq-vgpu_1.0.0_amd64/qdev/qdev-host $QDEV_ARGS
    Environment=LD_BIND_NOW=1 QMU_GL=1 MIMALLOC_PURGE_DELAY=0
    Environment=LD_LIBRARY_PATH=/opt/uniq-vgpu/uniq-vgpu_1.0.0_amd64/qdev/lib:/opt/uniq-vgpu/uniq-vgpu_1.0.0_amd64/runtime/lib:/opt/uniq-vgpu/uniq-vgpu_1.0.0_amd64/lib:/usr/lib/llvm-20/lib
    Environment=LD_PRELOAD=/opt/uniq-vgpu/uniq-vgpu_1.0.0_amd64/runtime/lib/libmimalloc-2.1.2.so
    LimitNOFILE=1048576

and add the line for your GPU:

| GPU | Line |
|---|---|
| NVIDIA | `Environment=QMU_SHARED_CHUNK_CACHE=1 QMU_SHARED_CHUNK_BUDGET_MIB=MEMORY QMU_A1B_STORAGE_RESIDUAL=1 QMU_A1B_STORAGE_INDEX_U32=1`, where MEMORY is the VM's memory in MiB |
| AMD | `Environment=VK_DRIVER_FILES=/opt/uniq-vgpu/uniq-vgpu_1.0.0_amd64/runtime/amd/radv-icd.json` |
| Intel | `Environment=QMU_GLSRV_PRESENT_WAIT=1 QMU_GL_ZERO_COPY=1` |

Give the VM a control socket for the keyboard and mouse. `qm set --args` replaces the whole line, so put your present
`args` (see `qm config VMID`) in front:

    qm set VMID --args "YOUR PRESENT ARGS -chardev socket,id=uniq-vgpu-qmp,path=/run/uniq-vgpu/VMID-qmp.sock,server=on,wait=off -mon chardev=uniq-vgpu-qmp,mode=control"

Then add the device:

    systemctl daemon-reload
    qdevctl add VMID pvg0 --plugin uniq-vgpu --addr 0x5 --rom /var/lib/uniq-vgpu/apple/pvg-eeee.rom \
        --msg-timeout 60000 --no-display \
        --args "xres=1920,yres=1080,vram_size_mb=256,device-id=0xeee1,vendor-id=0x1b36,fw-vendor-id=0x106b,fw-device-id=0xeeee,spirv_cache_dir=/var/lib/qdev-host/uniq-vgpu-cache" \
        --extra="--qemu-qmp=/run/uniq-vgpu/VMID-qmp.sock"
    qdevctl reboot-policy VMID cold

**6. Where the picture goes.** The command above shows the picture nowhere yet. Choose one:

- **In the browser, with QSM Direct.** Set the VM's display to none and add the console's bus to the device:

      qm set VMID --vga none
      qdevctl set VMID pvg0 --extra="--qemu-qmp=/run/uniq-vgpu/VMID-qmp.sock" \
          --extra="--display-bus=unix:path=/run/qsm-pve-direct/VMID/qemu-display1.bus"

- **On the computer's own screen.** `qdevctl set VMID pvg0 --kms /dev/dri/cardN:CONNECTOR`, for example
  `/dev/dri/card1:eDP-1`. `ls /sys/class/drm` shows the names. The host must not use that screen itself.

Both work together. The change applies at the VM's next start.

**7. Hardware video decoding**, if you installed the second bundle. Create
`/etc/systemd/system/qdev-host-device@VMID-vt0.service.d/uniq-vgpu.conf`:

    [Service]
    ExecStart=
    ExecStart=/opt/uniq-vgpu/uniq-vgpu_1.0.0_amd64/qdev/qdev-host $QDEV_ARGS
    Environment=LD_BIND_NOW=1
    Environment=LD_LIBRARY_PATH=/opt/uniq-vgpu/uniq-vgpu_1.0.0_amd64/runtime/vt/lib:/opt/uniq-vgpu/uniq-vgpu_1.0.0_amd64/qdev/lib

and, with the VM stopped:

    systemctl daemon-reload
    qdevctl add VMID vt0 --plugin apple-videotoolbox --addr 0x7 --no-display --args "backend=auto,render_node=/dev/dri/renderD128"

Use the render node of the GPU that draws. If slot 0x7 is taken, qdevctl says so: take another one.

## arm64

**Read this first.** Our arm64 guests run on one computer, a laptop with a Snapdragon X2 Elite. Its processor cores do not
support the 16 KB memory pages that Apple's kernel needs, so those guests start our own build of Apple's open-source kernel.
**On computers with Snapdragon X processors macOS does not start under KVM without it.** The kernel, its patch and the
instructions are in [KERNEL-ARM64.md](KERNEL-ARM64.md); you need a Mac once to prepare one file. On ARM processors with
16 KB pages Apple's own kernel may start; we have not tried it.

**1. Host.** Unpack the package in `/opt/uniq-vgpu` as above, then run its own host part. It puts the plugin and the
systemd files in place:

    mkdir -p /run/uniq-vgpu
    echo 'd /run/uniq-vgpu 0755 root root -' > /etc/tmpfiles.d/uniq-vgpu.conf
    bash /opt/uniq-vgpu/uniq-vgpu_1.0.0_arm64/bin/uniq-vgpu-arm64-install

Mesa's Vulkan driver must be 26.1 or newer: on Debian 13 it comes from trixie-backports.

**2. One file from your macOS.** See [APPLE-FILES.md](APPLE-FILES.md).

**3. Bootloader.** The graphics driver in macOS is Apple's own. It finds the card through the device tree, which our
build of Ambrosia fills in. On top of it, the package adds our Metal plug-in (step 5) and two small kexts of ours that
the bootloader loads: `UniqVGPUArmGL` tells the plug-in what the host can do, and `UniqVGPUName` makes macOS use the
plug-in after you log in. Two scripts put Ambrosia, the device tree entries and the two kexts on the EFI partition. They
work on a disk image whose first partition is the EFI partition, starting at 1 MiB. Shut the VM down, make a copy of
that image, run both scripts on the copy, in this order, and give the copy to the VM:

    apt install mtools
    cd /opt/uniq-vgpu/uniq-vgpu_1.0.0_arm64/guest
    bash ambrosia-f5/apply-f5-to-esp-copy.sh /path/to/ESP-COPY.raw ambrosia-f5/*.efi
    mkdir -p /tmp/uvg-kexts && for t in bundle-metal-arm64/kext/*.kext.tar; do tar -xf "$t" -C /tmp/uvg-kexts; done
    bash bundle-metal-arm64/esp/apply-uvg-metal-to-esp-copy.sh /path/to/ESP-COPY.raw /tmp/uvg-kexts

The first script writes three `DeviceTree` entries into `EFI/OC/config.plist` and turns off our older test kexts if
they are there. The second one adds one more `DeviceTree` entry and the two kexts, and copies the kexts into
`EFI/OC/Kexts`. Everything else stays. Each script keeps the files it changes, as they were before, in a folder beside
the image (`ESP-COPY.raw.f5-before-TIME`, `ESP-COPY.raw.uvg-metal-before-TIME`). Run them only on a copy. If the old
files cannot be saved completely, a script stops and changes nothing. The first script turns our two kexts off again
each time it runs, so after every run of the first script, run the second one again. If you run only the first script, macOS gets
Apple's plug-in alone, and programs that use Metal's object and mesh stages (GravityMark, for example) stop at their
start.

Our kexts and the plug-in are not signed by Apple, and macOS must be told to load them. Add `amfi_get_out_of_my_way=1`
to `boot-args` in `EFI/OC/config.plist`, on the same copy. **This turns off macOS's check of program signatures for the
whole system, so the system is less protected.** The plug-in has not been tried without it.

OpenGL stays Apple's: this package has no OpenGL part, and OpenGL programs have not been tried with it.

**4. The device.** It must be at slot 0x2, because the device tree names that slot. Give the VM the control socket as in
step 5 for amd64, then:

    qm set VMID --vga none
    qdevctl add VMID gpu0r --plugin uniq-vgpu --addr 0x2 --msg-timeout 60000 --no-display \
        --args "device-id=0xeeee,vendor-id=0x1b36,guest-page-shift=14,irq=intx,xres=1920,yres=1080,display-ppi=110,spirv_cache_dir=/var/lib/qdev-host/uniq-vgpu-cache" \
        --extra="--qemu-qmp=/run/uniq-vgpu/VMID-qmp.sock" \
        --extra="--display-bus=unix:path=/run/qsm-pve-direct/VMID/qemu-display1.bus"

Keep `display-ppi=110`: without it macOS is offered no 1920x1080 mode and the desktop comes up at 1440x1080.

The picture is then in the QSM Direct console. To put it on the computer's own
screen, add `--extra="--kms=/dev/dri/cardN:CONNECTOR"` to the command; plain `--kms` has no effect with the arm64 plugin.

**5. macOS part.** Start the VM and log in. Copy the folder `guest/bundle-metal-arm64` into macOS, for example with
`scp -r`, and in that folder run:

    sudo ./install-uvg-metal.sh

It puts the plug-in `UniqVGPUMetal.bundle` into `/Library/GPUBundles` and a small LaunchDaemon into
`/Library/LaunchDaemons`. The last line should be `METAL PLUG-IN PUBLISHED: UniqVGPUMetal`. Programs started from then
on use the plug-in, and after every later start and login it is chosen again by itself. The WindowServer started at
boot keeps Apple's plug-in. `sudo ./install-uvg-metal.sh --status` shows what is installed and loaded.

## If there is no picture

- `journalctl -u qdev-host-device@VMID-pvg0` (arm64: `VMID-gpu0r`) shows what the graphics process says.
- `uniq-vgpu-apple-files status` shows whether Apple's files are in place.
- To go back on amd64: `qdevctl remove VMID pvg0`, give the VM its old display, and in macOS run
  `sudo bash uniq-vgpu-guest-install --rollback`.
- arm64: in macOS, `sudo ./install-uvg-metal.sh --status`. `log show --last 10m --predicate 'subsystem == "dev.uniqvgpu.metal"'`
  shows whether the plug-in added its calls to a program ("UVG-MA: installed 10 methods") or why not.
- To go back to Apple's plug-in on arm64: `sudo ./install-uvg-metal.sh --uninstall` in macOS, then, with the VM stopped,
  run `apply-f5-to-esp-copy.sh` on the EFI copy again; it turns the two kexts off.
