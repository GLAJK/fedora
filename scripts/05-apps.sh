#!/usr/bin/env bash
# The arrays below are read by name (nameref) in choose_packages, which ShellCheck cannot see.
# shellcheck disable=SC2034
# Terminal tools, browser and gaming.
set -Eeuo pipefail
SCRIPT_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
# shellcheck source=../lib/common.sh
source "${SCRIPT_DIR}/../lib/common.sh"

require_root
require_fedora
banner "Apps & CLI utilities"

if confirm "Install base utilities (git, curl, unzip, fontconfig)?" Y; then
  install_pkgs git curl unzip fontconfig
fi

TOOLS=(
  "kitty|GPU-accelerated terminal emulator"
  "eza|modern replacement for ls (used by the shell aliases)"
  "bat|cat with syntax highlighting"
  "fastfetch|system information tool"
  "zram-generator|compressed swap in RAM"
)

choose_packages TOOLS
if ((${#CHOSEN[@]})); then
  install_pkgs "${CHOSEN[@]}"
fi

if confirm "Install the Brave browser? (adds Brave's official repository)" N; then
  add_repo_from_file "https://brave-browser-rpm-release.s3.brave.com/brave-browser.repo"
  if pkg_available brave-origin; then
    install_pkgs brave-origin
  else
    warn "'brave-origin' was not found in Brave's repository - installing 'brave-browser' instead."
    install_pkgs brave-browser
  fi
fi

if confirm "Install Steam? (enables RPM Fusion)" N; then
  enable_rpmfusion
  if have_dnf5; then
    dnf config-manager setopt fedora-cisco-openh264.enabled=1 ||
      warn "Could not enable the Cisco OpenH264 repository."
  fi
  pkg_installed mesa-dri-drivers.i686 ||
    warn "32-bit Mesa is not installed - re-run 01-amd-drivers.sh and accept the i686 option for Steam games."
  install_pkgs steam
fi

ok "Done."
