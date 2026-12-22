# shellcheck shell=bash
[[ $- == *i* ]] || return 0

__setup_genie_capture_status() {
    __setup_genie_status=$?
    return "$__setup_genie_status"
}

__setup_genie_render_prompt() {
    local home="${HOME:-}" dir="${PWD}" info branch= oid color=32
    local -x GIT_NO_LAZY_FETCH=1

    if [[ -n $home ]]; then
        home=${home%/}
        case "$dir" in
            "$HOME"|"$home") dir='~' ;;
            "$home/"*) dir="~${dir#"$home"}" ;;
        esac
    fi

    if type -aP git >/dev/null; then
        # Read only repository and HEAD metadata. An unborn HEAD has no object to verify.
        info=$(command git rev-parse --is-inside-work-tree --symbolic-full-name -q --verify HEAD 2>/dev/null) || :
        case "$info" in
            $'true\nrefs/heads/'*) branch=${info#*$'\nrefs/heads/'} ;;
            $'true\nHEAD')
                if oid=$(command git rev-parse -q --verify HEAD 2>/dev/null); then
                    branch="detached at ${oid:0:12}"
                fi
                ;;
            true)
                branch=$(command git symbolic-ref -q HEAD 2>/dev/null) || branch=
                branch=${branch#refs/heads/}
                ;;
        esac
    fi

    # Expand these as variables after Bash decodes the prompt escapes.
    # Filter terminal control characters even when they are literal path bytes.
    __setup_genie_dir=${dir//[[:cntrl:]]/?}
    __setup_genie_branch=${branch//[[:cntrl:]]/?}
    PS1='\[\e[34m\]${__setup_genie_dir}\[\e[0m\]'
    if [[ -n $branch ]]; then
        PS1+=' \[\e[35m\](${__setup_genie_branch})\[\e[0m\]'
    fi
    [[ $__setup_genie_status == 0 ]] || color=31
    PS1+=' [\u@\H]\n\[\e['"$color"'m\]\$\[\e[0m\] '
}

# Bash 5.1+ supports a PROMPT_COMMAND array. Capture the status before the
# existing hooks, then render after them so they can still do their work.
shopt -s promptvars
if [[ ${PROMPT_COMMAND[0]-} != __setup_genie_capture_status ]]; then
    PROMPT_COMMAND=(__setup_genie_capture_status "${PROMPT_COMMAND[@]}" __setup_genie_render_prompt)
fi
