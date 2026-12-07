#!/usr/bin/env bash
# Codecs and hardware video acceleration via RPM Fusion.
set -Eeuo pipefail
SCRIPT_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
# shellcheck source=../lib/common.sh
source "${SCRIPT_DIR}/../lib/common.sh"

require_root
require_fedora
banner "Multimedia codecs & hardware video acceleration"

enable_rpmfusion

if confirm "Replace ffmpeg-free with the full ffmpeg from RPM Fusion?" Y; then
  if pkg_installed ffmpeg-free; then
    info "Swapping ffmpeg-free for ffmpeg"
    dnf swap -y ffmpeg-free ffmpeg --allowerasing
  else
    install_pkgs --allowerasing ffmpeg
  fi
fi

# Fedora's stock Mesa VA-API/VDPAU drivers ship without patent-encumbered codecs
# (H.264, HEVC, VC-1). On AMD GPUs the 'freeworld' builds restore them.
if confirm "Switch to the 'freeworld' Mesa video drivers? (H.264/HEVC hardware decoding on AMD)" Y; then
  install_pkgs --allowerasing mesa-va-drivers-freeworld
  if pkg_installed mesa-vdpau-drivers; then
    install_pkgs --allowerasing mesa-vdpau-drivers-freeworld
  fi
  if pkg_installed mesa-dri-drivers.i686; then
    install_pkgs --allowerasing mesa-va-drivers-freeworld.i686
  fi
fi

ok "Done. After a reboot, check hardware decoding with: vainfo"
