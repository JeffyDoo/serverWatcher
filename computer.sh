#!/usr/bin/env bash

infoFile=$(locate -e -i -b "server-info.txt" 2>/dev/null | sed -n 1p)
if [[ -z "$infoFile" ]]; then
	printf "Could not find server-info.txt. Run computerInstaller.sh first.\n"
	exit 1
fi
source "$infoFile"

if [[ "$1" == "watch" ]]; then
	printf "Watching %s for alerts...\n" "$SERVER_IP"
	ssh -o ServerAliveInterval=30 -o ServerAliveCountMax=3 "$SERVER_USER@$SERVER_IP" "touch /tmp/server_alerts.log && tail -n 0 -F /tmp/server_alerts.log" | while IFS= read -r alert; do
		printf "[ALERT] %s\n" "$alert"
		python3 -c "import tkinter as tk, sys; from tkinter import messagebox; r = tk.Tk(); r.withdraw(); messagebox.showwarning('SERVER WATCHER', sys.argv[1])" "$alert" &
	done
elif [[ "$1" == "status" ]]; then
	ssh "$SERVER_USER@$SERVER_IP" "\"$SERVER_DIR/server.sh\" status"
elif [[ "$1" == "lower" && "$2" == "battery" ]]; then
	ssh -t "$SERVER_USER@$SERVER_IP" "sudo \"$SERVER_DIR/server.sh\" lowerBat"
elif [[ "$1" == "lower" && "$2" == "cpu" ]]; then
	ssh -t "$SERVER_USER@$SERVER_IP" "sudo \"$SERVER_DIR/server.sh\" lowerCpu"
else
	printf "Usage: serverWatcher [watch | status | lower battery | lower cpu]\n"
fi
