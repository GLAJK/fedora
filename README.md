<div align="center">

# Fedora KDE Setup

**Turn a minimal Fedora install into a lean KDE Plasma desktop, tuned for AMD hardware.**

Interactive, re-runnable scripts. Packages missing from your release are skipped instead of aborting the run.

[![CI](https://github.com/GLAJK/fedora/actions/workflows/ci.yml/badge.svg)](https://github.com/GLAJK/fedora/actions/workflows/ci.yml)
[![Release](https://img.shields.io/github/v/release/GLAJK/fedora)](https://github.com/GLAJK/fedora/releases)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)
[![Fedora 45](https://img.shields.io/badge/Fedora-45_tested-51A2DA?logo=fedora&logoColor=white)](#requirements)

[Quick start](#quick-start) · [Steps](#steps) · [What it changes](#what-it-changes) · [Troubleshooting](#troubleshooting) · [Changelog](CHANGELOG.md)

</div>

## Features

- **Minimal by design.** Installs the Plasma essentials you actually need, with an option to skip weak dependencies entirely.
- **AMD ready.** GPU firmware, Mesa, Vulkan and VA-API, with optional 32-bit (Steam) and OpenCL support.
- **Hardware video decoding.** Fedora's stock Mesa omits H.264/HEVC decoding; the multimedia step switches to RPM Fusion's `freeworld` drivers and the full `ffmpeg`.
- **Release-aware.** Uses Plasma Login Manager where it exists and falls back to SDDM otherwise; handles both DNF 5 and DNF 4 syntax.
- **Safe to re-run.** Idempotent steps and a clear message when something is unavailable.

## How it works

```mermaid
flowchart LR
    I(["sudo ./install.sh"]) --> A["01 AMD drivers"]
    A --> B["02 Multimedia"]
    B --> C["03 KDE Plasma"]
    C --> D["04 KDE apps"]
    D --> E["05 Apps and tools"]
    E --> F["06 Nerd Font"]
    F --> R(["Reboot"])
```

`install.sh` asks before each step, so you can skip any of them. Every script also runs on its own.

## Requirements

| | |
| --- | --- |
| **Distribution** | Fedora 45 from the **Everything ISO**, choosing *Fedora Custom Operating System* with *Standard* and *Common NetworkManager Submodules* (no desktop environment) |
| **Hardware** | An AMD CPU and/or GPU |
| **Network** | A working internet connection |
| **Tested on** | Fedora 45 with an AMD CPU and GPU. Other recent releases should work but are untested. |

## Quick start

```bash
sudo dnf install -y git
git clone https://github.com/GLAJK/fedora.git
cd fedora
sudo ./install.sh
sudo reboot
```

To accept every default without questions, run `sudo ./install.sh --defaults`. Run `./install.sh --help` for all options.

## Steps

| Script | What it does |
| --- | --- |
| [`01-amd-drivers.sh`](scripts/01-amd-drivers.sh) | Installs AMD GPU firmware, Mesa, Vulkan and VA-API tools. Offers 32-bit libraries, OpenCL and the Xorg driver. |
| [`02-multimedia.sh`](scripts/02-multimedia.sh) | Enables RPM Fusion, swaps `ffmpeg-free` for `ffmpeg`, and installs the `freeworld` Mesa video drivers for hardware H.264/HEVC decoding. |
| [`03-kde-minimal.sh`](scripts/03-kde-minimal.sh) | Installs Plasma, Konsole, Dolphin and the pieces a usable desktop needs (network, audio, power, firewall, screens) and enables the login manager. Offers to remove Discover, KHelpCenter, Plasma Welcome and KDE Connect. |
| [`04-kde-optional-apps.sh`](scripts/04-kde-optional-apps.sh) | Optional KDE apps: Ark, Filelight, ISO Image Writer, Kate, Dragon Player, Elisa, Gwenview, Okular, Partition Manager, System Monitor, Spectacle. |
| [`05-apps.sh`](scripts/05-apps.sh) | Base utilities, optional CLI tools (kitty, eza, bat, fastfetch, zram-generator), the Brave browser and Steam. |
| [`06-fonts.sh`](scripts/06-fonts.sh) | Installs JetBrainsMono Nerd Font for your user. Run it **without** sudo (the installer does this for you). |

## After installing

```bash
vulkaninfo --summary   # Vulkan sees your GPU
vainfo                 # VA-API lists H.264 / HEVC decode profiles
systemctl get-default  # graphical.target
```

Matching shell, terminal and system configuration lives in the [dotfiles](https://github.com/GLAJK/dotfiles) repository.

## What it changes

<details>
<summary><b>System changes, step by step</b></summary>

<br>

| Step | Changes |
| --- | --- |
| 01 | Installs packages. |
| 02 | Installs the RPM Fusion release packages from `mirrors.rpmfusion.org` (`dnf` asks you to trust their signing keys), swaps `ffmpeg-free` for `ffmpeg`, and installs the `freeworld` Mesa video drivers, which replace the stock ones. |
| 03 | Installs packages, removes any you choose (`dnf` shows the full transaction and asks first), then runs `systemctl enable --force` for the login manager and `systemctl set-default graphical.target`. |
| 04 | Installs packages only. |
| 05 | Installs packages. If you opt in, adds Brave's repository file to `/etc/yum.repos.d/`, and for Steam enables RPM Fusion and, on DNF 5, the Cisco OpenH264 repository. |
| 06 | Downloads the latest JetBrainsMono Nerd Font release from GitHub into `~/.local/share/fonts/JetBrainsMonoNerdFont` and runs `fc-cache`. The archive is checked for corruption but not against a checksum. |

</details>

<details>
<summary><b>Reverting</b></summary>

<br>

```bash
# boot to a text console again
sudo systemctl set-default multi-user.target

# remove packages you no longer want
sudo dnf remove <package>

# remove the Nerd Font
rm -r ~/.local/share/fonts/JetBrainsMonoNerdFont && fc-cache -f
```

</details>

## Troubleshooting

| Symptom | Likely cause and fix |
| --- | --- |
| `Package not available, skipping: ...` | The package is not in your release's repositories. This is harmless; install it from another source if you need it. |
| `Plasma Login Manager is not available on this release - using SDDM` | Expected on releases that do not ship Plasma Login Manager. SDDM works the same way. |
| `vainfo` lists no H.264 or HEVC profiles | Run step 02 so the `freeworld` drivers are installed, then reboot. |
| `'brave-origin' was not found ... installing 'brave-browser' instead` | Expected fallback when Brave's repository does not offer `brave-origin`. |
| Icons appear as empty boxes in the terminal | The Nerd Font is missing, or the terminal was not restarted. Run `./scripts/06-fonts.sh` without sudo and restart the terminal. |
| `Permission denied` when running `./install.sh` | The executable bit was lost, for example by downloading a ZIP. Run `chmod +x install.sh scripts/*.sh`. |

Still stuck? [Open an issue](https://github.com/GLAJK/fedora/issues/new/choose) with the terminal output.

## Notes

- Adding RPM Fusion or Brave's repository makes `dnf` ask whether to trust their signing keys; review them before accepting.
- Removing packages never uses `-y`: `dnf` shows the full transaction (including dependants) and asks first.
- Prompts use the default answer when no terminal is attached or `--defaults` is passed, so unattended runs never remove software.

## Development

```bash
shellcheck -S warning -x install.sh lib/*.sh scripts/*.sh tests/*.sh   # lint
bash tests/test.sh                                                     # unit tests, no root needed
```

Shared helpers (logging, prompts, dnf wrappers) live in [`lib/common.sh`](lib/common.sh). CI runs both commands on every push. See [CONTRIBUTING.md](CONTRIBUTING.md) before opening a pull request, and [SECURITY.md](SECURITY.md) to report a vulnerability.

## License

[MIT](LICENSE)
