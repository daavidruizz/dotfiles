#!/bin/bash
# install.sh - sets everything up with stow
#
# usage:
#   bash install.sh                           # everything
#   bash install.sh --only hypr waybar kitty  # just those modules
#   bash install.sh --dry-run                 # dry run
#   bash install.sh --stow-only               # fonts + stow + wallpapers
#   bash install.sh --stow-only --only hypr   # same, one module
#
# log goes to install.log

set -uo pipefail

DOTFILES="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LOG_FILE="$DOTFILES/install.log"
DRY_RUN=false
STOW_ONLY=false
declare -a ONLY_MODULES=()
declare -a FAILED=()
declare -a ALL_MODULES=(theme hypr waybar swaync rofi nwg-dock kitty wlogout hyprshutdown thunar easyeffects fastfetch btop gtk nvim swayosd vim yazi bash qt environment.d bin)

# -------------------------------------------------------
# interactive menu if no args
# -------------------------------------------------------
if [[ $# -eq 0 ]]; then
  echo ""
  echo "╔══════════════════════════════════════════╗"
  echo "║   Hyprland Dotfiles - Instalador         ║"
  echo "╠══════════════════════════════════════════╣"
  echo "║  1) Instalación completa                 ║"
  echo "║  2) Solo stow (fuentes + links + walls)  ║"
  echo "║  3) Stow de un módulo concreto           ║"
  echo "╚══════════════════════════════════════════╝"
  echo ""
  read -rp "Opción [1-3]: " menu_opt

  case "$menu_opt" in
  1) ;;
  2) STOW_ONLY=true ;;
  3)
    echo ""
    echo "Módulos disponibles:"
    echo "  ${ALL_MODULES[*]}"
    echo ""
    read -rp "Módulo: " menu_module
    if [[ -z "$menu_module" ]]; then
      echo "No se especificó módulo. Saliendo."
      exit 1
    fi
    STOW_ONLY=true
    ONLY_MODULES=("$menu_module")
    ;;
  *)
    echo "Opción no válida. Saliendo."
    exit 1
    ;;
  esac
fi

