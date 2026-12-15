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

PS1='\[\e[0;2;38;5;226m\]\$ \[\e[0;1;38;5;154m\]\u \[\e[0;2;38;5;157m\]in \[\e[0;1;38;5;208m\]\W \[\e[0;38;5;43m\]> \[\e[0m\]'
