#!/usr/bin/env bash

chmod +x computer.sh

printf "====SERVER WATCHER: COMPUTER INSTALLER====\n\n"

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

if ! python3 -c "import tkinter" 2>/dev/null; then
	printf "Warning: tkinter is not installed, installing it now...\n"
	if [[ -f /etc/os-release ]]; then
		source /etc/os-release
		distro="$ID"
		if [[ "$distro" == "ubuntu" || "$distro" == "debian" || "$distro" == "linuxmint" || "$distro" == "zorin" || "$distro" == "pop" || "$distro" == "kali" || "$distro" == "raspbian" || "$distro" == "elementary" || "$distro" == "mx" || "$distro" == "neon" ]]; then
			sudo apt update -qq && sudo apt install -y -qq python3-tk
		elif [[ "$distro" == "fedora" || "$distro" == "rhel" || "$distro" == "centos" || "$distro" == "rocky" || "$distro" == "almalinux" || "$distro" == "nobara" ]]; then
			sudo dnf install -y -q python3-tkinter
		elif [[ "$distro" == "arch" || "$distro" == "manjaro" || "$distro" == "endeavouros" || "$distro" == "garuda" || "$distro" == "cachyos" ]]; then
			sudo pacman -Sy --noconfirm --needed tk
		elif [[ "$distro" == "opensuse-tumbleweed" || "$distro" == "opensuse-leap" || "$distro" == "sles" ]]; then
			sudo zypper install -y -q python3-tk
		elif [[ "$distro" == "alpine" ]]; then
			sudo apk add --no-cache py3-tkinter
		elif [[ "$distro" == "void" ]]; then
			sudo xbps-install -Sy python3-tkinter
		else
			printf "Please install python3-tk manually.\n"
		fi
	fi
fi

name="server-info.txt"
result=$(locate -e -i -b "$name" 2>/dev/null | sed -n 1p)
if [[ -z "$result" ]]; then
	read -rp "Could not find $name. Update database and search again? (y/n) " update
	if [[ "${update,,}" == "y" ]]; then
		sudo updatedb
		result=$(locate -e -i -b "$name" 2>/dev/null | sed -n 1p)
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

read -rp "Server username: " SERVER_USER
read -rp "Server IP: " SERVER_IP
read -rp "Server-Watcher folder path on server (e.g. /home/user/Server-Watcher): " SERVER_DIR

printf 'SERVER_IP="%s"\n' "$SERVER_IP" > "$result"
printf 'SERVER_USER="%s"\n' "$SERVER_USER" >> "$result"
printf 'SERVER_DIR="%s"\n' "$SERVER_DIR" >> "$result"

sudo updatedb

read -rp "Install globally so you can run 'serverWatcher' from anywhere? (y/n) " installGlobal
if [[ "${installGlobal,,}" == "y" ]]; then
	sudo cp computer.sh /usr/local/bin/serverWatcher
	sudo chmod +x /usr/local/bin/serverWatcher
fi

printf "Done! Run 'serverWatcher watch' or 'serverWatcher status' to test.\n"
