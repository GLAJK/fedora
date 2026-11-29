#!/usr/bin/env bash
# The arrays below are read by name (nameref) in choose_packages, which ShellCheck cannot see.
# shellcheck disable=SC2034
# Minimal KDE Plasma desktop with optional debloating.
set -Eeuo pipefail
SCRIPT_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
# shellcheck source=../lib/common.sh
source "${SCRIPT_DIR}/../lib/common.sh"

require_root
require_fedora
banner "KDE Plasma (minimal)"

# Everything a usable desktop needs, listed explicitly so the result is the
# same whether or not weak dependencies are installed.
PACKAGES=(
  plasma-desktop
  konsole
  dolphin
  dolphin-plugins
  kscreen
  kinfocenter
  kde-gtk-config
  kwalletmanager
  plasma-nm
  plasma-pa
  plasma-firewall
  powerdevil
  xdg-desktop-portal-kde
)

# Newer Fedora releases use Plasma Login Manager; older ones use SDDM.
if pkg_available plasma-login-manager; then
  DM_PACKAGE=plasma-login-manager
  DM_UNIT=plasmalogin.service
else
  warn "Plasma Login Manager is not available on this release - using SDDM."
  DM_PACKAGE=sddm
  DM_UNIT=sddm.service
fi
PACKAGES+=("$DM_PACKAGE")

dnf_opts=()
if confirm "Skip weak dependencies for a leaner install? (you can add pieces back later)" N; then
  dnf_opts+=(--setopt=install_weak_deps=False)
fi

install_pkgs "${dnf_opts[@]}" "${PACKAGES[@]}"

REMOVABLE=(
  "plasma-discover|Discover software centre (leaves dnf as your only package manager)"
  "khelpcenter|KDE help browser"
  "plasma-welcome|first-run welcome wizard"
  "kdeconnectd|phone integration"
)

info "Optional clean-up (dnf will show exactly what it removes before asking)"
choose_packages REMOVABLE Remove
if ((${#CHOSEN[@]})); then
  remove_installed "${CHOSEN[@]}"
fi

info "Enabling ${DM_UNIT} and graphical boot"
systemctl enable --force "$DM_UNIT"
systemctl set-default graphical.target

ok "KDE installed. Reboot to start Plasma."
