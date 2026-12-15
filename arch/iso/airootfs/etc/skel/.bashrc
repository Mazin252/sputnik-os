# Sputnik OS shell
[[ $- != *i* ]] && return
HISTSIZE=5000; HISTFILESIZE=20000; HISTCONTROL=ignoreboth; shopt -s histappend checkwinsize globstar
[ -r /usr/share/bash-completion/bash_completion ] && . /usr/share/bash-completion/bash_completion
alias ls='ls --color=auto' ll='ls -lh --color=auto' la='ls -lha --color=auto' grep='grep --color=auto' ip='ip -color=auto'
export EDITOR=${EDITOR:-nano}
# The terminal speaks English: it cannot join Arabic letters or write right to left, so Arabic program messages (pacman,
# for example) came out broken. Programs started elsewhere keep the language chosen in the Control Center.
[ -n "${VTE_VERSION:-}" ] && export LANG=en_US.UTF-8 LANGUAGE=en LC_MESSAGES=en_US.UTF-8
PS1='\[\e[38;5;204m\]★ \[\e[0;1m\]\u\[\e[0;38;5;110m\] \w\[\e[0m\] \$ '
[ -z "${SPUTNIK_GREETED:-}" ] && [ -f ~/.config/sputnik/welcome ] && { export SPUTNIK_GREETED=1; sputnik info --short; }
:
