#!/usr/bin/env bash
# Unit tests for the shared helpers in lib/common.sh and the entry points.
# Needs no root, network or package manager: system tools are replaced by stubs.
#
#   bash tests/test.sh
#
# Arrays are passed to choose_packages by name, which ShellCheck cannot follow.
# shellcheck disable=SC2034
set -uo pipefail

ROOT=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT

# shellcheck source=../lib/common.sh
source "${ROOT}/lib/common.sh"
# The library enables strict mode; the harness must survive failing tests.
set +eE
trap - ERR

PASS=0
FAIL=0

run_test() {
  local name=$1 status
  # Run as a plain statement (not inside `if`): bash ignores `set -e` in any
  # command evaluated as a condition, which would hide every failing assertion
  # except the last one.
  (
    set -Eeuo pipefail
    trap 'printf "    failed at line %s: %s\n" "$LINENO" "$BASH_COMMAND" >&2' ERR
    "$name"
  ) >"${WORK}/out" 2>&1
  status=$?
  if ((status == 0)); then
    printf 'ok    %s\n' "$name"
    PASS=$((PASS + 1))
  else
    printf 'FAIL  %s\n' "$name"
    sed 's/^/      /' "${WORK}/out"
    FAIL=$((FAIL + 1))
  fi
}

# --- assertions ---------------------------------------------------------------
assert_eq() {
  [[ $1 == "$2" ]] || { printf 'expected: %q\nactual:   %q\n' "$2" "$1"; return 1; }
}
assert_contains() {
  [[ $1 == *"$2"* ]] || { printf 'expected output to contain: %s\nactual output:\n%s\n' "$2" "$1"; return 1; }
}
assert_not_contains() {
  [[ $1 != *"$2"* ]] || { printf 'expected output NOT to contain: %s\nactual output:\n%s\n' "$2" "$1"; return 1; }
}
assert_file_has() {
  grep -qF -- "$2" "$1" || { printf 'expected %s to contain: %s\n--- file:\n' "$1" "$2"; cat "$1"; return 1; }
}
assert_file_lacks() {
  if grep -qF -- "$2" "$1"; then printf 'expected %s NOT to contain: %s\n--- file:\n' "$1" "$2"; cat "$1"; return 1; fi
}
# assert_dies CMD... - the command (run in a subshell) must exit non-zero.
assert_dies() {
  if ( "$@" ) >/dev/null 2>&1; then printf 'expected failure but succeeded: %s\n' "$*"; return 1; fi
}

# make_stub NAME BODY - creates an executable stub in $STUBS.
make_stub() {
  mkdir -p "$STUBS"
  printf '#!/bin/sh\n%s\n' "$2" > "${STUBS}/$1"
  chmod +x "${STUBS}/$1"
}
STUBS="${WORK}/stubs"

# --- generic tests (identical in every setup repository) ------------------------
test_confirm_uses_default_without_a_terminal() {
  ASSUME_DEFAULTS=1
  confirm "?" Y
  assert_dies confirm "?" N
  ASSUME_DEFAULTS=0
  confirm "?" Y </dev/null
  assert_dies confirm "?" N </dev/null
}

test_choose_packages_selects_nothing_by_default() {
  ASSUME_DEFAULTS=1
  local -a items=("kate|editor" "ark foo|archiver")
  choose_packages items
  assert_eq "${#CHOSEN[@]}" 0
}

test_choose_packages_splits_multi_package_entries() {
  confirm() { return 0; }
  local -a items=("kate|editor" "ark foo|archiver")
  choose_packages items
  assert_eq "${CHOSEN[*]}" "kate ark foo"
}

test_os_release_reads_values() {
  printf 'ID=debian\nVERSION_ID="13"\n' > "${WORK}/os"
  OS_RELEASE_FILE="${WORK}/os"
  assert_eq "$(os_release ID)" debian
  assert_eq "$(os_release VERSION_ID)" 13
  assert_eq "$(os_release MISSING_KEY)" ""
}

test_backup_file_keeps_the_original() {
  echo data > "${WORK}/f"
  backup_file "${WORK}/f" >/dev/null
  local -a copies=("${WORK}"/f.bak.*)
  assert_eq "${#copies[@]}" 1
  assert_eq "$(cat "${copies[0]}")" data
  assert_eq "$(cat "${WORK}/f")" data
}

test_version_matches_the_changelog() {
  local top
  top=$(grep -m1 -oE '^## \[[0-9]+\.[0-9]+\.[0-9]+\]' "${ROOT}/CHANGELOG.md" | tr -d '#[] ')
  assert_eq "$SETUP_VERSION" "$top"
}

