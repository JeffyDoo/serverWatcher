#!/usr/bin/env bash

if [[ "$1" == "lowerBat" ]]; then
	for bDir in /sys/class/backlight/*; do
		[[ -f "$bDir/max_brightness" ]] && maxB=$(cat "$bDir/max_brightness") && echo $(( maxB / 10 )) | sudo tee "$bDir/brightness" >/dev/null 2>&1
	done
	echo "powersave" | sudo tee /sys/devices/system/cpu/cpu*/cpufreq/scaling_governor >/dev/null 2>&1
	exit 0
elif [[ "$1" == "lowerCpu" ]]; then
	echo "powersave" | sudo tee /sys/devices/system/cpu/cpu*/cpufreq/scaling_governor >/dev/null 2>&1
	exit 0
elif [[ "$1" == "ignore" ]]; then
	exit 0
fi

getServerInfo() {
	local name="server-info.txt"
	local result
	result=$(locate -e -i -b "$name" 2>/dev/null | sed -n 1p)

	if [[ -z "$result" ]]; then
		read -rp "Could not find $name. Update database? (y/n) " varUpdatedb
		if [[ "${varUpdatedb,,}" == "y" ]]; then
			sudo updatedb
			getServerInfo
			return
		else
			printf "Run serverInstaller.sh first.\n"
			exit 1
		fi
	fi

	source "$result"
}

getServerInfo

if [[ "$DISCORD_MODE" == "true" && "$1" != "bot-child" ]]; then
	export BOT_TOKEN USER_ID
	"$0" bot-child | ./.venv/bin/python3 serverBot.py
	exit 0
fi

touch /tmp/server_alerts.log
chmod 666 /tmp/server_alerts.log 2>/dev/null

lastLid=$(awk '{print $2}' /proc/acpi/button/lid/*/state 2>/dev/null | head -n 1)
lastBright=$(cat /sys/class/backlight/*/brightness 2>/dev/null | head -n 1)
lastWifi=$(nmcli -t -f ACTIVE,SSID dev wifi 2>/dev/null | grep '^yes:' | cut -d: -f2)

batAlerted="false"
tempAlerted="false"

while true; do
	if [[ "$BATTERY_THRESH" != "false" ]]; then
		BAT=$(cat /sys/class/power_supply/BAT*/capacity 2>/dev/null | head -n 1)
		if [[ -n "$BAT" ]]; then
			if (( BAT <= BATTERY_THRESH )); then
				if [[ "$batAlerted" == "false" ]]; then
					printf "Battery at %s%% (below %s%%)\n" "$BAT" "$BATTERY_THRESH" >&2
					if [[ "$DISCORD_MODE" == "true" ]]; then
						echo "batOver"
					else
						echo "LOW BATTERY ALERT! (${BAT}%)" >> /tmp/server_alerts.log
					fi
					batAlerted="true"
				fi
			else
				batAlerted="false"
			fi
		fi
	fi

	if [[ "$CPU_THRESH" != "false" ]]; then
		rawTemp=$(cat /sys/class/thermal/thermal_zone0/temp 2>/dev/null)
		if [[ -n "$rawTemp" ]]; then
			if [[ "$TEMP_UNIT" == "f" ]]; then
				cpuTemp=$(( (rawTemp * 9 / 5000) + 32 ))
			else
				cpuTemp=$(( rawTemp / 1000 ))
			fi

			if (( cpuTemp >= CPU_THRESH )); then
				if [[ "$tempAlerted" == "false" ]]; then
					printf "CPU temp at %s°%s (over %s)\n" "$cpuTemp" "${TEMP_UNIT^^}" "$CPU_THRESH" >&2
					if [[ "$DISCORD_MODE" == "true" ]]; then
						echo "tempOver"
					else
						echo "HIGH CPU TEMP ALERT! (${cpuTemp}°${TEMP_UNIT^^})" >> /tmp/server_alerts.log
					fi
					tempAlerted="true"
				fi
			else
				tempAlerted="false"
			fi
		fi
	fi

	if [[ "$TRACK_LID" == "true" ]]; then
		lidState=$(awk '{print $2}' /proc/acpi/button/lid/*/state 2>/dev/null | head -n 1)
		if [[ "$lidState" != "$lastLid" ]]; then
			printf "Lid changed: %s -> %s\n" "$lastLid" "$lidState" >&2
			if [[ "$DISCORD_MODE" == "true" ]]; then
				echo "lidChanged"
			else
				echo "LID STATE CHANGED! (${lastLid} -> ${lidState})" >> /tmp/server_alerts.log
			fi
			lastLid="$lidState"
		fi
	fi

	if [[ "$TRACK_BRIGHTNESS" == "true" ]]; then
		curBright=$(cat /sys/class/backlight/*/brightness 2>/dev/null | head -n 1)
		if [[ "$curBright" != "$lastBright" ]]; then
			printf "Brightness changed: %s -> %s\n" "$lastBright" "$curBright" >&2
			if [[ "$DISCORD_MODE" == "true" ]]; then
				echo "brightChanged"
			else
				echo "BRIGHTNESS CHANGED! (${lastBright} -> ${curBright})" >> /tmp/server_alerts.log
			fi
			lastBright="$curBright"
		fi
	fi

	if [[ "$TRACK_WIFI" == "true" ]]; then
		curWifi=$(nmcli -t -f ACTIVE,SSID dev wifi 2>/dev/null | grep '^yes:' | cut -d: -f2)
		if [[ "$curWifi" != "$lastWifi" ]]; then
			printf "New Wi-Fi: %s\n" "$curWifi" >&2
			if [[ "$DISCORD_MODE" == "true" ]]; then
				echo "newWifi"
			else
				echo "NEW WIFI CONNECTION! (${curWifi})" >> /tmp/server_alerts.log
			fi
			lastWifi="$curWifi"
		fi
	fi

	sleep 5
done
