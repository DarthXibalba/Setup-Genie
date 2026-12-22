#!/bin/bash
set -euo pipefail

# =========================
# Helper scripts
# =========================

script_dir="$(dirname "$(realpath "$0")")"
logging_file="$script_dir/../helper-scripts/logging.sh"
apt_get_install="$script_dir/../helper-scripts/apt-get-install.sh"

if [[ ! -f "$logging_file" ]]; then
    echo "ERROR: logging helper not found at: $logging_file"
    exit 1
fi

# shellcheck source=/dev/null
source "$logging_file"

if [[ ! -x "$apt_get_install" ]]; then
    log_error "APT helper is missing or not executable: $apt_get_install"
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
if [[ ${ID:-} != ubuntu ]]; then
    log_error "This installer supports Ubuntu only (detected: ${PRETTY_NAME:-unknown})."
    exit 1
fi
if (( BASH_VERSINFO[0] < 5 || (BASH_VERSINFO[0] == 5 && BASH_VERSINFO[1] < 1) )); then
    log_error "The terminal configuration requires Bash 5.1 or newer (Ubuntu 22.04 and later)."
    exit 1
fi

for program in sudo apt-get apt-cache dpkg dpkg-query; do
    if ! type -aP "$program" >/dev/null; then
        log_error "Required command unavailable: $program"
        exit 1
    fi
done

architecture="$(dpkg --print-architecture)"
case "$architecture" in
    amd64|arm64|armhf|ppc64el|riscv64|s390x) ;;
    *) log_error "Unsupported Ubuntu architecture: $architecture"; exit 1 ;;
esac

# =========================
# Choose the Delta source
# =========================

packages=(git bat ripgrep btop htop tmux procps)
delta_archive=

if ! type -aP delta >/dev/null; then
    # Refresh empty or stale indexes before deciding the native package is missing.
    delta_policy="$(LC_ALL=C apt-cache policy git-delta)"
    if [[ ! $delta_policy =~ Candidate:[[:blank:]]+[0-9] ]]; then
        log_step "Refreshing APT metadata to check for git-delta..."
        sudo apt-get update -qq
        delta_policy="$(LC_ALL=C apt-cache policy git-delta)"
    fi

    if [[ $delta_policy =~ Candidate:[[:blank:]]+[0-9] ]]; then
        packages+=(git-delta)
    else
        delta_version=0.20.1
        # Digests published with the upstream release assets.
        # https://github.com/dandavison/delta/releases/expanded_assets/0.20.1
        case "$architecture" in
            amd64)
                delta_target=x86_64-unknown-linux-gnu
                delta_sha256=50f08c879f84c81ceb220e476491a7f492d2c9c671e79918cc44badf961a6240
                ;;
            arm64)
                delta_target=aarch64-unknown-linux-gnu
                delta_sha256=da7f4338f593572ff426ae153e0870e2fdc72729416eff551b40cdeb67940db8
                ;;
            armhf)
                delta_target=arm-unknown-linux-gnueabihf
                delta_sha256=e9e746fe1eb4ed49d71ed0122e9a7d78a14976b9b0b6ece9d691c4d9d7ce75f8
                ;;
            *)
                log_error "APT has no git-delta candidate and the upstream fallback does not support $architecture."
                exit 1
                ;;
        esac
        delta_archive="delta-$delta_version-$delta_target"
        packages+=(ca-certificates wget)
    fi
fi

# =========================
# Install distribution packages and the Delta fallback
# =========================

log_step "Installing Ubuntu terminal packages..."
if ! "$apt_get_install" "${packages[@]}"; then
    log_error "Terminal package installation failed. Check APT and the Ubuntu Universe repository."
    exit 1
fi

if [[ -n $delta_archive ]]; then
    delta_destination=/usr/local/bin/delta
    if [[ -e $delta_destination || -L $delta_destination ]]; then
        log_error "Delta fallback conflicts with $delta_destination."
        exit 1
    fi

    for program in wget sha256sum tar; do
        if ! type -aP "$program" >/dev/null; then
            log_error "Required command for the Delta fallback is unavailable: $program"
            exit 1
        fi
    done

    log_step "Installing Delta $delta_version from the upstream release..."
    download_dir="$(mktemp -d)"
    trap 'rm -rf -- "$download_dir"' EXIT
    if ! wget --https-only -nv -O "$download_dir/$delta_archive.tar.gz" \
        "https://github.com/dandavison/delta/releases/download/$delta_version/$delta_archive.tar.gz"; then
        log_error "Delta download failed."
        exit 1
    fi
    if ! (cd "$download_dir" && printf '%s  %s\n' "$delta_sha256" "$delta_archive.tar.gz" | sha256sum --check --status); then
        log_error "Delta archive checksum verification failed."
        exit 1
    fi
    if ! tar -xzf "$download_dir/$delta_archive.tar.gz" -C "$download_dir" -- "$delta_archive/delta"; then
        log_error "Could not extract the Delta executable."
        exit 1
    fi
    if [[ $("$download_dir/$delta_archive/delta" --version) != "delta $delta_version" ]]; then
        log_error "The downloaded Delta binary failed its version check."
        exit 1
    fi
    sudo install -m 0755 -T -- "$download_dir/$delta_archive/delta" "$delta_destination"
fi

# =========================
# Normalize Bat and verify commands
# =========================

if ! type -aP bat >/dev/null; then
    bat_link=/usr/local/bin/bat
    batcat_path="$(type -P batcat)" || batcat_path=
    if [[ ! -x $batcat_path || -e $bat_link || -L $bat_link ]]; then
        log_error "Cannot provide bat. Check batcat and any conflicting entry at $bat_link."
        exit 1
    fi
    if [[ $("$batcat_path" --version) != 'bat '* ]]; then
        log_error "The batcat command on PATH failed its version check."
        exit 1
    fi
    batcat_path="$(realpath -- "$batcat_path")"
    sudo ln -sT -- "$batcat_path" "$bat_link"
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

log_success "Ubuntu terminal utilities are available."
log_info "Verify with bat --version, rg --version, delta --version, and tmux -V."

## First run: Open a new Bash terminal after profile setup and run terminalhelp.
## A Delta fallback in /usr/local/bin is pinned to this installer release.
