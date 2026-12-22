#!/usr/bin/env bash

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"

if [[ "$1" == "lowerBat" ]]; then
	for bDir in /sys/class/backlight/*; do
		[[ -f "$bDir/max_brightness" ]] && maxB=$(cat "$bDir/max_brightness") && echo $(( maxB / 10 )) | sudo tee "$bDir/brightness" >/dev/null 2>&1
	done
	echo "powersave" | sudo tee /sys/devices/system/cpu/cpu*/cpufreq/scaling_governor >/dev/null 2>&1
	exit 0
elif [[ "$1" == "lowerCpu" ]]; then
	echo "powersave" | sudo tee /sys/devices/system/cpu/cpu*/cpufreq/scaling_governor >/dev/null 2>&1
	exit 0
elif [[ "$1" == "status" ]]; then
	infoFile=$(locate -e -i -b "server-info.txt" 2>/dev/null | sed -n 1p)
	[[ -n "$infoFile" ]] && source "$infoFile"
	bat=$(cat /sys/class/power_supply/BAT*/capacity 2>/dev/null | head -n 1)
	ac=$(cat /sys/class/power_supply/A*/online 2>/dev/null | head -n 1)
	rawTemp=$(cat /sys/class/thermal/thermal_zone0/temp 2>/dev/null)
	if [[ "$TEMP_UNIT" == "f" ]]; then
		temp="$(( (${rawTemp:-0} * 9 / 5000) + 32 ))F"
	else
		temp="$(( ${rawTemp:-0} / 1000 ))C"
	fi
	ramPct=$(awk '/MemTotal/ {t=$2} /MemAvailable/ {a=$2} END {printf "%d", (t-a)*100/t}' /proc/meminfo 2>/dev/null)
	diskPct=$(df -P / | awk 'NR==2 {print $5}')
	up=$(uptime -p)
	printf "Battery: %s%% (AC: %s) | Temp: %s | RAM: %s%% | Disk: %s | %s\n" "${bat:-N/A}" "${ac:-N/A}" "$temp" "${ramPct:-N/A}" "${diskPct:-N/A}" "$up"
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
	"$0" bot-child | "$SCRIPT_DIR/.venv/bin/python3" "$SCRIPT_DIR/serverBot.py"
	exit 0
fi

touch /tmp/server_alerts.log
chmod 666 /tmp/server_alerts.log 2>/dev/null

lastLid=$(awk '{print $2}' /proc/acpi/button/lid/*/state 2>/dev/null | head -n 1)
lastBright=$(cat /sys/class/backlight/*/brightness 2>/dev/null | head -n 1)
lastWifi=$(nmcli -t -f ACTIVE,SSID dev wifi 2>/dev/null | grep '^yes:' | cut -d: -f2)
lastPower=$(cat /sys/class/power_supply/A*/online 2>/dev/null | head -n 1)
lastUsb=$(lsusb 2>/dev/null | wc -l)

batAlerted="false"
tempAlerted="false"
diskAlerted="false"
ramAlerted="false"