test_install_script_reports_version_and_help() {
  assert_eq "$(bash "${ROOT}/install.sh" --version)" "$SETUP_VERSION"
  assert_contains "$(bash "${ROOT}/install.sh" --help)" "Usage:"
}

test_every_script_parses() {
  local f
  for f in "${ROOT}"/install.sh "${ROOT}"/lib/*.sh "${ROOT}"/scripts/*.sh "${ROOT}"/tests/*.sh; do
    bash -n "$f"
  done
}

test_entry_points_are_executable() {
  local f
  for f in "${ROOT}"/install.sh "${ROOT}"/scripts/*.sh; do
    [[ -x $f ]] || { echo "not executable: $f"; return 1; }
  done
}

# --- Fedora-specific tests ---------------------------------------------------------
test_require_fedora_accepts_fedora_and_rejects_others() {
  printf 'ID=fedora\n' > "${WORK}/os-fedora"
  printf 'ID=debian\n' > "${WORK}/os-debian"
  OS_RELEASE_FILE="${WORK}/os-fedora"
  require_fedora
  OS_RELEASE_FILE="${WORK}/os-debian"
  assert_dies require_fedora
}

test_install_pkgs_skips_packages_missing_from_the_release() {
  make_stub dnf 'case "$1" in repoquery) shift; for a in "$@"; do case "$a" in --quiet) ;; kate) echo "kate-1.0.x86_64";; esac; done;; *) echo "[dnf] $*";; esac'
  local out
  out=$(PATH="${STUBS}:${PATH}" install_pkgs kate no-such-package 2>&1)
  assert_contains "$out" "[dnf] install -y kate"
  assert_contains "$out" "Package not available, skipping: no-such-package"
  assert_not_contains "$out" "install -y kate no-such-package"
}

test_install_pkgs_passes_dnf_options_through() {
  make_stub dnf 'case "$1" in repoquery) echo "kate-1.0.x86_64";; *) echo "[dnf] $*";; esac'
  local out
  out=$(PATH="${STUBS}:${PATH}" install_pkgs --allowerasing kate 2>&1)
  assert_contains "$out" "[dnf] install -y --allowerasing kate"
}

test_remove_installed_never_uses_assume_yes() {
  make_stub dnf 'echo "[dnf] $*"'
  make_stub rpm 'case "$2" in kate) exit 0;; *) exit 1;; esac'
  local out
  out=$(PATH="${STUBS}:${PATH}" remove_installed kate not-installed 2>&1)
  assert_contains "$out" "[dnf] remove kate"
  assert_not_contains "$out" "-y"
  assert_not_contains "$out" "not-installed"
}

test_rpmfusion_urls_use_the_running_release() {
  make_stub dnf 'echo "[dnf] $*"'
  make_stub rpm 'if [ "$1" = "-E" ]; then echo 45; else exit 1; fi'
  local out
  out=$(PATH="${STUBS}:${PATH}" enable_rpmfusion 2>&1)
  assert_contains "$out" "rpmfusion-free-release-45.noarch.rpm"
  assert_contains "$out" "rpmfusion-nonfree-release-45.noarch.rpm"
}

test_rpmfusion_is_not_reinstalled_when_present() {
  make_stub dnf 'echo "[dnf] $*"'
  make_stub rpm 'if [ "$1" = "-E" ]; then echo 45; else exit 0; fi'
  local out
  out=$(PATH="${STUBS}:${PATH}" enable_rpmfusion 2>&1)
  assert_contains "$out" "already enabled"
  assert_not_contains "$out" "[dnf]"
}

test_repo_file_uses_dnf5_syntax_when_dnf5_exists() {
  make_stub dnf 'echo "[dnf] $*"'
  make_stub dnf5 'true'
  local out
  out=$(PATH="${STUBS}:${PATH}" add_repo_from_file "https://example.org/zz-test-repo.repo" 2>&1)
  assert_contains "$out" "config-manager addrepo --from-repofile=https://example.org/zz-test-repo.repo"
}

test_repo_file_falls_back_to_dnf4_syntax() {
  make_stub dnf 'echo "[dnf] $*"'
  local out
  out=$(PATH="${STUBS}:${PATH}" add_repo_from_file "https://example.org/zz-test-repo.repo" 2>&1)
  assert_contains "$out" "config-manager --add-repo https://example.org/zz-test-repo.repo"
}

# --- runner -----------------------------------------------------------------------------
for name in $(declare -F | awk '{print $3}' | grep '^test_' | sort); do
  run_test "$name"
done

printf '\n%d passed, %d failed\n' "$PASS" "$FAIL"
[[ $FAIL -eq 0 ]]
