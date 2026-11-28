#!/bin/bash
# ~/.config/hypr/scripts/toggle_tv.sh
if hyprctl monitors -j | jq -e '.[] | select(.name=="HDMI-A-2")' >/dev/null; then
  # tv on -> disable
  hyprctl eval 'hl.monitor({ output = "HDMI-A-2", disabled = true })'
  notify-send "TV" "Monitor deshabilitado" -i display
else
  # tv off -> enable
  hyprctl eval 'hl.monitor({ output = "HDMI-A-2", mode = "1920x1080@60", position = "960x-1080", scale = 1 })'
  notify-send "TV" "Monitor habilitado" -i display
fi
#hyprctl reload -> doesn't really work, TODO
