#!/bin/bash
set -e

# =========================
# Helper scripts
# =========================

script_dir="$(dirname "$(realpath "$0")")"
logging_file="$script_dir/logging.sh"

if [ ! -f "$logging_file" ]; then
    echo "ERROR: logging helper not found at: $logging_file"
    exit 1
fi

# shellcheck source=/dev/null
source "$logging_file"

# =========================
# Validate args
# =========================

if [ $# -eq 0 ]; then
    log_error "No packages specified."
    log_info  "This script installs whatever packages are specified as command arguments."
    log_info  "Usage: $0 <package_name_or_local_rpm> ..."
    exit 1
fi

# =========================
# Install packages
# =========================

for package_name in "$@"; do
    if [[ "$package_name" == *.rpm ]]; then
        if [ ! -f "$package_name" ] || [ ! -r "$package_name" ]; then
            log_error "Local RPM is missing or unreadable: $package_name"
            exit 1
        fi

        # Querying an RPM file can succeed without the package being installed.
        # Pass local archives directly to DNF, which handles installed versions
        # and dependencies. An absolute path also supports bare RPM filenames.
        package_file="$(realpath -- "$package_name")"
        log_step "Installing local RPM: $package_file..."
        sudo dnf install -y "$package_file"
        log_success "Local RPM installation completed: $package_file"
    elif command -v "$package_name" &>/dev/null || rpm -q "$package_name" &>/dev/null; then
        log_info "$package_name is already installed. Skipping."
    else
        log_step "Installing $package_name..."
        sudo dnf install -y "$package_name"
        log_success "$package_name installed."
    fi
done
