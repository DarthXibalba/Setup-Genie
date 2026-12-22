# shellcheck shell=bash
[[ $- == *i* ]] || return 0

# shellcheck source=/dev/null
source "$HOME/.config/setup-genie/terminal/aliases.sh"
# shellcheck source=/dev/null
source "$HOME/.config/setup-genie/terminal/prompt.sh"
