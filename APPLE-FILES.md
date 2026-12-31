# Two files from your own macOS

Uni-Q vGPU needs two small files that belong to Apple. We may not distribute them, so you take them from your own macOS
once. The tool `uniq-vgpu-apple-files` does it. It downloads nothing and changes nothing in macOS.

| File | What it is for | Needed on |
|---|---|---|
| `default.metallib` | the shaders that put the picture on the display | amd64 and arm64 |
| `AppleParavirtEFI.rom` | the picture before macOS starts: firmware, OpenCore menu, boot logo | amd64 |

**1. In macOS.** Copy the tool there, open Terminal and run:

    bash uniq-vgpu-apple-files collect

It writes `uniq-vgpu-apple-files.tar` to the Desktop.

**2. On the Proxmox host.** Copy that file there and run as root:

    uniq-vgpu-apple-files install uniq-vgpu-apple-files.tar

If Remote Login is on in macOS, one command on the host does both steps:

    uniq-vgpu-apple-files install USER@MACOS

**3.** Stop the VM and start it again.

`uniq-vgpu-apple-files status` shows whether the files are in place. They are kept in `/var/lib/uniq-vgpu/apple` and stay
there when the package is updated.

If the tool says that a file is not known, your macOS version is newer than the tool. Please open an issue with the macOS
version and the sum it prints. For the ROM you can go on with `--force`.

---

# Два файла из вашей macOS

Uni-Q vGPU нужны два небольших файла, которые принадлежат Apple. Раздавать их нам нельзя, поэтому их нужно один раз взять из
своей macOS. Это делает утилита `uniq-vgpu-apple-files`. Она ничего не скачивает и ничего не меняет в macOS.

| Файл | Зачем нужен | Где нужен |
|---|---|---|
| `default.metallib` | шейдеры, которые выводят картинку на экран | amd64 и arm64 |
| `AppleParavirtEFI.rom` | картинка до запуска macOS: прошивка, меню OpenCore, логотип | amd64 |

**1. В macOS.** Скопируйте туда утилиту, откройте Терминал и выполните:

    bash uniq-vgpu-apple-files collect

На рабочем столе появится `uniq-vgpu-apple-files.tar`.

**2. На хосте Proxmox.** Скопируйте туда этот файл и выполните от root:

    uniq-vgpu-apple-files install uniq-vgpu-apple-files.tar

Если в macOS включён «Удалённый вход», оба шага делает одна команда на хосте:

    uniq-vgpu-apple-files install USER@MACOS

**3.** Остановите VM и запустите её снова.

Команда `uniq-vgpu-apple-files status` покажет, на месте ли файлы. Они лежат в `/var/lib/uniq-vgpu/apple` и сохраняются при
обновлении пакета.

Если утилита пишет, что файл ей неизвестен, значит, ваша macOS новее утилиты. Откройте Issue и укажите версию macOS и
контрольную сумму из сообщения. Для ROM можно продолжить с ключом `--force`.
