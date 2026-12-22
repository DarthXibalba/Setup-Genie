#!/bin/bash
set -euo pipefail

# =========================
# Helper scripts
# =========================

script_dir="$(dirname "$(realpath "$0")")"
logging_file="$script_dir/../helper-scripts/logging.sh"
dnf_install="$script_dir/../helper-scripts/dnf-install.sh"

if [[ ! -f "$logging_file" ]]; then
    echo "ERROR: logging helper not found at: $logging_file"
    exit 1
fi

# shellcheck source=/dev/null
source "$logging_file"

if [[ ! -x "$dnf_install" ]]; then
    log_error "DNF helper is missing or not executable: $dnf_install"
    exit 1
fi

# =========================
# Preconditions
# =========================

if [[ ! -r /etc/os-release ]]; then
    log_error "Cannot identify the operating system. /etc/os-release is missing."
    exit 1
fi

# shellcheck source=/dev/null
source /etc/os-release
if [[ ${ID:-} != fedora ]]; then
    log_error "This installer supports Fedora only (detected: ${PRETTY_NAME:-unknown})."
    exit 1
fi

for program in sudo dnf rpm; do
    if ! type -aP "$program" >/dev/null; then
        log_error "Required command unavailable: $program"
        exit 1
    fi
done

architecture="$(rpm --eval '%{_arch}')"
case "$architecture" in
    x86_64|aarch64|ppc64le|s390x) ;;
    *) log_error "Unsupported Fedora architecture: $architecture"; exit 1 ;;
esac

# =========================
# Install and verify utilities
# =========================

log_step "Installing Fedora terminal packages..."
if ! "$dnf_install" git git-delta bat ripgrep btop htop tmux procps-ng; then
    log_error "Terminal package installation failed. Check the enabled Fedora repositories."
    exit 1
fi

for program in git delta bat rg btop htop tmux top; do
    if ! type -aP "$program" >/dev/null; then
        log_error "Terminal installation incomplete. $program is unavailable on PATH."
        exit 1
    fi
done
if [[ $(bat --version) != 'bat '* || $(delta --version) != 'delta '* ]]; then
    log_error "The bat or delta command on PATH failed its version check."
    exit 1
fi

# =========================
# Post-install notes
# =========================

log_success "Fedora terminal utilities are available."
log_info "Verify with bat --version, rg --version, delta --version, and tmux -V."

## First run: Open a new Bash terminal after profile setup and run terminalhelp.
## Fedora manages updates to all of these utilities through DNF.
