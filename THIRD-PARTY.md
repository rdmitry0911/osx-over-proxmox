# Licences, file by file

| File | Licence | Source |
|---|---|---|
| `qdev-host_*.deb`, `qdev-host-pve_*.deb` | GPL-2.0-or-later with the qdev-host plugin exception; a few files under LICENSE-BINARY.txt, listed in the package's `copyright` | https://github.com/rdmitry0911/qdev-host, tag v0.6.10 |
| `uniq-vgpu_*.tar.zst` | LICENSE-BINARY.txt, except the parts listed in `THIRD-PARTY.md` inside the package (among them qdev-host, FFmpeg, Mesa and Ambrosia) | our parts are not published; the others: see that file |
| `xnu-4k-arm64_*.tar.gz` | Apple Public Source License 2.0 (`APPLE_LICENSE` in the archive); it contains libfirehose_kernel from Apple's libdispatch (Apache-2.0); the scripts GPL-2.0-or-later | Apple's source https://github.com/apple-oss-distributions/xnu, tag xnu-12377.101.15; our changes: [kernel-arm64](kernel-arm64) |
| `uniq-vgpu-apple-files` | LICENSE-BINARY.txt | a readable script |
| `qsm-pve-direct_*_arm64.deb`, `qsm-pve-direct-standalone_*.deb`, `qsm-desktop-agent-macos.tar.gz` | GPL-3.0-or-later, with files under AGPL-3.0-or-later | https://github.com/rdmitry0911/qsm-rd, commit 9022173 |
| `pve-ui-overlays_*.deb` | GPL-2.0-or-later | https://github.com/rdmitry0911/pve-ui-overlays, tag v0.1.1 |
| `v-airport_*.deb` | the plugin GPL-3.0-or-later (it is linked with OWL, the Open Wireless Link), the tools and the guest installer GPL-2.0-or-later | https://github.com/rdmitry0911/vAirport, commit 39ab592 |
| `vAirport-*.kext.tgz` | GPL-2.0 (derived from OpenIntelWireless itlwm), with parts under BSD, ISC and Apache-2.0: `LICENSES-vAirport.txt` | the same commit |
| `VAPBluetooth-*.tgz` | LICENSE-BINARY.txt | not published |
| `v-aux_*.deb`, `HostUSB.tar.gz` | LICENSE-BINARY.txt, except VoodooInput below | not published |
| `uniq-vgpu-gpumon.tar.gz`, `uniq-vgpu-gpumon-host.tar.gz` | GPL-2.0-or-later | https://github.com/rdmitry0911/qdev-host, tag v0.6.10: `guest/gpumon`, `pve/uniq-vgpu-gpumon`, `pve/uniq-vgpu-gpumon.service`, `pve/gpumon.conf` |
| `osxpve-cam_*.deb` | LICENSE-BINARY.txt, except the patches to Linux kernel drivers in `/usr/share/osxpve-cam/a16-modules` and `/usr/share/osxpve-cam/kernel`: GPL-2.0-only, by the authors named in each | ours: readable scripts in the package; the patches are source, no kernel module is included |
| `VoodooInput.kext`, inside the v-aux guest kit | GPL-2.0, https://github.com/acidanthera/VoodooInput | complete source beside it in the kit: `VoodooInput-src.tar.gz` |

The full texts are GPL-2.0.txt, GPL-3.0.txt and AGPL-3.0.txt. The packages' own `copyright` and `THIRD-PARTY` files have the details.
There are no files from Apple's macOS here; the arm64 kernel is built from the source Apple publishes. The only bootloader is our build of Ambrosia in the arm64 graphics package.

libvfio-user: the qdev-host plugin v-aux.so is built with the headers of this library; the library itself is part of
qdev-host, not of this package. Its licence:

BSD 3-Clause License

Copyright (c) 2020, Nutanix
All rights reserved.

Redistribution and use in source and binary forms, with or without
modification, are permitted provided that the following conditions are met:

1. Redistributions of source code must retain the above copyright notice, this
   list of conditions and the following disclaimer.

2. Redistributions in binary form must reproduce the above copyright notice,
   this list of conditions and the following disclaimer in the documentation
   and/or other materials provided with the distribution.

3. Neither the name of the copyright holder nor the names of its
   contributors may be used to endorse or promote products derived from
   this software without specific prior written permission.

THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS "AS IS"
AND ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE
IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE ARE
DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT HOLDER OR CONTRIBUTORS BE LIABLE
FOR ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR CONSEQUENTIAL
DAMAGES (INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF SUBSTITUTE GOODS OR
SERVICES; LOSS OF USE, DATA, OR PROFITS; OR BUSINESS INTERRUPTION) HOWEVER
CAUSED AND ON ANY THEORY OF LIABILITY, WHETHER IN CONTRACT, STRICT LIABILITY,
OR TORT (INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE
OF THIS SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.


Linux: the table of key names in v-aux.so (KEY_... and their numbers) is generated from the kernel's user-space header
linux/input-event-codes.h (GPL-2.0-only WITH Linux-syscall-note).

Shared libraries of the system that v-aux.so uses, not included here: GLib/GIO and libpulse (LGPL-2.1-or-later), glibc.
