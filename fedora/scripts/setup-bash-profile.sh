#!/bin/bash
set -euo pipefail

script_dir="$(dirname "$(realpath "$0")")"
logging_file="$script_dir/../helper-scripts/logging.sh"

if [ ! -f "$logging_file" ]; then
    echo "ERROR: logging helper not found at: $logging_file"
    exit 1
fi

# shellcheck source=/dev/null
source "$logging_file"

# =========================
# Deploy shared configuration
# =========================

if (( EUID == 0 )) || [[ ! -d ${HOME:-} || ! -O $HOME ]]; then
    log_error "Run Bash profile setup as the intended user with their own home directory."
    exit 1
fi

repo_dir="$script_dir/../.."
terminal_dir="$HOME/.config/setup-genie/terminal"
install -d -- "$terminal_dir"
install -C -m 0644 -t "$terminal_dir" -- "$repo_dir"/common/terminal/{bashrc,prompt,aliases}.sh
install -C -m 0644 -T -- "$repo_dir/docs/terminal-reference.md" "$terminal_dir/terminal-help.txt"

if [[ ! -e "$HOME/.bashrc" && ! -L "$HOME/.bashrc" ]]; then
    cp -- /etc/skel/.bashrc "$HOME/.bashrc"
fi
if [[ ! -e "$HOME/.bash_profile" && ! -L "$HOME/.bash_profile" &&
      ! -e "$HOME/.bash_login" && ! -e "$HOME/.profile" ]]; then
    cp -- /etc/skel/.bash_profile "$HOME/.bash_profile"
fi

source_line='[[ ! -r "$HOME/.config/setup-genie/terminal/bashrc.sh" ]] || . "$HOME/.config/setup-genie/terminal/bashrc.sh"'

# =========================
# Fedora sources ~/.bashrc.d from its Bash startup file
# =========================

bashrcd_dir="$HOME/.bashrc.d"
bashrcd_file="$bashrcd_dir/setup-genie-aliases.sh"
install -d -- "$bashrcd_dir"
loader_tmp="$(mktemp "$bashrcd_dir/.setup-genie.XXXXXX")"
trap 'rm -f -- "$loader_tmp"' EXIT
printf '# Setup-Genie terminal configuration\n%s\n' "$source_line" > "$loader_tmp"
chmod 0644 "$loader_tmp"

if ! cmp -s -- "$loader_tmp" "$bashrcd_file"; then
    if [[ -f "$bashrcd_file" && ! -e "$terminal_dir/previous-bashrcd-aliases" ]]; then
        cp -p -- "$bashrcd_file" "$terminal_dir/previous-bashrcd-aliases"
    fi
    mv -T -- "$loader_tmp" "$bashrcd_file"
fi

log_success "Setup-Genie terminal setup complete."
log_info "Exit this Bash shell, then open a new terminal and run terminalhelp."