# -------------------------------------------------------
# parse args
# -------------------------------------------------------
while [[ $# -gt 0 ]]; do
  case "$1" in
  --dry-run)
    DRY_RUN=true
    shift
    ;;
  --stow-only)
    STOW_ONLY=true
    shift
    ;;
  --only)
    shift
    while [[ $# -gt 0 && "$1" != --* ]]; do
      ONLY_MODULES+=("$1")
      shift
    done
    ;;
  *)
    echo "Argumento desconocido: $1"
    exit 1
    ;;
  esac
done

# -------------------------------------------------------
# Helpers
# -------------------------------------------------------
log() { echo "$1" | tee -a "$LOG_FILE"; }
ok() { log "  [OK]   $1"; }
fail() {
  log "  [FAIL] $1"
  FAILED+=("$1")
}
skip() { log "  [SKIP] $1"; }
info() { log "  [INFO] $1"; }

# run a command, output to terminal + log, returns the command's exit code
run() {
  log "  CMD: $*"
  $DRY_RUN && return 0
  "$@" 2>&1 | tee -a "$LOG_FILE"
  return "${PIPESTATUS[0]}"
}

# -------------------------------------------------------
# Header
# -------------------------------------------------------
log ""
log "════════════════════════════════════════════════════"
log " Hyprland Dotfiles - Instalador (stow)"
log " $(date '+%Y-%m-%d %H:%M:%S')"
$DRY_RUN && log " MODO: DRY RUN"
$STOW_ONLY && log " MODO: STOW ONLY (sin git pull ni paquetes)"
log "════════════════════════════════════════════════════"

# -------------------------------------------------------
# 0. GIT PULL
# -------------------------------------------------------
if ! $STOW_ONLY; then
  log ""
  log "==> [0/5] Sincronizando dotfiles con git..."
  if run git -C "$DOTFILES" pull --ff-only; then
    ok "git pull"
  else
    log "  [!] git pull falló o hay cambios locales. Continúa con la versión actual."
  fi
else
  log ""
  log "==> [0/5] git pull... OMITIDO (--stow-only)"
fi

# -------------------------------------------------------
# 1. PACMAN PACKAGES
# -------------------------------------------------------
if ! $STOW_ONLY; then
  log ""
  log "==> [1/5] Paquetes pacman..."

  declare -a PACMAN_PKGS=(
    hyprland hypridle hyprlock hyprpaper
    awww
    xdg-desktop-portal-hyprland xdg-desktop-portal-gtk
    waybar swaync
    rofi wofi
    kitty thunar
    easyeffects wireplumber pipewire pipewire-pulse pavucontrol playerctl
    fastfetch btop htop brightnessctl networkmanager network-manager-applet
    bluez bluez-utils
    wl-clipboard cliphist
    polkit-gnome
    grim slurp satty zenity
    firefox qalculate-gtk
    nwg-look nwg-dock-hyprland papirus-icon-theme adwaita-icon-theme
    noto-fonts noto-fonts-emoji
    ttf-font-awesome ttf-fira-sans ttf-roboto ttf-jetbrains-mono-nerd ttf-montserrat
    lm_sensors
    jq curl libnotify
    pacman-contrib
    vim neovim shellcheck
    yazi
    swayosd
    sound-theme-freedesktop
    stow
    qt5ct qt6ct kvantum kvantum-qt5 adw-gtk-theme
    hyprpicker
  )

  if run sudo pacman -S --needed --noconfirm "${PACMAN_PKGS[@]}"; then
    ok "pacman"
  else
    fail "pacman"
    log "  [!] Fallo en pacman, abortando (dependencia crítica)"
    exit 1
  fi
else
  log ""
  log "==> [1/5] Paquetes pacman... OMITIDO (--stow-only)"
fi

# -------------------------------------------------------
# 2. AUR PACKAGES
# -------------------------------------------------------
if ! $STOW_ONLY; then
  log ""
  log "==> [2/5] Paquetes AUR..."

  install_yay() {
    run sudo pacman -S --needed --noconfirm git base-devel || return 1
    run git clone https://aur.archlinux.org/yay.git /tmp/yay-install || return 1
    (cd /tmp/yay-install && run makepkg -si --noconfirm) || return 1
  }

  if ! command -v yay &>/dev/null; then
    info "yay no encontrado, instalando..."
    if install_yay; then
      ok "yay instalado"
    else
      fail "yay bootstrap"
      exit 1
    fi
  fi

  declare -a AUR_PKGS=(
    grimblast-git
    google-chrome
    bibata-cursor-theme
    bluetuith
    mpvpaper
  )

  if run yay -S --needed --noconfirm --answerdiff=None --answerclean=None "${AUR_PKGS[@]}"; then
    ok "AUR"
  else
    fail "AUR"
    log "  [!] Algunos paquetes AUR fallaron. Continúa con el resto..."
  fi
else
  log ""
  log "==> [2/5] Paquetes AUR... OMITIDO (--stow-only)"
fi

# -------------------------------------------------------
# 2b. HYPRLAND PLUGINS (hyprglass, msi)
# -------------------------------------------------------
MACHINE="$(cat /proc/sys/kernel/hostname 2>/dev/null)"
if ! $STOW_ONLY; then
  log ""
  log "==> [2b/5] Plugins de Hyprland (solo archMSI)..."

  HYPRGLASS_URL="https://github.com/hyprnux/hyprglass"

  if [[ "$MACHINE" != "archMSI" ]]; then
    skip "hyprglass (máquina: ${MACHINE:-desconocida}; solo se instala en archMSI)"
  elif ! run sudo pacman -S --needed --noconfirm hyprpm; then
    fail "hyprpm (pacman)"
  elif ! hyprctl version &>/dev/null; then
    # hyprpm needs hyprland running
    info "Hyprland no está en ejecución: hyprpm no puede compilar plugins desde un TTY"
    info "Tras iniciar sesión ejecuta:"
    info "  hyprpm update && hyprpm add $HYPRGLASS_URL && hyprpm enable hyprglass"
    skip "hyprglass (pendiente, ver arriba)"
  else
    if run hyprpm update; then
      ok "hyprpm update"
    else
      fail "hyprpm update"
    fi

    if hyprpm list 2>/dev/null | grep -qi "hyprglass"; then
      ok "hyprglass ya instalado"
    elif printf 'y\n' | run hyprpm add "$HYPRGLASS_URL"; then
      ok "hyprglass (hyprpm add)"
    else
      fail "hyprglass (hyprpm add)"
    fi

    # enable needs sudo, autostart loads it with hyprpm reload -n
    if run hyprpm enable hyprglass; then
      ok "hyprglass habilitado"
    else
      fail "hyprglass (hyprpm enable)"
    fi
  fi
else
  log ""
  log "==> [2b/5] Plugins de Hyprland... OMITIDO (--stow-only)"
fi

# -------------------------------------------------------
# 3. BUNDLED FONTS
# -------------------------------------------------------
log ""
log "==> [3/5] Fuentes bundled..."

FONTS_SRC="$DOTFILES/hypr/.config/hypr/hyprlock/Fonts"
FONTS_DEST="$HOME/.local/share/fonts"

if [ ! -d "$FONTS_SRC" ]; then
  fail "fuentes bundled (ruta no encontrada: $FONTS_SRC)"
else
  run mkdir -p "$FONTS_DEST"
  fonts_ok=true
  for font_dir in "SF Pro Display" "JetBrains"; do
    if [ -d "$FONTS_SRC/$font_dir" ]; then
      run cp -r "$FONTS_SRC/$font_dir/." "$FONTS_DEST/" || fonts_ok=false
    else
      log "  [SKIP] Fuente no encontrada en repo: $font_dir"
    fi
  done
  if $fonts_ok; then
    run fc-cache -fv
    ok "fuentes bundled"
  else
    fail "fuentes bundled (algunos archivos no se copiaron)"
  fi
fi

# -------------------------------------------------------
# 4. STOW
# -------------------------------------------------------
log ""
log "==> [4/5] Creando symlinks con stow..."

if ! command -v stow &>/dev/null; then
  fail "stow no encontrado — instalar con: sudo pacman -S stow"
  exit 1
fi

if [ ${#ONLY_MODULES[@]} -gt 0 ]; then
  declare -a MODULES=("${ONLY_MODULES[@]}")
  info "Modo --only: ${MODULES[*]}"
else
  declare -a MODULES=("${ALL_MODULES[@]}")
fi

stow_module() {
  local module="$1"
  local stow_dir="$DOTFILES/$module"

  if [ ! -d "$stow_dir" ]; then
    skip "$module (directorio no encontrado: $stow_dir)"
    return
  fi

  if [ ! -d "$stow_dir/.config" ] && [ ! -d "$stow_dir/.local" ] &&
    [ -z "$(find "$stow_dir" -maxdepth 1 -name '.*' -not -name '.' | head -1)" ]; then
    fail "$module (no tiene estructura stow válida)"
    return
  fi

  # backup real dirs that stow wants to turn into links
  local bak_ts
  bak_ts="$(date +%Y%m%d_%H%M%S)"
  for base in .config .local/share .local/bin; do
    local pkg_base="$stow_dir/$base"
    [ -d "$pkg_base" ] || continue
    for pkg_subdir in "$pkg_base"/*/; do
      [ -d "$pkg_subdir" ] || continue
      local rel_subdir="${pkg_subdir#"$stow_dir/"}"
      rel_subdir="${rel_subdir%/}"
      local target_dir="$HOME/$rel_subdir"
      # applications/ is shared with every program that installs a launcher:
      # keep it a real dir so stow links only our .desktop files into it
      # (folded, the other launchers would end up inside the repo)
      if [ "$rel_subdir" = ".local/share/applications" ]; then
        if [ -L "$target_dir" ]; then
          log "  [UNFOLD] $target_dir (enlace de carpeta → carpeta real)"
          if ! $DRY_RUN; then
            rm "$target_dir"
            mkdir -p "$target_dir"
            local f
            for f in "$pkg_subdir"*; do
              [ -e "$f" ] || continue
              git -C "$DOTFILES" ls-files --error-unmatch "$f" &>/dev/null ||
                mv "$f" "$target_dir/"
            done
          fi
        else
          $DRY_RUN || mkdir -p "$target_dir"
        fi
        continue
      fi
      if [ -L "$target_dir" ] && [ ! -e "$target_dir" ]; then
        log "  [RM-BROKEN] $target_dir (symlink roto)"
        $DRY_RUN || rm "$target_dir"
      fi
      if [ -d "$target_dir" ] && [ ! -L "$target_dir" ]; then
        log "  [BAK] $target_dir → ${target_dir}.bak.$bak_ts"
        $DRY_RUN || mv "$target_dir" "${target_dir}.bak.$bak_ts"
      fi
    done
  done

  # remove files/links that collide with stow
  log "  Resolviendo conflictos para $module..."
  while IFS= read -r -d '' pkg_file; do
    local rel="${pkg_file#"$stow_dir/"}"
    local target="$HOME/$rel"
    if [ -f "$target" ] && [ ! -L "$target" ]; then
      local real_path
      real_path="$(realpath "$target" 2>/dev/null || true)"
      if [[ "$real_path" == "$DOTFILES"* ]]; then
        log "  [SKIP] $target (resuelve a dotfile vía symlink de dir)"
        continue
      fi
      log "  [RM-FILE] $target"
      $DRY_RUN || rm -f "$target"
    elif [ -L "$target" ]; then
      local real_link
      real_link="$(realpath "$target" 2>/dev/null || true)"
      if [[ "$real_link" != "$DOTFILES"* ]]; then
        log "  [RM-LINK] $target (apuntaba a: $(readlink "$target"))"
        $DRY_RUN || rm -f "$target"
      fi
    fi
  done < <(find "$stow_dir" -type f -print0)

  local -a stow_flags=(--dir="$DOTFILES" --target="$HOME" --verbose=2)
  $DRY_RUN && stow_flags+=(--simulate)

  if run stow "${stow_flags[@]}" --restow "$module"; then
    ok "$module"
  else
    fail "$module"
  fi
}

for module in "${MODULES[@]}"; do
  stow_module "$module"
done

# swaync: config.json links to config_msi/config_legion, not in git.
# swaync always reads config.json, dbus starts it without args
link_swaync_config() {
  local machine variant dir="$DOTFILES/swaync/.config/swaync"
  machine="$(cat /proc/sys/kernel/hostname 2>/dev/null)"
  case "$machine" in
  archLEGION) variant="legion" ;;
  *) variant="msi" ;; # msi or unknown, same as hyprland.lua
  esac
  [ -d "$dir" ] || return 0
  if run ln -sfn "config_${variant}.json" "$dir/config.json"; then
    ok "swaync/config.json → config_${variant}.json"
  else
    fail "swaync/config.json (enlace a config_${variant}.json)"
  fi
}

for module in "${MODULES[@]}"; do
  [[ "$module" == "swaync" ]] && link_swaync_config
done

# theme: current/ (what the apps read) is generated, not in git, so each
# machine keeps its own theme. Regenerate it: keeps the theme chosen on this
# machine (catppuccin-mocha on a fresh install) and picks up template changes.
init_theme() {
  if run "$DOTFILES/hypr/.config/hypr/scripts/set_theme.sh" --init; then
    ok "theme/current ($(cat "$HOME/.config/theme/current/THEME" 2>/dev/null))"
  else
    fail "theme/current (set_theme.sh --init)"
  fi
}

for module in "${MODULES[@]}"; do
  [[ "$module" == "theme" ]] && init_theme
done

# -------------------------------------------------------
# 5. WALLPAPERS (copied, not stowed)
# -------------------------------------------------------
log ""
log "==> [5/5] Wallpapers..."

WALL_SRC="$DOTFILES/wallpapers"

copy_wallpapers() {
  local src="$1"
  local dest="$2"
  local label="$3"

  if [ ! -d "$src" ]; then
    fail "$label (no encontrado: $src)"
    return 1
  fi
  run mkdir -p "$dest"
  if run cp -r "$src/." "$dest/"; then
    ok "$label"
  else
    fail "$label (error al copiar)"
  fi
}

copy_wallpapers "$WALL_SRC/default" "$HOME/wallpapers/random" "wallpapers/random"
copy_wallpapers "$WALL_SRC/Pictures/wallpapers" "$HOME/Pictures/wallpapers" "Pictures/wallpapers"

for img in profle.jpg default-no-music.jpg; do
  if [ -f "$WALL_SRC/Pictures/$img" ]; then
    if run cp "$WALL_SRC/Pictures/$img" "$HOME/Pictures/$img"; then
      ok "Pictures/$img"
    else
      fail "Pictures/$img (error al copiar)"
    fi
  else
    fail "Pictures/$img (no encontrado en repo)"
  fi
done

run mkdir -p "$HOME/Pictures/Screenshots"
ok "Pictures/Screenshots/"

# -------------------------------------------------------
# ICON SYMLINKS, qt wants adwaita in ~/.local
# -------------------------------------------------------
log ""
log "==> Symlink iconos Adwaita para Qt..."

ADWAITA_SRC="/usr/share/icons/Adwaita"
ADWAITA_DST="$HOME/.local/share/icons/Adwaita"

if [ ! -d "$ADWAITA_SRC" ]; then
  fail "Adwaita icons (no encontrado en $ADWAITA_SRC — instalar adwaita-icon-theme)"
elif [ -L "$ADWAITA_DST" ]; then
  ok "symlink Adwaita ya existe ($ADWAITA_DST)"
else
  run mkdir -p "$HOME/.local/share/icons"
  if run ln -sf "$ADWAITA_SRC" "$ADWAITA_DST"; then
    ok "symlink Adwaita → $ADWAITA_DST"
  else
    fail "symlink Adwaita"
  fi
fi

# -------------------------------------------------------
# FONTS
# -------------------------------------------------------
log ""
log "==> FONTS..."
FONTS_SRC="$DOTFILES/fonts"
FONTS_DST="$HOME/.local/share/fonts"
cp -p "$FONTS_SRC"/* "$FONTS_DST"

# -------------------------------------------------------
# SUMMARY
# -------------------------------------------------------
log ""
log "════════════════════════════════════════════════════"
log " RESUMEN  $(date '+%Y-%m-%d %H:%M:%S')"
log "════════════════════════════════════════════════════"

if [ ${#FAILED[@]} -eq 0 ]; then
  log " Todo OK. Sin errores."
else
  log " Fallos detectados (${#FAILED[@]}):"
  for f in "${FAILED[@]}"; do
    log "   ✗ $f"
  done
  log ""
  log " Para re-ejecutar un módulo:"
  log "   cd $DOTFILES && stow --restow --verbose=2 <modulo>"
  log ""
  log " Log completo: $LOG_FILE"
fi

$DRY_RUN && log "" && log " [DRY RUN] Nada fue modificado."

log ""
log " Pasos manuales pendientes:"
log "   1. Seleccionar máquina en ~/.config/hypr/hyprland.conf"
log "      → comentar/descomentar source conf.d/monitors_msi|legion y workspaces_msi|legion"
log "   2. Hacer lo mismo en ~/.config/waybar/config"
log "      → cambiar modules/workspaces_msi.json ↔ workspaces_legion.json en el include"
log "   3. sudo sensors-detect           (temperaturas CPU en waybar)"
log "   4. sudo systemctl enable --now NetworkManager"
log "   5. Bluetooth: AutoEnable=true en /etc/bluetooth/main.conf (ver PACKAGES.md)"
log "   6. Reiniciar sesión o ejecutar: Hyprland"
log ""
