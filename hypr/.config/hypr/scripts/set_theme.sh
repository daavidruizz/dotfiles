#!/bin/bash
# ─────────────────────────────────────────────────────────────
# set_theme.sh — switch the desktop color theme
#
# A theme is a palette: ~/.config/theme/themes/<name>.conf (bash KEY=value).
# Applying it means:
#   1. fill every template in ~/.config/theme/templates with the palette
#      ({{KEY}} -> value) and write the result to ~/.config/theme/current,
#      which is what every app reads (see ~/.config/theme/README.md)
#   2. set what can't come from a template: btop theme, gsettings, settings.ini
#   3. reload the apps that support it (kitty, waybar, swaync, swayosd, dock)
#
# Usage:
#   set_theme.sh              pick a theme with rofi
#   set_theme.sh <name>       apply theme <name> (file name without .conf)
#   set_theme.sh --list       list available themes
#   set_theme.sh --current    print the active theme
#   set_theme.sh --session    re-apply gsettings of the active theme (autostart)
#   set_theme.sh --init       generate current/ without reloading anything
#                             (install.sh: active theme, or the default one)
# ─────────────────────────────────────────────────────────────

set -euo pipefail

# ── Paths ──
readonly ROOT_DIR="$HOME/.config/theme"
readonly THEMES_DIR="$ROOT_DIR/themes"
readonly TEMPLATES_DIR="$ROOT_DIR/templates"
readonly OUTPUT_DIR="$ROOT_DIR/current"
readonly BTOP_CONF="$HOME/.config/btop/btop.conf"
readonly BTOP_THEMES_DIR="$HOME/.config/btop/themes"
readonly GTK_SETTINGS=("$HOME/.config/gtk-3.0/settings.ini" "$HOME/.config/gtk-4.0/settings.ini")
readonly PREVIEW_DIR="${XDG_CACHE_HOME:-$HOME/.cache}/theme-previews"
readonly DEFAULT_THEME="catppuccin-mocha" # used when no theme was ever applied

# picker look: same rofi theme (glass), bigger icons so the swatches are visible
readonly ROFI_STYLE='element-icon { size: 2.4em; } element { padding: 8px 12px; } element-text { vertical-align: 0.5; }'

# ── Helpers ──
usage() {
    sed -n '/^# Usage:/,/^# ───/p' "$0" | sed '$d; s/^# \{0,1\}//'
}

die() {
    echo "set_theme: $*" >&2
    notify-send -u critical "Theme" "$*" 2>/dev/null || true
    exit 1
}

