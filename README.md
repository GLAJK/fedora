# Fedora KDE Setup

[![lint](https://github.com/GLAJK/fedora/actions/workflows/lint.yml/badge.svg)](https://github.com/GLAJK/fedora/actions/workflows/lint.yml)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)

Interactive scripts that turn a minimal Fedora install into a lean KDE Plasma desktop tuned for AMD hardware. Every optional choice is a prompt, packages missing from your release are skipped with a warning instead of aborting, and every step can be re-run safely.

## Features

- **Minimal by design** - installs the Plasma essentials you actually need, with an option to skip weak dependencies entirely.
- **AMD ready** - GPU firmware, Mesa, Vulkan and VA-API, with optional 32-bit (Steam) and OpenCL support.
- **Hardware video decoding that works** - Fedora's stock Mesa omits H.264/HEVC decoding; the multimedia step switches to RPM Fusion's `freeworld` drivers and the full `ffmpeg`.
- **Release-aware** - uses Plasma Login Manager where it exists and falls back to SDDM otherwise; handles both DNF 5 and DNF 4 syntax.
- **Safe to re-run** - idempotent steps and a clear message when something is unavailable.

## Requirements

- Fedora 45, installed from the **Everything ISO**, choosing *Fedora Custom Operating System* with *Standard* and *Common NetworkManager Submodules* (no desktop environment). Tested on Fedora 45 with an AMD CPU and GPU; other recent releases should work but are untested.
- An AMD CPU and/or GPU.
- A working internet connection.

## Quick start

```bash
sudo dnf install -y git
git clone https://github.com/GLAJK/fedora.git
cd fedora
sudo ./install.sh
sudo reboot
```

`install.sh` runs the steps below in order and asks before each one. To accept every default without questions:

```bash
sudo ./install.sh --defaults
```

## Steps

Each script also works on its own: `sudo ./scripts/<name>.sh`.

| Script | What it does |
| --- | --- |
| `01-amd-drivers.sh` | Installs AMD GPU firmware, Mesa, Vulkan and VA-API tools. Offers 32-bit libraries, OpenCL and the Xorg driver. |
| `02-multimedia.sh` | Enables RPM Fusion, swaps `ffmpeg-free` for `ffmpeg`, and installs the `freeworld` Mesa video drivers for hardware H.264/HEVC decoding. |
| `03-kde-minimal.sh` | Installs Plasma, Konsole, Dolphin and the pieces a usable desktop needs (network, audio, power, firewall, screens) and enables the login manager. Offers to remove Discover, KHelpCenter, Plasma Welcome and KDE Connect. |
| `04-kde-optional-apps.sh` | Optional KDE apps: Ark, Filelight, ISO Image Writer, Kate, Dragon Player, Elisa, Gwenview, Okular, Partition Manager, System Monitor, Spectacle. |
| `05-apps.sh` | Base utilities, optional CLI tools (kitty, eza, bat, fastfetch, zram-generator), the Brave browser and Steam. |
| `06-fonts.sh` | Installs JetBrainsMono Nerd Font for your user. Run it **without** sudo (the installer does this for you). |

## After installing

```bash
vulkaninfo --summary   # Vulkan sees your GPU
vainfo                 # VA-API lists H.264 / HEVC decode profiles
systemctl get-default  # graphical.target
```

Matching shell, terminal and system configuration lives in the [dotfiles](https://github.com/GLAJK/dotfiles) repository.

## Notes

- Adding RPM Fusion or Brave's repository makes `dnf` ask whether to trust their signing keys; review them before accepting.
- Removing packages never uses `-y`: `dnf` shows the full transaction (including dependants) and asks first.
- Prompts use the default answer when no terminal is attached or `--defaults` is passed, so unattended runs never remove software.

## Development

All scripts are linted with [ShellCheck](https://www.shellcheck.net/) in CI:

```bash
shellcheck -x install.sh lib/*.sh scripts/*.sh
```

Shared helpers (logging, prompts, dnf wrappers) live in `lib/common.sh`.

## License

[MIT](LICENSE)
