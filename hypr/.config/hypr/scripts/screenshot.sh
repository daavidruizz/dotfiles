#!/usr/bin/env bash
# screenshot.sh <screen|output|active|area>
# Captura, guarda + copia y notificacion de edicion

# Comprobamos el modo de captura (primer argumento)
mode="$1"

case "$mode" in screen | output | active | area) ;; *)
    echo "uso: screenshot.sh <screen|output|active|area>" >&2
    exit 1
    ;;
esac

dir="$HOME/Pictures/Screenshots"
file="$dir/$(date +%Y-%m-%d_%H-%M-%S).png"
mkdir -p "$dir"

# Realizamos la captura (si se cancela con Esc, salimos)
grimblast copysave "$mode" "$file" || exit 1

name="$(basename "$file")"

action=$(notify-send \
    -i "$file" \
    -t 10000 \
    -A edit=Editar \
    -A saveas="Save as" \
    -A folder="Open dir" \
    -A delete=Delete \
    "Screenshot saved" "$name")

# Segun el boton pulsado
case "$action" in
edit)
    # --output-filename: al guardar en satty, sobrescribe la misma captura
    satty --filename "$file" --output-filename "$file"
    ;;
saveas)
    dest=$(zenity --file-selection --save --filename="$file")
    if [[ -n "$dest" ]]; then
        mv "$file" "$dest"
    fi
    ;;
folder)
    kitty -e yazi "$dir"
    ;;
delete)
    rm "$file"
    ;;
esac
