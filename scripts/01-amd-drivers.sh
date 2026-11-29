#!/usr/bin/env bash
# AMD GPU firmware and Mesa (OpenGL, Vulkan, VA-API).
set -Eeuo pipefail
SCRIPT_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
# shellcheck source=../lib/common.sh
source "${SCRIPT_DIR}/../lib/common.sh"

require_root
require_fedora
banner "AMD graphics & firmware"

PACKAGES=(
  mesa-dri-drivers
  mesa-va-drivers
  mesa-vulkan-drivers
  mesa-libEGL
  mesa-libGL
  vulkan-loader
  vulkan-tools
  mesa-demos
  libva-utils
)

# Current Fedora ships split firmware packages; older releases use linux-firmware.
if pkg_available amd-gpu-firmware && pkg_available amd-ucode-firmware; then
  PACKAGES+=(amd-gpu-firmware amd-ucode-firmware)
else
  warn "Split AMD firmware packages not found - using linux-firmware instead."
  PACKAGES+=(linux-firmware)
fi

want_32bit=0
if confirm "Install 32-bit (i686) graphics libraries? (needed for Steam and some Wine setups)" N; then
  want_32bit=1
  PACKAGES+=(
    mesa-dri-drivers.i686
    mesa-vulkan-drivers.i686
    mesa-libEGL.i686
    mesa-libGL.i686
    vulkan-loader.i686
  )
fi

if confirm "Install OpenCL support (mesa-libOpenCL)?" N; then
  PACKAGES+=(mesa-libOpenCL)
  if ((want_32bit)); then
    PACKAGES+=(mesa-libOpenCL.i686)
  fi
fi

if confirm "Install the Xorg amdgpu driver? (only needed for X11 sessions, not Wayland)" N; then
  PACKAGES+=(xorg-x11-drv-amdgpu)
fi

install_pkgs "${PACKAGES[@]}"

ok "AMD setup complete. Run 02-multimedia.sh next for hardware video codecs."
