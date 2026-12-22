#!/usr/bin/env bash

chmod +x server.sh
chmod +x serverBot.py

printf "====SERVER WATCHER: SERVER INSTALLER====\n\n"

if ! command -v locate >/dev/null 2>&1; then
	printf "Installing plocate so server-info.txt can be found...\n"
	if [[ -f /etc/os-release ]]; then
		source /etc/os-release
		distro="$ID"
		if [[ "$distro" == "ubuntu" || "$distro" == "debian" || "$distro" == "linuxmint" || "$distro" == "zorin" || "$distro" == "pop" || "$distro" == "kali" || "$distro" == "raspbian" || "$distro" == "elementary" || "$distro" == "mx" || "$distro" == "neon" ]]; then
			sudo apt update -qq && sudo apt install -y -qq plocate
		elif [[ "$distro" == "fedora" || "$distro" == "rhel" || "$distro" == "centos" || "$distro" == "rocky" || "$distro" == "almalinux" || "$distro" == "nobara" ]]; then
			sudo dnf install -y -q plocate
		elif [[ "$distro" == "arch" || "$distro" == "manjaro" || "$distro" == "endeavouros" || "$distro" == "garuda" || "$distro" == "cachyos" ]]; then
			sudo pacman -Sy --noconfirm --needed plocate
		elif [[ "$distro" == "opensuse-tumbleweed" || "$distro" == "opensuse-leap" || "$distro" == "sles" ]]; then
			sudo zypper install -y -q plocate
		elif [[ "$distro" == "alpine" ]]; then
			sudo apk add --no-cache plocate
		elif [[ "$distro" == "void" ]]; then
			sudo xbps-install -Sy plocate
		else
			printf "Please install plocate manually.\n"
			exit 1
		fi
	fi
fi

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
			result="$PWD/server-info.txt"
			touch "$result"
		else
			printf "Cannot run without %s\n" "$name"
			exit 1
		fi
	fi
fi

read -rp "Use Discord mode? (y/n) " useDiscordMode
read -rp "Alert on low battery? (y/n) " shouldAlertForBat
read -rp "Alert on high CPU temp? (y/n) " shouldAlertForCpuTemp
read -rp "Alert on lid open/close? (y/n) " shouldAlertForCloseLid
read -rp "Alert on brightness change? (y/n) " shouldAlertForBrightness
read -rp "Alert on new Wi-Fi connection? (y/n) " shouldAlertForNewWifiConnection
read -rp "Alert on high RAM usage? (y/n) " shouldAlertForHighRAM
read -rp "Alert on low disk space? (y/n) " shouldAlertForLowDiskSpace
read -rp "Alert when the server starts or stops charging? (y/n) " shouldAlertOnPowerChange
read -rp "Alert when a USB device is plugged in or removed? (y/n) " shouldAlertOnUsbChange

useDiscordMode="${useDiscordMode,,}"
shouldAlertForBat="${shouldAlertForBat,,}"
shouldAlertForCpuTemp="${shouldAlertForCpuTemp,,}"
shouldAlertForCloseLid="${shouldAlertForCloseLid,,}"
shouldAlertForBrightness="${shouldAlertForBrightness,,}"
shouldAlertForNewWifiConnection="${shouldAlertForNewWifiConnection,,}"
shouldAlertForHighRAM="${shouldAlertForHighRAM,,}"
shouldAlertForLowDiskSpace="${shouldAlertForLowDiskSpace,,}"
shouldAlertOnPowerChange="${shouldAlertOnPowerChange,,}"
shouldAlertOnUsbChange="${shouldAlertOnUsbChange,,}"

if [[ "$shouldAlertForBat" == "y" ]]; then
	read -rp "Alert below what battery percent (raw integer, e.g. 20): " BATTERY_THRESH
else
	BATTERY_THRESH="false"
fi

