#!/bin/bash
# battery-notify.sh
# battery notifications through swaync: charger, low, critical, full,
# plus mouse/keyboard. the msi has no battery so it just watches
# peripherals, whatever shows up in /sys/class/power_supply.
#
# thresholds: BAT_LOW (20), BAT_CRIT (10) and BAT_HIGH (80, charging notice)
# categories: power.plugged, power.unplugged, power.low, power.critical, power.full
# test: POWER_SUPPLY_DIR=<fake power_supply tree>
set -u

PS_DIR="${POWER_SUPPLY_DIR:-/sys/class/power_supply}"
LOW="${BAT_LOW:-20}"
CRIT="${BAT_CRIT:-10}"
HIGH="${BAT_HIGH:-80}"
REARM=5 # hysteresis, re-arm above LOW+REARM or when charging

declare -A lvl       # supply -> ok|low|crit, last notified level
declare -A full_sent # supply -> 1 if full was already sent this charge
declare -A below_high # supply -> 1 if seen under HIGH, arms the HIGH notice
ac_prev=""
QUIET=0 # 1 = first pass, just init state

rd() { [[ -r "$1" ]] && cat "$1"; }

notify() { # <category> <urgency> <icon> <title> <body> [sync-id]
	((QUIET)) && return 0
	local args=(-a "Battery" -c "$1" -u "$2" -i "$3")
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

# adwaita icon for the real level, rounded to tens: 19 -> battery-level-20[-suffix]-symbolic
# suffix: charging, plugged-in (no charging variant at 100, falls back to plugged-in)
bat_icon() { # <cap> [suffix]
	local c="${1:-50}" sfx="${2:-}"
	c=$(((c + 5) / 10 * 10))
	((c > 100)) && c=100
	((c < 0)) && c=0
	[[ "$sfx" == charging && $c -eq 100 ]] && sfx=plugged-in
	echo "battery-level-${c}${sfx:+-$sfx}-symbolic"
}

# "17 %", or "low level" / "critical level" if there's only capacity_level
level_text() { # <dir> <cap> <low|crit>
	if [[ -n "$(rd "$1/capacity")" ]]; then
		echo "$2 %"
	elif [[ "$3" == crit ]]; then
		echo "critical level"
	else
		echo "low level"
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
				notify power.plugged normal "$(bat_icon "$cap" charging)" \
					"Charger connected" "Battery: ${cap:-?} %" power-source
			else
				notify power.unplugged normal "$(bat_icon "$cap")" \
					"Charger disconnected" "Battery: ${cap:-?} %" power-source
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
			label="Battery"
		fi

		# full, once per charge
		if [[ "$scope" != Device ]]; then
			# HIGH while charging, only if it crossed it (plugging in at 90 says nothing)
			if ((cap < HIGH)); then
				below_high[$name]=1
			elif [[ "$status" == Charging && -n "${below_high[$name]:-}" ]]; then
				unset "below_high[$name]"
				notify power.full normal "$(bat_icon "$cap" charging)" \
					"Battery at $cap %" "Unplug now to extend battery life"
			fi

			if [[ "$status" == Full ]]; then
				if [[ -z "${full_sent[$name]:-}" ]]; then
					full_sent[$name]=1
					notify power.full normal battery-level-100-charged-symbolic \
						"Battery full" "You can unplug the charger"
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
				notify power.critical critical "$(bat_icon "$cap")" \
					"Battery critical" "$label: $(level_text "$d" "$cap" crit)" "batt-$name"
			elif [[ "$new" == low && "$prev" == ok ]]; then
				lvl[$name]=low
				notify power.low normal "$(bat_icon "$cap")" \
					"Battery low" "$label: $(level_text "$d" "$cap" low)" "batt-$name"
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
