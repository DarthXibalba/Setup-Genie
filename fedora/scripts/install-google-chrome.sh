#!/bin/bash
# =============================================================================
# INSTALL GOOGLE CHROME
# =============================================================================
# Installs Google's stable x86_64 RPM with DNF dependency resolution, after
# verifying its signature. The Google package configures its update repository.
# =============================================================================
set -euo pipefail

# =========================
# Helper scripts
# =========================

script_dir="$(dirname "$(realpath "$0")")"
dnf_install="$script_dir/../helper-scripts/dnf-install.sh"
logging_file="$script_dir/../helper-scripts/logging.sh"

if [ ! -f "$logging_file" ]; then
    echo "ERROR: logging helper not found at: $logging_file"
    exit 1
fi

# shellcheck source=/dev/null
source "$logging_file"

if [ ! -x "$dnf_install" ]; then
    log_error "DNF install helper is missing or not executable: $dnf_install"
    exit 1
fi

# =========================
# Preconditions
# =========================

if [ ! -r /etc/os-release ]; then
    log_error "Cannot identify the operating system: /etc/os-release is missing."
    exit 1
fi

# shellcheck source=/dev/null
source /etc/os-release

if [ "${ID:-}" != "fedora" ]; then
    log_error "This installer supports Fedora only (detected: ${PRETTY_NAME:-unknown})."
    exit 1
fi

for required_command in sudo dnf rpm; do
    if ! command -v "$required_command" &>/dev/null; then
        log_error "$required_command is required to install Google Chrome."
        exit 1
    fi
done

if [ "$(uname -m)" != "x86_64" ]; then
    log_error "Google Chrome's Linux RPM requires x86_64 (detected: $(uname -m))."
    exit 1
fi

# =========================
# Google Chrome installation
# =========================

if rpm -q google-chrome-stable &>/dev/null; then
    log_info "Google Chrome stable is already installed. Skipping installation."
else
    if command -v google-chrome &>/dev/null || command -v google-chrome-stable &>/dev/null; then
        log_error "A Chrome command exists without the google-chrome-stable RPM. Resolve it before installing."
        exit 1
    fi

    log_step "Installing Google Chrome prerequisites..."
    "$dnf_install" ca-certificates wget

    chrome_tmp_dir="$(mktemp -d /tmp/google-chrome.XXXXXX)"
    trap 'rm -rf -- "$chrome_tmp_dir"' EXIT
    chrome_rpm="$chrome_tmp_dir/google-chrome-stable.rpm"
    chrome_key="$chrome_tmp_dir/google-signing-key.pub"

    log_step "Downloading Google Chrome and Google's signing key..."
    wget -nv -O "$chrome_key" https://dl.google.com/linux/linux_signing_key.pub
    wget -nv -O "$chrome_rpm" https://dl.google.com/linux/direct/google-chrome-stable_current_x86_64.rpm

    log_step "Verifying the Google Chrome RPM signature..."
    sudo rpm --import "$chrome_key"
    # Local RPM installs do not necessarily enable DNF's localpkg_gpgcheck.
    # Require an actual valid signature, not just an unsigned RPM's digests.
    if ! signature_check="$(LC_ALL=C rpm --checksig "$chrome_rpm" 2>&1)" || \
        [[ "$signature_check" != *"signatures OK"* ]]; then
        log_error "Google Chrome signature verification failed: $signature_check"
        log_info "Check Google's RPM signing-key instructions: https://www.google.com/linuxrepositories/"
        exit 1
    fi

    log_step "Installing Google Chrome stable..."
    "$dnf_install" "$chrome_rpm"
fi

# =========================
# Verification
# =========================

hash -r

if ! rpm -q google-chrome-stable &>/dev/null || \
    [ ! -x /usr/bin/google-chrome-stable ] || \
    [ ! -f /usr/share/applications/google-chrome.desktop ]; then
    log_error "Google Chrome's RPM, executable, or desktop launcher is missing. Repair the installation before retrying."
    exit 1
fi

if ! installed_version="$(/usr/bin/google-chrome-stable --version 2>&1)"; then
    log_error "Google Chrome is installed, but its version check failed: $installed_version"
    exit 1
fi

# =========================
# Post-install notes
# =========================

log_success "Google Chrome stable is installed."
log_info "Version: $installed_version"
log_info "Verify:  google-chrome-stable --version"
log_info "Launch:  google-chrome-stable (from a graphical session, without sudo)"
log_info "Google's RPM configures its update repository; check it with: dnf repolist --enabled"
log_info "Once google-chrome is enabled, update with: sudo dnf upgrade google-chrome-stable"

## =========================
## First-run workflow
## =========================
##
## 1. Open Google Chrome from the application launcher as your desktop user.
## 2. Choose your default-browser and sign-in preferences in the app.
## 3. If google-chrome is absent from enabled repositories, enable Google's
##    repository in your desktop software manager before relying on DNF updates.
##    Rerunning this installer reuses the installed RPM; it does not upgrade it.
