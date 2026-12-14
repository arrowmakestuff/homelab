# Proxmox Backup Hook Scripts

A collection of `vzdump` hook scripts for automating Proxmox VE backup workflows.

## Scripts Overview

### 1. `pbs-wol.sh`

Automates power management for a dedicated Proxmox Backup Server (PBS) that stays powered off between backup windows.

- **Wakes** the backup server via Wake-on-LAN (`job-init`).
- **Waits** until the PBS host responds over the network.
- **Shuts down** the backup server over SSH once the job completes or aborts (`job-end`, `job-abort`).

**Configuration variables:**

- `PBS_MAC` – MAC address of the PBS network interface (e.g. `AA:BB:CC:DD:EE:FF`)
- `PBS_IP` – IP address of the PBS host (e.g. `192.168.1.10`)
- `MAX_ATTEMPTS` – number of boot polling attempts
- `TIME_TO_BOOT` – delay in seconds between attempts

**Requirements:** `wakeonlan`, `ssh`, and passwordless SSH key authentication from Proxmox to PBS (`ssh-copy-id root@<PBS_IP>`).

---

### 2. `usb-rsync.sh`

Mirrors selected local `vzdump` archives and shared data (such as Samba folders) from an internal drive to an external USB drive after a backup job finishes (`job-end`).

- **Safety check:** Verifies that the external drive is actually mounted (`mountpoint -q`) before writing, preventing accidental fills of the root filesystem if the USB cable is disconnected.
- **Mirrored retention:** Uses `rsync --delete` scoped strictly to `vzdump-*-<VMID>-*` archives so old backups are pruned on the USB drive automatically alongside the internal drive.

**Configuration variables:**

[TO BE CONTINUED]

**Requirements:** `rsync`.

---

## Installation & Usage

1. Copy the desired script(s) to `/usr/local/bin/` (or `/var/lib/vz/snippets/`) on the Proxmox host and make them executable:

   ```bash
   chmod +x /usr/local/bin/pbs-wol.sh /usr/local/bin/usb-rsync.sh
   ```

2. Edit the configuration variables at the top of each script to match your environment.

3. Find the target backup job ID in `/etc/pve/jobs.cfg` (e.g. `backup-xxxxxxxx-xxxx`) and attach the hook script per job:

   ```bash
   pvesh set /cluster/backup/<JOB_ID> --script /usr/local/bin/pbs-wol.sh
   pvesh set /cluster/backup/<SECOND_JOB_ID> --script /usr/local/bin/usb-rsync.sh
   ```

> **Note:** Avoid setting `script:` globally in `/etc/vzdump.conf` if you run multiple backup jobs with different targets — a global hook will trigger for every backup job (for example, waking PBS during a local-only USB backup).
