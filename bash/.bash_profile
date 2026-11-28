# ~/.bash_profile
# login shell, env vars go here so hyprland inherits them

# ────────────────────────────────────────────────
# EXPORTS
# ────────────────────────────────────────────────

export PATH="$HOME/.local/bin:$PATH"

export FILE_MANAGER=thunar
export XDG_FILE_MANAGER=thunar

# locale
if [ -f /etc/locale.conf ]; then
  set -a
  . /etc/locale.conf
  set +a
fi

# ────────────────────────────────────────────────
# EXPORTS per machine
# ────────────────────────────────────────────────

_host="${HOSTNAME,,}"
_host="${_host#arch}"
[[ -f ~/.bash_profile_$_host ]] && . ~/.bash_profile_$_host

# ────────────────────────────────────────────────
# HYPRLAND on TTY1
# ────────────────────────────────────────────────

if [[ -z $DISPLAY && -z $WAYLAND_DISPLAY && $XDG_VTNR == 1 ]]; then
  exec start-hyprland
fi

# other ttys / ssh
[[ -f ~/.bashrc ]] && . ~/.bashrc
