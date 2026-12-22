# shellcheck shell=bash
# Setup-Genie managed aliases
alias gitadd='git add'
alias gitapply='git apply'
alias gitapplycheck='git apply --check'
alias gitbranch='git branch'
alias gitcheckout='git checkout'
alias gitcleanupdate='git_clean_update'
alias gitcommit='git commit -m'
alias gitfetch='git fetch'
alias gitfetchoriginprune='git fetch origin -p'
alias gitlog='git log'
alias gitpull='git pull'
alias gitpush='git push'
alias gitstatus='git status'
git_clean_update() {
    git checkout main && git fetch origin --prune && git pull || return
    local branch
    while IFS= read -r branch; do
        [[ "$branch" == main ]] && continue
        git branch -D "$branch" || return
    done < <(git for-each-ref --format='%(refname:short)' refs/heads)
}
# CNCF
alias awscheckloginstatus='aws sts get-caller-identity'
alias ghcheckloginstatus='gh auth status'
# Misc
alias la='ls -lah'
alias makelist="make -qp | awk -F':' '/^[a-zA-Z0-9][^#\/\t=]*:([^=]|\$)/ {split(\$1,A,/ /); for(i in A) print A[i]}' | sort -u"

# Clear the old Setup-Genie alias when upgrading an already open shell.
unalias gitdiff 2>/dev/null || :
gitdiff() {
    if [[ $- == *i* && -t 1 && ${TERM:-dumb} != dumb ]] && type -aP delta >/dev/null; then
        # Git owns the pager and the exit status. Drain the input if the pager
        # closes early so Git can finish writing without getting SIGPIPE.
        DELTA_FEATURES= GIT_PAGER='delta --no-gitconfig --line-numbers; cat >/dev/null' \
            git --paginate diff "$@"
    else
        git diff "$@"
    fi
}

terminalhelp() {
    command cat -- "$HOME/.config/setup-genie/terminal/terminal-help.txt"
}
