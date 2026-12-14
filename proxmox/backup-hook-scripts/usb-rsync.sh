#!/bin/bash

SYNC_PAIRS=(
    "/mnt/pve/internal-hdd/dump -> /mnt/pve/external-hdd/dump"
    "/mnt/pve/internal-hdd/private/samba -> /mnt/pve/external-hdd/private/samba-backup"
)

REQUIRED_MOUNTS=(
    "/mnt/pve/external-hdd"
)

EXCLUDES=(
    ""
)

RSYNC_FLAGS=(-av --delete)

# -- Functions ---

writeLog() {
    echo "[HOOK-SCRIPT] $@"
}

checkMounts() {
    local mount
    for mount in "${REQUIRED_MOUNTS[@]}"; do
        if ! mountpoint -q "$mount"; then
            writeLog "Mountpoint $mount is not mounted! Aborting sync..."
            return 1
        fi
    done
    return 0
}

syncPair() {
    local pair="$1"

    if [[ "$pair" != *" -> "* ]]; then
        writeLog "Invalid sync pair format (expected 'SRC -> DST'): $pair"
        return 1
    fi

    # Split pair and normalize trailing slashes so rsync always mirrors directory contents
    local src="${pair%% -> *}"
    local dst="${pair#* -> }"
    src="${src%/}/"
    dst="${dst%/}/"

    if [ ! -d "$src" ]; then
        writeLog "Source directory does not exist, skipping: $src"
        return 1
    fi

    mkdir -p "$dst"

    local exclude_args=()
    local item
    for item in "${EXCLUDES[@]}"; do
        exclude_args+=(--exclude="$item")
    done

    writeLog "Syncing: $src -> $dst"
    rsync "${RSYNC_FLAGS[@]}" "${exclude_args[@]}" "$src" "$dst"
}

runAllSyncs() {
    if ! checkMounts; then
        return 1
    fi

    local pair
    for pair in "${SYNC_PAIRS[@]}"; do
        syncPair "$pair"
    done
}

# --- Script ---

STATUS="$1"

if [ "$STATUS" == "job-end" ]; then
    writeLog "Backup job finished, starting rsync tasks..."
    if runAllSyncs; then
        writeLog "All rsync tasks completed successfully."
    else
        writeLog "Rsync finished with warnings or skipped due to missing mount."
    fi
fi

exit 0