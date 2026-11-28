#!/bin/bash
# battery-notify.sh
# battery notifications through swaync: charger, low, critical, full,
# plus mouse/keyboard. the msi has no battery so it just watches
# peripherals, whatever shows up in /sys/class/power_supply.
#
# thresholds: BAT_LOW (20) and BAT_CRIT (10)
# categories: power.plugged, power.unplugged, power.low, power.critical, power.full
# test: POWER_SUPPLY_DIR=<fake power_supply tree>
set -u

PS_DIR="${POWER_SUPPLY_DIR:-/sys/class/power_supply}"
LOW="${BAT_LOW:-20}"
CRIT="${BAT_CRIT:-10}"
REARM=5 # hysteresis, re-arm above LOW+REARM or when charging

declare -A lvl       # supply -> ok|low|crit, last notified level
declare -A full_sent # supply -> 1 if full was already sent this charge
ac_prev=""
QUIET=0 # 1 = first pass, just init state

rd() { [[ -r "$1" ]] && cat "$1"; }

notify() { # <category> <urgency> <icon> <title> <body> [sync-id]
	((QUIET)) && return 0
	local args=(-a "Batería" -c "$1" -u "$2" -i "$3")
	[[ -n "${6:-}" ]] && args+=(-h "string:x-canonical-private-synchronous:$6")
	notify-send "${args[@]}" "$4" "$5"
}

# percentage from capacity, or guessed from capacity_level (logitech mouse)
capacity() { # <dir> -> number or empty
	local c
	c="$(rd "$1/capacity")"
	if [[ -n "$c" ]]; then
		echo "$c"
		return
	fi
	case "$(rd "$1/capacity_level")" in
	Critical) echo "$CRIT" ;;
	Low) echo "$LOW" ;;
	Normal | High | Full) echo 100 ;;
	esac
}

# "17 %", or "nivel bajo" / "nivel crítico" if there's only capacity_level
level_text() { # <dir> <cap> <low|crit>
	if [[ -n "$(rd "$1/capacity")" ]]; then
		echo "$2 %"
	elif [[ "$3" == crit ]]; then
		echo "nivel crítico"
	else
		echo "nivel bajo"
	fi
}

check() {
	local d type name scope status cap label prev new
	local ac=0 have_ac=0 sys_dir=""

	# 1) chargers and system battery
	for d in "$PS_DIR"/*; do
		[[ -d "$d" ]] || continue
		type="$(rd "$d/type")"
		case "$type" in
		Mains | USB)
			have_ac=1
			[[ "$(rd "$d/online")" == 1 ]] && ac=1
			;;
		Battery)
			[[ "$(rd "$d/scope")" != Device && -z "$sys_dir" ]] && sys_dir="$d"
			;;
		esac
	done

	if [[ -n "$sys_dir" ]] && ((have_ac)); then
		cap="$(capacity "$sys_dir")"
		if [[ -n "$ac_prev" && "$ac" != "$ac_prev" ]]; then
			if ((ac)); then
				notify power.plugged normal battery-level-100-plugged-in-symbolic \
					"Cargador conectado" "Batería: ${cap:-?} %" power-source
			else
				notify power.unplugged normal battery-level-50-symbolic \
					"Cargador desconectado" "Batería: ${cap:-?} %" power-source
			fi
		fi
		ac_prev="$ac"
	fi

	# 2) levels
	for d in "$PS_DIR"/*; do
		[[ -d "$d" ]] || continue
		[[ "$(rd "$d/type")" == Battery ]] || continue
		name="${d##*/}"
		scope="$(rd "$d/scope")"
		status="$(rd "$d/status")"
		cap="$(capacity "$d")"
		[[ -n "$cap" ]] || continue

		if [[ "$scope" == Device ]]; then
			label="$(rd "$d/model_name")"
			label="${label:-$name}"
		else
			label="Batería"
		fi

		# full, once per charge
		if [[ "$scope" != Device ]]; then
			if [[ "$status" == Full ]]; then
				if [[ -z "${full_sent[$name]:-}" ]]; then
					full_sent[$name]=1
					notify power.full normal battery-level-100-charged-symbolic \
						"Batería completa" "Ya puedes desconectar el cargador"
				fi
			else
				unset "full_sent[$name]"
			fi
		fi

		# low / critical
		prev="${lvl[$name]:-ok}"
		if [[ "$status" == Charging || "$status" == Full ]] || ((cap > LOW + REARM)); then
			lvl[$name]=ok
		else
			new=ok
			((cap <= LOW)) && new=low
			((cap <= CRIT)) && new=crit
			if [[ "$new" == crit && "$prev" != crit ]]; then
				lvl[$name]=crit
				notify power.critical critical battery-level-10-symbolic \
					"Batería crítica" "$label: $(level_text "$d" "$cap" crit)" "batt-$name"
			elif [[ "$new" == low && "$prev" == ok ]]; then
				lvl[$name]=low
				notify power.low normal battery-level-20-symbolic \
					"Batería baja" "$label: $(level_text "$d" "$cap" low)" "batt-$name"
			fi
		fi
	done
}

main() {
	QUIET=1
	check
	QUIET=0

	# wake up on udev events or every 60s
	exec 3< <(udevadm monitor --udev --subsystem-match=power_supply 2>/dev/null)
	local rc
	while true; do
		read -r -t 60 <&3
		rc=$?
		((rc == 0)) && sleep 0.5 # group event bursts
		((rc == 1)) && sleep 60  # udevadm died, just poll
		check
	done
}

if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then
	main
fi
