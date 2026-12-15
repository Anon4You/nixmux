# Default nixmux interactive shell setup.
# Safe to edit; activation only installs this file when ~/.bashrc is missing.

if [[ $- != *i* ]]; then
  return
fi

HISTCONTROL=ignoreboth
HISTSIZE=10000
HISTFILESIZE=20000
shopt -s histappend checkwinsize

# Listings and safety aliases
if command -v ls >/dev/null 2>&1; then
  alias ls='ls --color=auto --group-directories-first'
fi
alias ll='ls -lah'
alias la='ls -A'
alias l='ls -CF'
alias grep='grep --color=auto'
alias diff='diff --color=auto'
alias cp='cp -i'
alias mv='mv -i'
alias rm='rm -i'
alias mkdir='mkdir -pv'
alias df='df -h'
alias du='du -h'
alias free='free -h'

# Navigation shortcuts
alias ..='cd ..'
alias ...='cd ../..'
alias ....='cd ../../..'
alias c='clear'
alias q='exit'

# nixmux shortcuts
alias nix-switch='nixmux switch'
alias nix-build='nixmux build'
alias nix-rollback='nixmux rollback'
alias nix-gens='nixmux generations'
alias nix-gc='nix-collect-garbage -d'

# Environment defaults
export LESSHISTFILE=-
export PAGER="${PAGER:-less}"
export EDITOR="${EDITOR:-vim}"

__nixmux_git_branch() {
  command -v git >/dev/null 2>&1 || return 0
  local branch
  branch=$(git symbolic-ref --short HEAD 2>/dev/null) ||
    branch=$(git rev-parse --short HEAD 2>/dev/null) ||
    return 0
  printf ' (%s)' "$branch"
}

PS1='\[\e[1;35m\]\u\[\e[0m\]@\[\e[1;32m\]nixmux\[\e[0m\]:\[\e[1;36m\]\w\[\e[0m\]\[\e[0;33m\]$(__nixmux_git_branch)\[\e[0m\]\n\[\e[1;32m\]❯\[\e[0m\] '