if [[ "$shouldAlertForCpuTemp" == "y" ]]; then
	read -rp "Temperature unit (f/c): " TEMP_UNIT
	TEMP_UNIT="${TEMP_UNIT,,}"
	read -rp "Alert at what CPU temp (raw integer, e.g. 85 for C, 185 for F): " CPU_THRESH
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

if [[ "$shouldAlertForHighRAM" == "y" ]]; then
	read -rp "Alert above what RAM usage percent (raw integer, e.g. 85): " RAM_THRESH
else
	RAM_THRESH="false"
fi

if [[ "$shouldAlertForLowDiskSpace" == "y" ]]; then
	read -rp "Alert below what disk space left percent (raw integer, e.g. 15): " DISK_THRESH
else
	DISK_THRESH="false"
fi

if [[ "$shouldAlertOnPowerChange" == "y" ]]; then
	TRACK_POWER="true"
else
	TRACK_POWER="false"
fi

if [[ "$shouldAlertOnUsbChange" == "y" ]]; then
	TRACK_USB="true"
	if ! command -v lsusb >/dev/null 2>&1; then
		printf "Installing usbutils so USB devices can be tracked...\n"
		if [[ -f /etc/os-release ]]; then
			source /etc/os-release
			distro="$ID"
			if [[ "$distro" == "ubuntu" || "$distro" == "debian" || "$distro" == "linuxmint" || "$distro" == "zorin" || "$distro" == "pop" || "$distro" == "kali" || "$distro" == "raspbian" || "$distro" == "elementary" || "$distro" == "mx" || "$distro" == "neon" ]]; then
				sudo apt update -qq && sudo apt install -y -qq usbutils
			elif [[ "$distro" == "fedora" || "$distro" == "rhel" || "$distro" == "centos" || "$distro" == "rocky" || "$distro" == "almalinux" || "$distro" == "nobara" ]]; then
				sudo dnf install -y -q usbutils
			elif [[ "$distro" == "arch" || "$distro" == "manjaro" || "$distro" == "endeavouros" || "$distro" == "garuda" || "$distro" == "cachyos" ]]; then
				sudo pacman -Sy --noconfirm --needed usbutils
			elif [[ "$distro" == "opensuse-tumbleweed" || "$distro" == "opensuse-leap" || "$distro" == "sles" ]]; then
				sudo zypper install -y -q usbutils
			elif [[ "$distro" == "alpine" ]]; then
				sudo apk add --no-cache usbutils
			elif [[ "$distro" == "void" ]]; then
				sudo xbps-install -Sy usbutils
			else
				printf "Please install usbutils manually.\n"
			fi
		fi
	fi
else
	TRACK_USB="false"
fi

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

printf 'BATTERY_THRESH="%s"\n' "$BATTERY_THRESH" > "$result"
printf 'CPU_THRESH="%s"\n' "$CPU_THRESH" >> "$result"
printf 'TEMP_UNIT="%s"\n' "$TEMP_UNIT" >> "$result"
printf 'TRACK_LID="%s"\n' "$TRACK_LID" >> "$result"
printf 'TRACK_BRIGHTNESS="%s"\n' "$TRACK_BRIGHTNESS" >> "$result"
printf 'TRACK_WIFI="%s"\n' "$TRACK_WIFI" >> "$result"
printf 'DISCORD_MODE="%s"\n' "$DISCORD_MODE" >> "$result"
printf 'BOT_TOKEN="%s"\n' "$BOT_TOKEN" >> "$result"
printf 'USER_ID="%s"\n' "$USER_ID" >> "$result"
printf 'RAM_THRESH="%s"\n' "$RAM_THRESH" >> "$result"
printf 'DISK_THRESH="%s"\n' "$DISK_THRESH" >> "$result"
printf 'TRACK_POWER="%s"\n' "$TRACK_POWER" >> "$result"
printf 'TRACK_USB="%s"\n' "$TRACK_USB" >> "$result"

sudo updatedb
