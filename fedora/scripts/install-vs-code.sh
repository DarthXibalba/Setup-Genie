#!/bin/bash
# =============================================================================
# INSTALL VISUAL STUDIO CODE
# =============================================================================
# Installs stable VS Code from Microsoft's official RPM repository on Fedora
# x86_64 or aarch64. Future updates are delivered through DNF.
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

for required_command in sudo dnf rpm cmp; do
    if ! command -v "$required_command" &>/dev/null; then
        log_error "$required_command is required to install Visual Studio Code."
        exit 1
    fi
done

case "$(uname -m)" in
    x86_64 | aarch64) ;;
    *)
        log_error "Unsupported architecture: $(uname -m). Expected x86_64 or aarch64."
        exit 1
        ;;
esac

# =========================
# Visual Studio Code installation
# =========================

if rpm -q code &>/dev/null; then
    log_info "Visual Studio Code is already installed. Skipping installation."
else
    # The DNF helper also skips packages with a matching command on PATH.
    if command -v code &>/dev/null; then
        log_error "A code command exists without the code RPM. Resolve it before installing."
        exit 1
    fi

    vscode_tmp_dir="$(mktemp -d /tmp/vscode.XXXXXX)"
    trap 'rm -rf -- "$vscode_tmp_dir"' EXIT
    repo_file="/etc/yum.repos.d/vscode.repo"

    cat > "$vscode_tmp_dir/vscode.repo" <<'EOF'
[code]
name=Visual Studio Code
baseurl=https://packages.microsoft.com/yumrepos/vscode
enabled=1
autorefresh=1
type=rpm-md
gpgcheck=1
gpgkey=https://packages.microsoft.com/keys/microsoft.asc
EOF

    if [ -L "$repo_file" ] || [ -d "$repo_file" ]; then
        log_error "$repo_file is a symlink or directory; resolve it before installing."
        exit 1
    fi

    if [ -e "$repo_file" ] && ! cmp -s "$vscode_tmp_dir/vscode.repo" "$repo_file"; then
        log_error "$repo_file already contains a different configuration. Review it before retrying; it was not overwritten."
        exit 1
    fi

    log_step "Installing Visual Studio Code repository prerequisites..."
    "$dnf_install" ca-certificates wget

    log_step "Importing Microsoft's package signing key..."
    wget -nv -O "$vscode_tmp_dir/microsoft.asc" https://packages.microsoft.com/keys/microsoft.asc
    sudo rpm --import "$vscode_tmp_dir/microsoft.asc"

    if [ ! -f "$repo_file" ]; then
        log_step "Adding Microsoft's Visual Studio Code repository..."
        sudo install -m 0644 "$vscode_tmp_dir/vscode.repo" "$repo_file"
    else
        log_info "Microsoft's Visual Studio Code repository is already configured."
    fi

    log_step "Refreshing repository metadata and installing Visual Studio Code..."
    sudo dnf --refresh makecache
    "$dnf_install" code
fi

# =========================
# Verification
# =========================

hash -r

# Check the RPM and launcher files without starting Electron or a GUI.
if ! rpm -q code &>/dev/null; then
    log_error "Visual Studio Code's code RPM is not installed."
    exit 1
fi

for executable in /usr/bin/code /usr/share/code/code; do
    if [ ! -x "$executable" ]; then
        log_error "Visual Studio Code executable is missing or not executable: $executable"
        exit 1
    fi
done

# VS Code 1.139 renamed the stable desktop launcher. Accept the current name
# and the legacy name so reruns also support installations predating the rename.
# https://code.visualstudio.com/updates/v1_139#_linux-desktop-launcher-names
if [ ! -f /usr/share/applications/com.microsoft.VSCode.desktop ] && \
    [ ! -f /usr/share/applications/code.desktop ]; then
    log_error "Visual Studio Code's desktop launcher is missing: expected com.microsoft.VSCode.desktop or code.desktop in /usr/share/applications."
    log_info "Inspect the installed package's file list with: rpm -ql code"
    exit 1
fi

# =========================
# Post-install notes
# =========================

log_success "Visual Studio Code is installed."
log_info "Package: $(rpm -q code)"
log_info "Verify:  code --version (as your normal desktop user)"
log_info "Launch:  code . (from a graphical session, without sudo)"
log_info "Updates: sudo dnf upgrade code (with Microsoft's code repository enabled)"
log_info "Reruns reuse the installed RPM and leave existing repository settings unchanged."

## =========================
## First-run workflow
## =========================
##
## 1. Open Visual Studio Code from the application launcher or run: code .
## 2. Sign in and enable Settings Sync if desired.
## 3. Install language extensions; see docs/install-vscode.md for suggestions.
