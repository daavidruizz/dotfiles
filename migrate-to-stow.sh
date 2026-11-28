#!/bin/bash
# migrate-to-stow.sh
# move the dotfiles from a flat layout to a stow layout
#
# before:
#   dotfiles/hypr/hyprland.conf
#
# after:
#   dotfiles/hypr/.config/hypr/hyprland.conf
#
# doesn't touch ~/.config or create links, only moves stuff inside ~/dotfiles
#
# usage: bash migrate-to-stow.sh [--dry-run]
#
set -euo pipefail

DOTFILES="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DRY_RUN=false
LOG_FILE="$DOTFILES/migrate-to-stow.log"

[[ "${1:-}" == "--dry-run" ]] && DRY_RUN=true

# -------------------------------------------------------
# Helpers
# -------------------------------------------------------
log() { echo "$1" | tee -a "$LOG_FILE"; }
run() {
  log "  CMD: $*"
  if ! $DRY_RUN; then
    "$@"
  fi
}

log ""
log "════════════════════════════════════════════"
log " migrate-to-stow.sh  $(date '+%Y-%m-%d %H:%M:%S')"
$DRY_RUN && log " MODO: DRY RUN (no se mueve nada)"
log "════════════════════════════════════════════"

# -------------------------------------------------------
# move_to_stow <module> <dest relative to home>
# e.g. move_to_stow "hypr" ".config/hypr"
# -------------------------------------------------------
move_to_stow() {
  local module="$1"        # dir name in dotfiles/
  local dest_rel="$2"      # path relative to $HOME

  local src="$DOTFILES/$module"
  local stow_dest="$DOTFILES/$module/$dest_rel"

  log ""
  log "── $module → $dest_rel"

  if [ ! -d "$src" ]; then
    log "  [SKIP] $src no existe"
    return
  fi

  # create dest
  run mkdir -p "$stow_dest"

  # move everything except the dest and install.sh
  for item in "$src"/*; do
    local name
    name="$(basename "$item")"

    # skip the dest dir, install.sh and .log files
    if [[ "$name" == ".config" || "$name" == ".local" || \
          "$name" == "install.sh" || "$name" == *.log ]]; then
      log "  [SKIP] $name (protegido)"
      continue
    fi

    log "  [MOVE] $name → $dest_rel/$name"
    run mv "$item" "$stow_dest/$name"
  done

  log "  [OK] $module listo"
}

# -------------------------------------------------------
# rofi: .config/rofi and .local/share/rofi/themes in the same package
# -------------------------------------------------------
migrate_rofi() {
  local src="$DOTFILES/rofi"
  local stow_config="$DOTFILES/rofi/.config/rofi"
  local stow_themes="$DOTFILES/rofi/.local/share/rofi/themes"

  log ""
  log "── rofi (multi-destino)"

  run mkdir -p "$stow_config/template"
  run mkdir -p "$stow_themes"

  for f in config.rasi launchpad.rasi rounded-nord-dark.rasi; do
    [ -f "$src/$f" ] && run mv "$src/$f" "$stow_config/$f" && log "  [MOVE] $f → .config/rofi/"
  done
  [ -d "$src/template" ] && run mv "$src/template" "$stow_config/template" && log "  [MOVE] template/ → .config/rofi/template/"

  # copy the themes to .local/share too, rofi looks there
  for f in launchpad.rasi rounded-nord-dark.rasi; do
    if [ -f "$stow_config/$f" ]; then
      run cp "$stow_config/$f" "$stow_themes/$f"
      log "  [COPY] $f → .local/share/rofi/themes/"
    fi
  done

  log "  [OK] rofi listo"
}

# -------------------------------------------------------
# gtk: gtk-2.0, gtk-3.0, gtk-4.0 and nwg-look in one package
# -------------------------------------------------------
migrate_gtk() {
  local src="$DOTFILES/gtk"

  log ""
  log "── gtk (multi-destino)"

  for subdir in gtk-2.0 gtk-3.0 gtk-4.0 nwg-look; do
    if [ -d "$src/$subdir" ]; then
      local stow_dest="$DOTFILES/gtk/.config/$subdir"
      run mkdir -p "$stow_dest"
      run mv "$src/$subdir" "$DOTFILES/gtk/.config/"
      log "  [MOVE] $subdir → .config/$subdir"
    fi
  done

  log "  [OK] gtk listo"
}

# -------------------------------------------------------
# Wallpapers go to ~/wallpapers/ and ~/Pictures/
# -------------------------------------------------------
migrate_wallpapers() {
  local src="$DOTFILES/wallpapers"

  log ""
  log "── wallpapers (no-stow: van a ~ directamente)"
  log "  Los wallpapers NO se gestionan con stow."
  log "  Se copian con install.sh de wallpapers (ya existe)."
  log "  [SKIP] wallpapers — sin cambios"
}

# -------------------------------------------------------
# RUN
# -------------------------------------------------------

move_to_stow "hypr"         ".config/hypr"
move_to_stow "waybar"       ".config/waybar/dev"
move_to_stow "dunst"        ".config/dunst"
move_to_stow "kitty"        ".config/kitty"
move_to_stow "nwg-dock"     ".config/nwg-dock-hyprland"
move_to_stow "wlogout"      ".config/wlogout"
move_to_stow "thunar"       ".config/Thunar"
move_to_stow "easyeffects"  ".config/easyeffects"
move_to_stow "fastfetch"    ".config/fastfetch"
move_to_stow "btop"         ".config/btop"

migrate_rofi
migrate_gtk
migrate_wallpapers

log ""
log "════════════════════════════════════════════"
log " Migración completada."
log " Siguiente paso: bash install.sh"
log " Log guardado en: $LOG_FILE"
log "════════════════════════════════════════════"
log ""
