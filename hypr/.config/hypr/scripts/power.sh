#!/usr/bin/env bash
#    ___                    
#   / _ \___ _    _____ ____
#  / ___/ _ \ |/|/ / -_) __/
# /_/   \___/__,__/\__/_/   
#                           

terminate_clients() {
  	TIMEOUT=5
	# Get a list of all client PIDs in the current Hyprland session
	client_pids=$(hyprctl clients -j | jq -r '.[] | .pid')

	# Send SIGTERM (kill -15) to each client PID and wait for termination
	for pid in $client_pids; do
		echo ":: Sending SIGTERM to PID $pid"
		kill -15 $pid
	done

	start_time=$(date +%s)
	for pid in $client_pids; do
		# Wait for the process to terminate
		while kill -0 $pid 2>/dev/null; do
		current_time=$(date +%s)
		elapsed_time=$((current_time - start_time))

		if [ $elapsed_time -ge $TIMEOUT ]; then
			echo ":: Timeout reached."
			return 0
		fi

		echo ":: Waiting for PID $pid to terminate..."
		sleep 1
		done

		echo ":: PID $pid has terminated."
	done
}

if [[ "$1" == "exit" ]]; then
	hyprshutdown -t 'Logging out...' --post-cmd 'hyprctl dispatch exit'
fi

if [[ "$1" == "lock" ]]; then
	echo ":: Lock"
	sleep 0.5
	hyprlock
fi

power_countdown() {
	local title="$1"
	local cmd="$2"
	local delay=30
	local out pid notif_id action="" i
	out=$(mktemp)

	# A single notification that never changes: if it were updated every
	# second swaync would redraw it and the buttons would reset each time.
	# notify-send waits for a click and prints the id, then the action.
	notify-send -p -u critical -t 0 -h boolean:suppress-sound:true \
		-A cancel=Cancel -A now=Now \
		"⏻  $title" "At $(date -d "+${delay} sec" +%H:%M:%S) (in ${delay}s)" >"$out" &
	pid=$!

	for ((i = 0; i < delay * 10; i++)); do
		sleep 0.1
		action=$(sed -n 2p "$out")
		[[ -n "$action" ]] && break
	done

	notif_id=$(head -n1 "$out")
	kill "$pid" 2>/dev/null
	rm -f "$out"

	if [[ "$action" == "cancel" ]]; then
		notify-send -r "$notif_id" -u low -t 3000 -h boolean:suppress-sound:true \
			"Cancelled" "$title was cancelled"
		exit 0
	fi

	notify-send -r "$notif_id" -u normal -t 2000 -h boolean:suppress-sound:true \
		"⏻  $title" "Executing…"
	eval "$cmd"
}

if [[ "$1" == "reboot" ]]; then
	echo ":: Reboot"
	power_countdown "Rebooting" "hyprshutdown -t 'Rebooting...' --post-cmd 'systemctl reboot'
"
fi

if [[ "$1" == "shutdown" ]]; then
	echo ":: Shutdown"
	power_countdown "Shutting down" "hyprshutdown -t 'Shutting down...' --post-cmd 'systemctl poweroff'
"
fi

if [[ "$1" == "suspend" ]]; then
	echo ":: Suspend"
	sleep 0.5
	hyprlock & 
	sleep 1
	systemctl suspend
fi

if [[ "$1" == "hibernate" ]]; then
	echo ":: Hibernate"
	sleep 1
	systemctl hibernate
fi