list_themes() {
    local file
    for file in "$THEMES_DIR"/*.conf; do
        basename "$file" .conf
    done
}

current_theme() {
    cat "$OUTPUT_DIR/THEME" 2>/dev/null || true
}

# Load a palette into this shell: after this, $BG, $ACCENT... hold its values
load_palette() {
    local file="$THEMES_DIR/$1.conf"
    [[ -f $file ]] || die "theme '$1' not found (see --list)"
    # shellcheck source=/dev/null
    source "$file"
}

# ── Rofi picker ──

# Swatch icon for the picker: the theme background with its main colors as dots.
# Runs in a subshell ( ... ) so loading this palette doesn't overwrite the one
# of the theme being applied. Prints the icon path.
make_preview() {
    local out="$PREVIEW_DIR/$1.svg"
    mkdir -p "$PREVIEW_DIR"
    (
        load_palette "$1"
        cat >"$out" <<EOF
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 96 96">
  <rect x="2" y="2" width="92" height="92" rx="20" fill="$BG" stroke="$SEL" stroke-width="3"/>
  <circle cx="26" cy="36" r="11" fill="$ACCENT"/>
  <circle cx="48" cy="36" r="11" fill="$RED"/>
  <circle cx="70" cy="36" r="11" fill="$GREEN"/>
  <circle cx="26" cy="62" r="11" fill="$YELLOW"/>
  <circle cx="48" cy="62" r="11" fill="$CYAN"/>
  <circle cx="70" cy="62" r="11" fill="$FG"/>
</svg>
EOF
    )
    echo "$out"
}

# Display name of a theme (THEME_NAME from its palette), also in a subshell
theme_label() {
    (
        load_palette "$1"
        echo "$THEME_NAME"
    )
}

# rofi menu: one row per theme with its swatch icon, the active one tagged
# and preselected. rofi returns the row index (-format i), mapped back to the
# theme file name.
pick_theme() {
    local current theme label choice i selected=0
    local -a themes
    current=$(current_theme)
    mapfile -t themes < <(list_themes)

    for i in "${!themes[@]}"; do
        [[ ${themes[$i]} == "$current" ]] && selected=$i
    done

    # rofi row format: "text\0icon\x1f/path/to/icon"
    choice=$(
        for theme in "${themes[@]}"; do
            label=$(theme_label "$theme")
            [[ $theme == "$current" ]] && label+="   ·  current"
            printf '%s\0icon\x1f%s\n' "$label" "$(make_preview "$theme")"
        done | rofi -dmenu -i -p "Theme" -show-icons -format i \
            -selected-row "$selected" -theme-str "$ROFI_STYLE"
    ) || return 0 # Esc: nothing chosen

    [[ -n $choice ]] && echo "${themes[$choice]}"
}

# ── Rendering ──

# Fill one template: every {{KEY}} becomes the value of $KEY from the palette.
# Aborts if the template asks for a key the palette doesn't define, so a
# palette missing a color is caught here and not as a broken app later.
render_template() {
    local template=$1 output=$2 content key
    content=$(<"$template")
    for key in $(grep -oE '\{\{[A-Z0-9_]+\}\}' "$template" | sort -u | tr -d '{}' || true); do
        [[ -v $key ]] || die "palette has no $key (needed by templates/${template#"$TEMPLATES_DIR/"})"
        # quoted replacement: a '&' in a value must stay literal
        content=${content//"{{$key}}"/"${!key}"}
    done
    mkdir -p "$(dirname "$output")"
    printf '%s\n' "$content" >"$output"
}

# Render every template into a temp dir, then swap it with current/.
# If anything fails halfway, current/ is left untouched.
render_all() {
    local theme=$1 tmp template
    tmp=$(mktemp -d "$ROOT_DIR/.render.XXXXXX")
    trap 'rm -rf "$tmp"' EXIT

    # templates/kvantum/KvTheme.svg -> <tmp>/kvantum/KvTheme.svg, same layout
    while IFS= read -r -d '' template; do
        render_template "$template" "$tmp/${template#"$TEMPLATES_DIR/"}"
    done < <(find "$TEMPLATES_DIR" -type f -print0)
    echo "$theme" >"$tmp/THEME"

    # the path current/ must stay the same: Kvantum's KvTheme is a symlink to current/kvantum
    rm -rf "$OUTPUT_DIR.old"
    [[ -d $OUTPUT_DIR ]] && mv "$OUTPUT_DIR" "$OUTPUT_DIR.old"
    mv "$tmp" "$OUTPUT_DIR"
    rm -rf "$OUTPUT_DIR.old"
    trap - EXIT
}

# ── Settings that don't come from templates ──

# btop has no include and rewrites btop.conf itself on exit, so the theme name
# can't live there: btop.conf always says "current", and themes/current.theme
# is a link (local, gitignored) to the theme's file. "Default" is built into
# btop and has no file, so that one is written by name.
# --follow-symlinks keeps the stow link instead of replacing it with a copy.
apply_btop() {
    local link="$BTOP_THEMES_DIR/current.theme" name=current file=""
    [[ -f $BTOP_CONF ]] || return 0
    for file in "$BTOP_THEMES_DIR/$BTOP_THEME.theme" "/usr/share/btop/themes/$BTOP_THEME.theme" ""; do
        [[ -f $file ]] && break
    done
    if [[ -n $file ]]; then
        ln -sfn "$file" "$link"
    else
        [[ $BTOP_THEME == Default ]] || echo "set_theme: btop theme '$BTOP_THEME' not found, using Default" >&2
        rm -f "$link"
        name=Default
    fi
    sed -i --follow-symlinks "s|^color_theme = .*|color_theme = \"$name\"|" "$BTOP_CONF"
}

# Dark or light: libadwaita/GTK on Wayland read gsettings, XWayland apps
# (Espressif, CCS) read settings.ini, so both are set.
apply_gtk_variant() {
    local scheme=prefer-dark gtk_theme=adw-gtk3-dark prefer_dark=1
    if [[ $THEME_VARIANT == light ]]; then
        scheme=prefer-light gtk_theme=adw-gtk3 prefer_dark=0
    fi
    gsettings set org.gnome.desktop.interface color-scheme "$scheme"
    gsettings set org.gnome.desktop.interface gtk-theme "$gtk_theme"
    sed -i --follow-symlinks \
        -e "s/^gtk-theme-name=.*/gtk-theme-name=$gtk_theme/" \
        -e "s/^gtk-application-prefer-dark-theme=.*/gtk-application-prefer-dark-theme=$prefer_dark/" \
        "${GTK_SETTINGS[@]}"
}

# ── Live reload ──
# GTK and Qt apps (Thunar, Espressif, CCS, Kvantum apps) only pick the new
# colors up when restarted; rofi, btop and wlogout read them on every launch.

# Restart a daemon that only reads its css at startup, with the exact command
# line it is running with now (so autostart.lua stays the only place with its
# flags). Does nothing if it isn't running.
restart_daemon() {
    local name=$1 pid args tries=20
    pid=$(pgrep -o -f "(^|/)${name}( |$)") || return 0
    args=$(ps -o args= -p "$pid") || return 0
    kill "$pid" 2>/dev/null || return 0
    # wait for it to exit (the dock holds a lock file while running)
    while kill -0 "$pid" 2>/dev/null && ((tries-- > 0)); do sleep 0.1; done
    # shellcheck disable=SC2086 # args must split back into the original words
    setsid $args >/dev/null 2>&1 &
}

reload_apps() {
    pkill -USR1 -x kitty || true              # kitty re-reads kitty.conf
    pkill -USR2 -x waybar || true             # waybar reloads style.css
    swaync-client -rs >/dev/null 2>&1 || true # swaync reloads its css
    restart_daemon swayosd-server
    restart_daemon nwg-dock-hyprland
}

apply_theme() {
    local theme=$1
    load_palette "$theme"
    render_all "$theme"
    apply_btop
    apply_gtk_variant
    reload_apps
    notify-send "Theme" "$THEME_NAME applied. Some apps may be restarted." 2>/dev/null || true
    echo "theme applied: $THEME_NAME"
}

# ── Main ──
case "${1:-}" in
-h | --help)
    usage
    ;;
--list)
    list_themes
    ;;
--current)
    current_theme
    ;;
--session)
    theme=$(current_theme)
    [[ -n $theme ]] || die "no active theme (missing $OUTPUT_DIR/THEME)"
    load_palette "$theme"
    apply_gtk_variant
    ;;
--init)
    theme=$(current_theme)
    load_palette "${theme:-$DEFAULT_THEME}"
    render_all "${theme:-$DEFAULT_THEME}"
    apply_btop
    ;;
"")
    theme=$(pick_theme) || exit 0 # rofi closed with Esc
    [[ -n $theme ]] || exit 0
    apply_theme "$theme"
    ;;
*)
    apply_theme "$1"
    ;;
esac
