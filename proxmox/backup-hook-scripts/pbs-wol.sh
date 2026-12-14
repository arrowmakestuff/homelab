#!/bin/bash

PBS_MAC="AA:BB:CC:DD:EE:FF" # MAC address of the PBS you use for backup
PBS_IP="192.168.1.1"    # IP address of the PBS you use for backup
MAX_ATTEMPTS=5    # Maximum number of attempts to wake up the PBS
TIME_TO_BOOT=15    # Time interval in seconds between wake up attempts and checks

# --- Functions ---

writeLog() {
    echo "[HOOK-SCRIPT] $@"
}

isOnline() {
    ping -c1 -W1 "$PBS_IP" &>/dev/null
}

wakeServer(){
    COUNTER=0
        until isOnline; do
            ((COUNTER++))
            if [ "$COUNTER" -gt "$MAX_ATTEMPTS" ]; then
                writeLog "Backup server: $PBS_IP did not turn on after $MAX_ATTEMPTS attempts!"
                exit 1
            fi
            writeLog "Waking Up: sending magic packet to $PBS_IP (attempt $COUNTER/$MAX_ATTEMPTS)..."
            wakeonlan "$PBS_MAC" >/dev/null
            sleep "$TIME_TO_BOOT"
        done
        sleep 30 # Wait a bit for the server to be fully ready
}

safeShutdown(){
    sleep 30 # Wait a bit to ensure the backup job has fully completed

    local ACTIVE_TASKS=$(proxmox-backup-manager task list | grep -c "running")
    while [ "$ACTIVE_TASKS" -gt 0 ]; do
        sleep 30
        ACTIVE_TASKS=$(proxmox-backup-manager task list | grep -c "running")
    done
    poweroff < /dev/null
}

shutdownServer(){
    writeLog "Shutting down backup server: $PBS_IP..."

    if isOnline; then
        ssh "root@$PBS_IP" "$(declare -f safeShutdown); safeShutdown" &>/dev/null &
        writeLog "Shutdown command sent to backup server: $PBS_IP"
    else
        writeLog "Backup server: $PBS_IP is already offline..."
    fi
}

# --- Script ---

STATUS="$1"

if [ "$STATUS" == "job-init" ]; then
    writeLog "Backup job is starting..."
    if isOnline; then
        writeLog "Backup server: $PBS_IP is already online, starting backup..."
    else
        wakeServer
    fi
fi

if [ "$STATUS" == "job-end" ] || [ "$STATUS" == "job-abort" ]; then
    writeLog "Backup job is ending..."
    shutdownServer
fi

exit 0