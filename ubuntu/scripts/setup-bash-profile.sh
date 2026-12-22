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
if [[ ! -e "$HOME/.bash_profile" && ! -e "$HOME/.bash_login" &&
      ! -e "$HOME/.profile" && ! -L "$HOME/.profile" ]]; then
    cp -- /etc/skel/.profile "$HOME/.profile"
fi

source_line='[[ ! -r "$HOME/.config/setup-genie/terminal/bashrc.sh" ]] || . "$HOME/.config/setup-genie/terminal/bashrc.sh"'

# =========================
# Ubuntu sources ~/.bash_aliases from its Bash startup file
# =========================

bash_aliases_file="$HOME/.bash_aliases"
legacy_header='# Setup-Genie managed aliases'
if [[ -f "$bash_aliases_file" ]] &&
    ! grep -Fxq -- "$legacy_header" "$bash_aliases_file" &&
    grep -Fxq -- "$source_line" "$bash_aliases_file"; then
    log_info "The terminal configuration is already sourced from $bash_aliases_file"
else
    aliases_tmp="$(mktemp "$HOME/.bash_aliases.setup-genie.XXXXXX")"
    trap 'rm -f -- "$aliases_tmp"' EXIT

    if [[ -f "$bash_aliases_file" ]]; then
        if grep -Fxq -- "$legacy_header" "$bash_aliases_file"; then
            # The old generated block ended at makelist. Keep lines added by
            # other installers, including the KVM remote-viewer alias.
            if ! awk -v header="$legacy_header" '
                $0 == header { managed = 1; next }
                managed && /^alias makelist=/ { managed = 0; next }
                !managed { print }
                END { if (managed) exit 1 }
            ' "$bash_aliases_file" > "$aliases_tmp"; then
                log_error "Cannot identify the end of the old Setup-Genie aliases in $bash_aliases_file."
                exit 1
            fi
        else
            cat -- "$bash_aliases_file" > "$aliases_tmp"
        fi
        chmod --reference="$bash_aliases_file" "$aliases_tmp"
        if [[ ! -e "$terminal_dir/previous-bash-aliases" ]]; then
            cp -p -- "$bash_aliases_file" "$terminal_dir/previous-bash-aliases"
        fi
    else
        chmod 0644 "$aliases_tmp"
    fi

    if ! grep -Fxq -- "$source_line" "$aliases_tmp"; then
        printf '\n# Setup-Genie terminal configuration\n%s\n' "$source_line" >> "$aliases_tmp"
    fi
    mv -T -- "$aliases_tmp" "$bash_aliases_file"
fi

log_success "Setup-Genie terminal setup complete."
log_info "Exit this Bash shell, then open a new terminal and run terminalhelp."
