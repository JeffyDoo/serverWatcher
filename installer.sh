#!/usr/bin/env bash 

printf "====SERVER WATCHER INSTALLER====\n\n"

name="server-info.txt"
result=$(locate -i -b "$name*" 2>/dev/null | sed -n 1p)
if [[ -z "$result" ]]; then
	read -rp "We could not locate the file $name, would you like to update your database and try again (y/n) " update
	if [[ "$update" == "y" ]]; then
		printf "Updating index, this might take a minute\n"
		printf "Keep server-info.txt in the same place to skip the waiting for the future\n\n"
		sudo updatedb
		result=$(locate -i -b "$name*" 2>/dev/null | sed -n 1p)
		if [[ -z "$result" ]]; then
			printf "We still could not locate your server-info.txt, if you changed its name please change it back\n"
			read -rp "Would you like to create server-info.txt? (y/n) " createFile
			createFile="${createFile,,}"
			if [[ "$createFile" == "y" ]]; then
				result="./server-info.txt"
				touch "$result"
				printf "Updating your index, please wait\n"
				sudo updatedb
			else 
				printf "\nThe installer can not run without server-info.txt\n"
				exit
			fi
		fi
	else 
		if [[ -z "$result" ]]; then
			printf "We still could not locate your server-info.txt, if you changed its name please change it back\n"
			read -rp "Would you like to create server-info.txt? (y/n) " createFile
			createFile="${createFile,,}"
			if [[ "$createFile" == "y" ]]; then
				result="./server-info.txt"
				touch "$result"
				printf "Updating your index, please wait\n"
				sudo updatedb
			else 
				printf "\nThe installer can not run without server-info.txt\n"
				exit
			fi
		fi
	fi
fi

SERVER_USER="${SUDO_USER:-$USER}"
read -rp "What is your server's IP (if you use tailscale use that IP)? " SERVER_IP

read -rp "Would you like to use discord mode? This will require manual setup (see README) but will allow you to see and control your server from discord (y/n) " useDiscordMode

read -rp "Should we alert you when your battery hits a percentage? (y/n) " shouldAlertForBat
read -rp "Should we alert you when your cpu hits a certain temperature? (y/n) " shouldAlertForCpuTemp
read -rp "Should we alert you when your lid is open or closed? (y/n) " shouldAlertForCloseLid
read -rp "Should we alert you when your brightness changes? (y/n) " shouldAlertForBrightness
read -rp "Should we alert you for each new wifi connection? (y/n) " shouldAlertForNewWifiConnection

shouldAlertForBat="${shouldAlertForBat,,}"
shouldAlertForCpuTemp="${shouldAlertForCpuTemp,,}"
shouldAlertForCloseLid="${shouldAlertForCloseLid,,}"
shouldAlertForBrightness="${shouldAlertForBrightness,,}"
shouldAlertForNewWifiConnection="${shouldAlertForNewWifiConnection,,}"
useDiscordMode="${useDiscordMode,,}"

if [[ "$shouldAlertForBat" == "y" ]]; then
	printf "Below what percent battery should we alert you? "
	read -rp "Please provide a raw integer, as in 70 not 70%: " BATTERY_THRESH
else
	BATTERY_THRESH="false"
fi
if [[ "$shouldAlertForCpuTemp" == "y" ]]; then
	printf "What unit should we use? (f/c) "
	read -rp "Please provide f or c: " TEMP_UNIT
	TEMP_UNIT="${TEMP_UNIT,,}"
	printf "At what cpu temp should we alert you? "
	read -rp "Please provide a raw integer, as in 70 not 70c: " CPU_THRESH
else
	CPU_THRESH="false"
fi
if [[ "$shouldAlertForCloseLid" == "y" ]]; then
	TRACK_LID="true"
else
	TRACK_LID="false"
fi
if [[ "$shouldAlertForBrightness" == "y" ]]; then
	TRACK_BRIGHTNESS="true"
else
	TRACK_BRIGHTNESS="false"
fi
if [[ "$shouldAlertForNewWifiConnection" == "y" ]]; then
	TRACK_WIFI="true"
else
	TRACK_WIFI="false"
fi
if [[ "$useDiscordMode" == "y" ]]; then
	DISCORD_MODE="true"
	read -rp "What is your discord bot token? " BOT_TOKEN
	read -rp "What is your discord user id? " USER_ID
	if ! python3 -m venv --help >/dev/null 2>&1 || ! python3 -m pip --version >/dev/null 2>&1; then
		if [[ -f /etc/os-release ]]; then 
			source /etc/os-release 
			distro="$ID"
			printf "\nEnsuring python3-venv is installed for ${PRETTY_NAME:-Linux}\n"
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
				printf "IDK man\n"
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
printf 'SERVER_DIR="%s"\n' "$PWD" >> "$result"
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
