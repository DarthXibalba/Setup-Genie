#!/bin/bash
# =============================================================================
# INSTALL POSTMAN
# =============================================================================
# Installs the latest Postman desktop app from the official Linux archive on
# Fedora (x86-64 or ARM64), with a terminal command and application launcher.
# Existing installations in /opt/Postman are reused, without upgrading them.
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

for required_command in sudo dnf; do
    if ! command -v "$required_command" &>/dev/null; then
        log_error "$required_command is required to install Postman."
        exit 1
    fi
done

case "$(uname -m)" in
    x86_64) postman_arch="linux64" ;;
    aarch64 | arm64) postman_arch="linux_arm64" ;;
    *)
        log_error "Unsupported architecture: $(uname -m). Expected x86-64 or ARM64."
        exit 1
        ;;
esac

postman_dir="/opt/Postman"
postman_binary="$postman_dir/Postman"
postman_icon="$postman_dir/app/resources/app/assets/icon.png"
postman_link="/usr/local/bin/postman"
postman_desktop="/usr/local/share/applications/postman.desktop"

# Preserve unrelated commands, including a separately installed Postman CLI.
if [ -e "$postman_link" ] || [ -L "$postman_link" ]; then
    if [ ! -L "$postman_link" ] || [ "$(readlink "$postman_link")" != "$postman_binary" ]; then
        log_error "$postman_link already exists and is not this installer's symlink."
        exit 1
    fi
fi

if [ -d "$postman_desktop" ] || [ -L "$postman_desktop" ]; then
    log_error "$postman_desktop is a directory or symlink; resolve it before installing."
    exit 1
fi

# =========================
# Idempotency guard
# =========================

if [ -e "$postman_dir" ] || [ -L "$postman_dir" ]; then
    if [ ! -f "$postman_binary" ] || [ ! -x "$postman_binary" ] || [ ! -f "$postman_icon" ]; then
        log_error "$postman_dir exists but is missing the executable Postman app or icon. Move it before retrying."
        exit 1
    fi
fi

postman_tmp_dir="$(mktemp -d /tmp/postman.XXXXXX)"
trap 'rm -rf -- "$postman_tmp_dir"' EXIT

# =========================
# Postman installation
# =========================

if [ ! -x "$postman_binary" ]; then
    log_step "Installing Postman prerequisites..."
    "$dnf_install" ca-certificates wget tar gzip openssl gtk3 nss alsa-lib \
        mesa-libgbm libXScrnSaver libxkbcommon

    postman_url="https://dl.pstmn.io/download/latest/${postman_arch}"
    postman_archive="$postman_tmp_dir/postman.tar.gz"

    log_info "Downloading Postman (latest, ${postman_arch})..."
    wget -nv -O "$postman_archive" "$postman_url"

    log_info "Extracting Postman..."
    tar --extract --gzip --file "$postman_archive" --directory "$postman_tmp_dir" --no-same-owner

    if [ ! -f "$postman_tmp_dir/Postman/Postman" ] || \
        [ ! -x "$postman_tmp_dir/Postman/Postman" ] || \
        [ ! -f "$postman_tmp_dir/Postman/app/resources/app/assets/icon.png" ]; then
        log_error "The downloaded archive does not contain the expected Postman app and icon."
        exit 1
    fi

    log_step "Installing Postman in $postman_dir..."
    sudo install -d -m 0755 /opt
    sudo cp -a -- "$postman_tmp_dir/Postman" "$postman_dir"
    sudo chown -R root:root "$postman_dir"
else
    log_info "Postman already installed at $postman_dir. Skipping download."
fi

# =========================
# Command and desktop launcher
# =========================

log_step "Creating the Postman command and desktop launcher..."
sudo install -d -m 0755 /usr/local/bin /usr/local/share/applications
sudo ln -sfnT "$postman_binary" "$postman_link"

cat > "$postman_tmp_dir/postman.desktop" <<EOF
[Desktop Entry]
Name=Postman
Comment=API development and testing
Exec=$postman_binary %U
Icon=$postman_icon
Terminal=false
Type=Application
Categories=Development;
EOF

sudo install -m 0644 "$postman_tmp_dir/postman.desktop" "$postman_desktop"

# =========================
# Verification
# =========================

# Check installed files without starting a GUI during automated setup.
if [ ! -f "$postman_link" ] || [ ! -x "$postman_link" ] || [ ! -f "$postman_desktop" ]; then
    log_error "Postman installation completed, but the command or desktop launcher is missing."
    exit 1
fi

# =========================
# Post-install notes
# =========================

log_success "Postman installed successfully."
log_info "Launch: postman (from a graphical session, without sudo)"
log_info "Or search 'Postman' in your application launcher."
log_info "Verify: readlink -f $postman_link"
log_info "This system-wide installation is root-owned; updates require administrator action."

## =========================
## First-run workflow
## =========================
##
## 1. Launch Postman as your normal desktop user:
##      postman
##
## 2. Sign in if needed and import your collections and environments.
##
## 3. Send a request to verify the app can connect to your API.
