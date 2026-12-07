#!/usr/bin/env bash
# shellcheck shell=bash
# lib/common.sh - shared helpers for the setup scripts.
# Source this file; do not execute it directly.

[[ -n ${_LIB_COMMON_LOADED:-} ]] && return 0
_LIB_COMMON_LOADED=1

SETUP_VERSION="1.0.0"
export SETUP_VERSION

set -Eeuo pipefail

# --- Output ----------------------------------------------------------------
if [[ -t 1 && -z ${NO_COLOR:-} ]]; then
  C_RESET=$'\e[0m'; C_BOLD=$'\e[1m'; C_RED=$'\e[31m'
  C_GREEN=$'\e[32m'; C_YELLOW=$'\e[33m'; C_BLUE=$'\e[34m'
else
  C_RESET=''; C_BOLD=''; C_RED=''; C_GREEN=''; C_YELLOW=''; C_BLUE=''
fi

info()  { printf '%s==>%s %s\n' "${C_BLUE}${C_BOLD}" "$C_RESET" "$*"; }
ok()    { printf '%s[ok]%s %s\n' "$C_GREEN" "$C_RESET" "$*"; }
warn()  { printf '%s[!!]%s %s\n' "$C_YELLOW" "$C_RESET" "$*" >&2; }
error() { printf '%s[xx]%s %s\n' "$C_RED" "$C_RESET" "$*" >&2; }
die()   { error "$*"; exit 1; }

banner() {
  local title=$1 line
  line=$(printf '%*s' $(( ${#title} + 4 )) '' | tr ' ' '=')
  printf '\n%s\n  %s\n%s\n' "$line" "$title" "$line"
}

trap 'error "Command failed (line ${LINENO}): ${BASH_COMMAND}"' ERR

# --- Environment checks -----------------------------------------------------
require_root() {
  [[ $EUID -eq 0 ]] || die "This step needs root. Run: sudo $0"
}

# os_release KEY -> prints the value from /etc/os-release (empty if unset).
os_release() {
  # shellcheck disable=SC1090,SC1091
  ( . "${OS_RELEASE_FILE:-/etc/os-release}" 2>/dev/null && printf '%s' "${!1:-}" )
}

# --- Interaction ------------------------------------------------------------
# confirm "Question?" [Y|N]  -> exit status 0 for yes.
# With ASSUME_DEFAULTS=1 (or when stdin is not a terminal) the default is used.
confirm() {
  local prompt=$1 default=${2:-N} reply hint
  if [[ $default == [Yy] ]]; then hint='[Y/n]'; else hint='[y/N]'; fi
  if [[ ${ASSUME_DEFAULTS:-0} == 1 || ! -t 0 ]]; then
    reply=$default
  else
    read -r -p "$prompt $hint " reply || reply=$default
    reply=${reply:-$default}
  fi
  [[ $reply =~ ^([yY]|[yY][eE][sS])$ ]]
}

# choose_packages ARRAY_NAME [VERB]
# ARRAY entries look like "pkg1 pkg2|short description". Asks about each one
# and fills the global array CHOSEN with the package names that were accepted.
choose_packages() {
  local -n _items=$1
  local verb=${2:-Install} item pkgs desc
  local -a words
  CHOSEN=()
  for item in "${_items[@]}"; do
    pkgs=${item%%|*}
    desc=${item#*|}
    if confirm "${verb} ${pkgs} - ${desc}?" N; then
      read -ra words <<<"$pkgs"
      CHOSEN+=("${words[@]}")
    fi
  done
}

# --- Files ------------------------------------------------------------------
backup_file() {
  local file=$1 dest
  [[ -e $file ]] || return 0
  dest="${file}.bak.$(date +%Y%m%d-%H%M%S)"
  cp -a -- "$file" "$dest"
  info "Backed up ${file} -> ${dest}"
}

# --- Fedora / dnf -------------------------------------------------------------
require_fedora() {
  local id
  id=$(os_release ID)
  [[ $id == fedora ]] || die "These scripts target Fedora (detected: ${id:-unknown})."
}

have_dnf5() { command -v dnf5 >/dev/null 2>&1; }

pkg_installed() { rpm -q "$1" >/dev/null 2>&1; }

pkg_available() { [[ -n $(dnf repoquery --quiet "$1" 2>/dev/null) ]]; }

# install_pkgs [--dnf-option ...] pkg...
# Installs every requested package that exists in the enabled repositories and
# warns about the rest instead of aborting the whole transaction.
install_pkgs() {
  local -a opts=() want=()
  local pkg
  while [[ ${1:-} == --* ]]; do opts+=("$1"); shift; done
  for pkg in "$@"; do
    if pkg_available "$pkg"; then
      want+=("$pkg")
    else
      warn "Package not available, skipping: ${pkg}"
    fi
  done
  if ((${#want[@]} == 0)); then
    warn "Nothing to install."
    return 0
  fi
  info "Installing: ${want[*]}"
  dnf install -y "${opts[@]}" "${want[@]}"
}

# remove_installed pkg... - removes only installed packages. dnf shows the full
# transaction and asks for confirmation, so dependants are never removed silently.
remove_installed() {
  local -a present=()
  local pkg
  for pkg in "$@"; do
    if pkg_installed "$pkg"; then present+=("$pkg"); fi
  done
  if ((${#present[@]} == 0)); then
    info "None of the selected packages are installed."
    return 0
  fi
  info "Removing: ${present[*]}"
  dnf remove "${present[@]}"
}

# Enables the RPM Fusion free and nonfree repositories (idempotent).
enable_rpmfusion() {
  local ver
  local -a rpms=()
  ver=$(rpm -E %fedora)
  pkg_installed rpmfusion-free-release ||
    rpms+=("https://mirrors.rpmfusion.org/free/fedora/rpmfusion-free-release-${ver}.noarch.rpm")
  pkg_installed rpmfusion-nonfree-release ||
    rpms+=("https://mirrors.rpmfusion.org/nonfree/fedora/rpmfusion-nonfree-release-${ver}.noarch.rpm")
  if ((${#rpms[@]})); then
    info "Enabling RPM Fusion (you may be asked to trust its signing keys)"
    dnf install -y "${rpms[@]}"
  else
    ok "RPM Fusion is already enabled."
  fi
}

# add_repo_from_file URL - adds a .repo file, handling DNF 5 and DNF 4 syntax.
add_repo_from_file() {
  local url=$1
  if [[ -f /etc/yum.repos.d/$(basename "$url") ]]; then
    ok "Repository $(basename "$url") is already configured."
    return 0
  fi
  if have_dnf5; then
    dnf install -y dnf5-plugins
    dnf config-manager addrepo --from-repofile="$url"
  else
    dnf install -y dnf-plugins-core
    dnf config-manager --add-repo "$url"
  fi
}
