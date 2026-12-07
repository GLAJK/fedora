# Changelog

All notable changes to this project are documented in this file. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and the project uses
[Semantic Versioning](https://semver.org/).

## [1.0.0] - 2026-12-06

First stable release. Tested on Fedora 45 with an AMD CPU and GPU.

### Added

- `install.sh` runs every step in order and asks before each one; `--defaults` accepts every default and `--version` prints the version.
- AMD support: GPU firmware, Mesa, Vulkan and VA-API, with opt-in 32-bit (i686), OpenCL and Xorg driver packages.
- RPM Fusion setup, the full `ffmpeg`, and the `freeworld` Mesa video drivers for H.264 and HEVC hardware decoding.
- Minimal KDE Plasma install that uses Plasma Login Manager where it exists and falls back to SDDM, with optional removal of Discover, KHelpCenter, Plasma Welcome and KDE Connect.
- DNF 5 and DNF 4 syntax handling when adding third-party repositories.
- Optional KDE applications, CLI tools, the Brave browser and Steam, plus the JetBrainsMono Nerd Font installed for the current user.
- Shared helper library (`lib/common.sh`) with logging, prompts and dnf wrappers that skip packages missing from the release.
- ShellCheck and unit tests in CI, Dependabot for GitHub Actions, a security policy and issue and pull request templates.
