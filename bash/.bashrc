# ~/.bashrc
# aliases, functions, prompt. no env vars here

[[ $- != *i* ]] && return

# ────────────────────────────────────────────────
# ALIASES
# ────────────────────────────────────────────────

alias ls='ls --color=auto'
alias grep='grep --color=auto'
alias ..='cd ..'
alias ...='cd ../..'
alias spacman='sudo pacman'
alias svi='sudo nvim'
alias vi='nvim'
alias hyprconfig='cd ~/.config/hypr && nvim .'

# ────────────────────────────────────────────────
# ALIASES pacman
# ────────────────────────────────────────────────

alias pacup='sudo pacman -Sy'
alias pacupgr='sudo pacman -Syu'
alias pacin='sudo pacman -S'
alias pacrem='sudo pacman -Rns'
alias pacsearch='pacman -Ss'
alias pacinfo='pacman -Qi'
alias pacclean='sudo pacman -Rns $(pacman -Qdtq)'
alias paclist='pacman -Qe'

# ────────────────────────────────────────────────
# ALIASES yay
# ────────────────────────────────────────────────

alias yayin='yay -S'
#alias yayup='yay -Sua'
#alias yayupgr='yay -Syu'
alias yaysearch='yay -Ss'
alias yayinfo='yay -Si'
alias yaylist='yay -Qm'
alias yayclean='yay -Yc'
alias yayorphans='yay -Rns $(yay -Qdtq)'
alias yaypurge='yay -Scc'
alias yayconf='yay -Pg'
alias yaystats='yay -Ps'

# run aur-audit first and bail if it finds something
_yay_audit_gate() {
    aur-audit
    local rc=$?
    if ((rc == 2)); then
        echo "IOC crítico detectado — abortando."
        return 1
    elif ((rc == 1)); then
        read -rp "Cambios sospechosos. ¿Continuar igualmente? [y/N] " ans
        [[ $ans == [yY] ]] || return 1
    fi
}

yayup() { _yay_audit_gate && yay -Sua "$@"; }   # aur only
yayupgr() { _yay_audit_gate && yay -Syu "$@"; } # full system

# ────────────────────────────────────────────────
# PROMPT
# ────────────────────────────────────────────────

PS1="\n\[\e[1;36m\][\$(pwd)]\[\e[0m\]\n\[\e[1;32m\]\u\[\e[0m\]@\[\e[1;34m\]\h\[\e[0m\]\$ "

# ────────────────────────────────────────────────
# FASTFETCH
# ────────────────────────────────────────────────

if [[ "$TERM" == "xterm-kitty" ]] && [[ -z "$FASTFETCH_RUN" ]]; then
    export FASTFETCH_RUN=1
    fastfetch
fi

# ────────────────────────────────────────────────
# PER MACHINE
# ────────────────────────────────────────────────

_host="${HOSTNAME,,}"
_host="${_host#arch}"
[[ -f ~/.bashrc_$_host ]] && . ~/.bashrc_$_host

# ────────────────────────────────────────────────
# PRIVATE
# ────────────────────────────────────────────────

[[ -f ~/.bashrc_local ]] && . ~/.bashrc_local