while true; do
	if [[ "$BATTERY_THRESH" != "false" ]]; then
		BAT=$(cat /sys/class/power_supply/BAT*/capacity 2>/dev/null | head -n 1)
		if [[ -n "$BAT" ]]; then
			if (( BAT <= BATTERY_THRESH )); then
				if [[ "$batAlerted" == "false" ]]; then
					printf "Battery at %s%% (below %s%%)\n" "$BAT" "$BATTERY_THRESH" >&2
					echo "LOW BATTERY ALERT! (${BAT}%)" >> /tmp/server_alerts.log
					if [[ "$DISCORD_MODE" == "true" ]]; then
						echo "batOver"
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
					echo "HIGH CPU TEMP ALERT! (${cpuTemp}°${TEMP_UNIT^^})" >> /tmp/server_alerts.log
					if [[ "$DISCORD_MODE" == "true" ]]; then
						echo "tempOver"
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
			echo "LID STATE CHANGED! (${lastLid} -> ${lidState})" >> /tmp/server_alerts.log
			if [[ "$DISCORD_MODE" == "true" ]]; then
				echo "lidChanged"
			fi
			lastLid="$lidState"
		fi
	fi

	if [[ "$TRACK_BRIGHTNESS" == "true" ]]; then
		curBright=$(cat /sys/class/backlight/*/brightness 2>/dev/null | head -n 1)
		if [[ "$curBright" != "$lastBright" ]]; then
			printf "Brightness changed: %s -> %s\n" "$lastBright" "$curBright" >&2
			echo "BRIGHTNESS CHANGED! (${lastBright} -> ${curBright})" >> /tmp/server_alerts.log
			if [[ "$DISCORD_MODE" == "true" ]]; then
				echo "brightChanged"
			fi
			lastBright="$curBright"
		fi
	fi

	if [[ "$TRACK_WIFI" == "true" ]]; then
		curWifi=$(nmcli -t -f ACTIVE,SSID dev wifi 2>/dev/null | grep '^yes:' | cut -d: -f2)
		if [[ "$curWifi" != "$lastWifi" ]]; then
			printf "New Wi-Fi: %s\n" "$curWifi" >&2
			echo "NEW WIFI CONNECTION! (${curWifi})" >> /tmp/server_alerts.log
			if [[ "$DISCORD_MODE" == "true" ]]; then
				echo "newWifi"
			fi
			lastWifi="$curWifi"
		fi
	fi

	if [[ "$RAM_THRESH" != "false" ]]; then
		curRAM=$(awk '/MemTotal/ {t=$2} /MemAvailable/ {a=$2} END {printf "%d", (t-a)*100/t}' /proc/meminfo 2>/dev/null)
		if [[ -n "$curRAM" ]]; then
			if (( curRAM >= RAM_THRESH )); then
				if [[ "$ramAlerted" == "false" ]]; then
					printf "RAM usage at %s%% (over %s%%)\n" "$curRAM" "$RAM_THRESH" >&2
					echo "RAM USAGE HAS HIT OR EXCEEDED: (${curRAM}%)" >> /tmp/server_alerts.log
					[[ "$DISCORD_MODE" == "true" ]] && echo "highRam"
					ramAlerted="true"
				fi
			else
				ramAlerted="false"
			fi
		fi
	fi

	if [[ "$DISK_THRESH" != "false" ]]; then
		freeDisk=$(df -P / | awk 'NR==2 {gsub("%",""); print 100 - $5}')
		if [[ -n "$freeDisk" ]]; then
			if (( freeDisk <= DISK_THRESH )); then
				if [[ "$diskAlerted" == "false" ]]; then
					printf "Free disk space at %s%% (below %s%%)\n" "$freeDisk" "$DISK_THRESH" >&2
					echo "FREE DISK SPACE BELOW THRESHOLD: (${freeDisk}%)" >> /tmp/server_alerts.log
					[[ "$DISCORD_MODE" == "true" ]] && echo "lowDisk"
					diskAlerted="true"
				fi
			else
				diskAlerted="false"
			fi
		fi
	fi

	if [[ "$TRACK_POWER" == "true" ]]; then
		curPower=$(cat /sys/class/power_supply/A*/online 2>/dev/null | head -n 1)
		if [[ "$curPower" != "$lastPower" && "$curPower" == "0" ]]; then
			printf "Your server has lost power\n" >&2
			echo "Your server has lost power" >> /tmp/server_alerts.log
			if [[ "$DISCORD_MODE" == "true" ]]; then
				echo "powerLost"
			fi
			lastPower="$curPower"
		elif [[ "$curPower" != "$lastPower" && "$curPower" == "1" ]]; then
			printf "Your server has begun charging\n" >&2
			echo "Your server has begun charging" >> /tmp/server_alerts.log
			if [[ "$DISCORD_MODE" == "true" ]]; then
				echo "powerGained"
			fi
			lastPower="$curPower"
		fi
	fi

	if [[ "$TRACK_USB" == "true" ]]; then
		curUsb=$(lsusb 2>/dev/null | wc -l)
		if (( curUsb < lastUsb )); then
			printf "A USB device has been removed from your server\n" >&2
			echo "A USB device has been removed from your server" >> /tmp/server_alerts.log
			[[ "$DISCORD_MODE" == "true" ]] && echo "usbRemoved"
			lastUsb="$curUsb"
		elif (( curUsb > lastUsb )); then
			printf "A USB device has been inserted into your server\n" >&2
			echo "A USB device has been inserted into your server" >> /tmp/server_alerts.log
			[[ "$DISCORD_MODE" == "true" ]] && echo "usbInserted"
			lastUsb="$curUsb"
		fi
	fi

	sleep 5
done
