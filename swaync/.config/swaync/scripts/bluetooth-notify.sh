#!/bin/bash
# bluetooth-notify.sh
# notify on bluetooth connect/disconnect, listens to bluez over dbus
# categories: device.added, device.removed
# test: BT_NOTIFY_FIXTURE=<file with gdbus monitor output>
set -u

# read an org.bluez.Device1 property, without busctl's quotes
bt_prop() { # <dbus path> <property>
	busctl --system get-property org.bluez "$1" org.bluez.Device1 "$2" 2>/dev/null |
		sed -E 's/^s "(.*)"$/\1/'
}

declare -A last # last state per device, avoids duplicates

handle() {
	local line="$1" path state name icon
	[[ "$line" == *"org.freedesktop.DBus.Properties.PropertiesChanged ('org.bluez.Device1'"* ]] || return
	[[ "$line" =~ \'Connected\':\ \<(true|false)\> ]] || return
	state="${BASH_REMATCH[1]}"
	path="${line%%:*}"

	[[ "${last[$path]:-}" == "$state" ]] && return
	last[$path]="$state"

	name="$(bt_prop "$path" Alias)"
	name="${name:-Dispositivo Bluetooth}"
	icon="$(bt_prop "$path" Icon)"

	# synchronous hint so connect/disconnect replace each other
	if [[ "$state" == true ]]; then
		notify-send -a "Bluetooth" -c device.added -i "${icon:-bluetooth-active-symbolic}" \
			-h "string:x-canonical-private-synchronous:bt-$path" \
			"Bluetooth conectado" "$name"
	else
		notify-send -a "Bluetooth" -c device.removed -i "${icon:-bluetooth-disabled-symbolic}" \
			-h "string:x-canonical-private-synchronous:bt-$path" \
			"Bluetooth desconectado" "$name"
	fi
}

main() {
	while true; do
		if [[ -n "${BT_NOTIFY_FIXTURE:-}" ]]; then
			while IFS= read -r line; do handle "$line"; done <"$BT_NOTIFY_FIXTURE"
			return
		fi
		while IFS= read -r line; do handle "$line"; done < <(gdbus monitor --system --dest org.bluez 2>/dev/null)
		sleep 5 # bluetooth.service restarted, retry
	done
}

if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then
	main
fi
