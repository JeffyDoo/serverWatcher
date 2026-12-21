#!/usr/bin/env bash

printf "====SERVER WATCHER INSTALLER====\n\n"

name="server-info.txt"
result=$(locate -i -b "$name*" 2>/dev/null | sed -n 1p)
if [[ -z "$result" ]]; then
	read -rp "Could not find $name. Update database and search again? (y/n) " update
	if [[ "${update,,}" == "y" ]]; then
		sudo updatedb
		result=$(locate -i -b "$name*" 2>/dev/null | sed -n 1p)
	fi
	if [[ -z "$result" ]]; then
		read -rp "Still not found. Create $name here? (y/n) " createFile
		if [[ "${createFile,,}" == "y" ]]; then
			result="./server-info.txt"
			touch "$result"
			sudo updatedb
		else
			printf "Cannot run without %s\n" "$name"
			exit 1
		fi
	fi
fi

read -rp "Server username: " SERVER_USER
read -rp "Server IP: " SERVER_IP
read -rp "Server-Watcher folder path on server (e.g. /home/user/Server-Watcher): " SERVER_DIR
read -rp "Use Discord mode? (y/n) " useDiscordMode
read -rp "Alert on low battery? (y/n) " shouldAlertForBat
read -rp "Alert on high CPU temp? (y/n) " shouldAlertForCpuTemp
read -rp "Alert on lid open/close? (y/n) " shouldAlertForCloseLid
read -rp "Alert on brightness change? (y/n) " shouldAlertForBrightness
read -rp "Alert on new Wi-Fi connection? (y/n) " shouldAlertForNewWifiConnection

useDiscordMode="${useDiscordMode,,}"
shouldAlertForBat="${shouldAlertForBat,,}"
shouldAlertForCpuTemp="${shouldAlertForCpuTemp,,}"
shouldAlertForCloseLid="${shouldAlertForCloseLid,,}"
shouldAlertForBrightness="${shouldAlertForBrightness,,}"
shouldAlertForNewWifiConnection="${shouldAlertForNewWifiConnection,,}"

if [[ "$shouldAlertForBat" == "y" ]]; then
	read -rp "Alert below what battery percent (raw integer, e.g. 70): " BATTERY_THRESH
else
	BATTERY_THRESH="false"
fi

if [[ "$shouldAlertForCpuTemp" == "y" ]]; then
	read -rp "Temperature unit (f/c): " TEMP_UNIT
	TEMP_UNIT="${TEMP_UNIT,,}"
	read -rp "Alert at what CPU temp (raw integer, e.g. 70): " CPU_THRESH
else
	CPU_THRESH="false"
fi

[[ "$shouldAlertForCloseLid" == "y" ]] && TRACK_LID="true" || TRACK_LID="false"
[[ "$shouldAlertForBrightness" == "y" ]] && TRACK_BRIGHTNESS="true" || TRACK_BRIGHTNESS="false"
[[ "$shouldAlertForNewWifiConnection" == "y" ]] && TRACK_WIFI="true" || TRACK_WIFI="false"

if [[ "$useDiscordMode" == "y" ]]; then
	DISCORD_MODE="true"
	read -rp "Discord bot token: " BOT_TOKEN
	read -rp "Discord user ID: " USER_ID
	if ! python3 -m venv --help >/dev/null 2>&1 || ! python3 -m pip --version >/dev/null 2>&1; then
		if [[ -f /etc/os-release ]]; then
			source /etc/os-release
			distro="$ID"
			if [[ "$distro" == "ubuntu" || "$distro" == "debian" || "$distro" == "linuxmint" || "$distro" == "zorin" || "$distro" == "pop" || "$distro" == "kali" || "$distro" == "raspbian" || "$distro" == "elementary" || "$distro" == "mx" || "$distro" == "neon" ]]; then
				sudo apt update -qq && sudo apt install -y -qq python3-venv python3-pip
			elif [[ "$distro" == "fedora" || "$distro" == "rhel" || "$distro" == "centos" || "$distro" == "rocky" || "$distro" == "almalinux" || "$distro" == "nobara" ]]; then
				sudo dnf install -y -q python3 python3-pip
			elif [[ "$distro" == "arch" || "$distro" == "manjaro" || "$distro" == "endeavouros" || "$distro" == "garuda" || "$distro" == "cachyos" ]]; then
				sudo pacman -Sy --noconfirm --needed python python-pip
			elif [[ "$distro" == "opensuse-tumbleweed" || "$distro" == "opensuse-leap" || "$distro" == "sles" ]]; then
				sudo zypper install -y -q python3 python3-pip
			elif [[ "$distro" == "alpine" ]]; then
				sudo apk add --no-cache python3 py3-pip
			elif [[ "$distro" == "void" ]]; then
				sudo xbps-install -Sy python3 python3-pip
			else
				printf "Unsupported distro\n"
				exit 1
			fi
		fi
	fi
	python3 -m venv .venv
	./.venv/bin/pip install discord.py
else
	DISCORD_MODE="false"
fi

printf 'SERVER_IP="%s"\n' "$SERVER_IP" > "$result"
printf 'SERVER_USER="%s"\n' "$SERVER_USER" >> "$result"
printf 'SERVER_DIR="%s"\n' "$SERVER_DIR" >> "$result"
printf 'BATTERY_THRESH="%s"\n' "$BATTERY_THRESH" >> "$result"
printf 'CPU_THRESH="%s"\n' "$CPU_THRESH" >> "$result"
printf 'TEMP_UNIT="%s"\n' "$TEMP_UNIT" >> "$result"
printf 'TRACK_LID="%s"\n' "$TRACK_LID" >> "$result"
printf 'TRACK_BRIGHTNESS="%s"\n' "$TRACK_BRIGHTNESS" >> "$result"
printf 'TRACK_WIFI="%s"\n' "$TRACK_WIFI" >> "$result"
printf 'DISCORD_MODE="%s"\n' "$DISCORD_MODE" >> "$result"
printf 'BOT_TOKEN="%s"\n' "$BOT_TOKEN" >> "$result"
printf 'USER_ID="%s"\n' "$USER_ID" >> "$result"

chmod +x server.sh
