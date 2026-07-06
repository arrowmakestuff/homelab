# vzdump-hook-script

A simple hook script for Proxmox Backup Server (PBS) automation.

## What it does

- Wakes up the backup server using Wake-on-LAN before a backup job starts.
- Waits until the server becomes available.
- Runs the backup.
- Shuts down the backup server after the job ends or aborts.

## Why use it

Use this script if your PBS is normally powered off and you want Proxmox to start it automatically for backups, then turn it off again when the backup is finished.

## How to use

1. Copy `vzdump-hook-script` to the Proxmox host, usually to `/usr/local/bin/` or your custom scripts folder.
2. Edit the script and set your backup server values:
   - `PBS_MAC` - MAC address of the PBS
   - `PBS_IP` - IP address of the PBS
   - `MAX_ATTEMPTS` - number of wake attempts
   - `TIME_TO_BOOT` - seconds between attempts
3. Ensure required tools are installed on the Proxmox host:
   - `wakeonlan`
   - `ssh`
4. Make the script executable:

   ```bash
   chmod +x /usr/local/bin/vzdump-hook-script
   ```

5. Configure Proxmox to use the script by editing the global vzdump configuration:

   ```bash
   nano /etc/vzdump.conf
   ```

   Add or uncomment this line:
   `script: /usr/local/bin/vzdump-hook-script`

## Notes

- The script uses the `job-init` phase to wake the server before the backup.
- It uses `job-end` and `job-abort` phases to shut the server down after the backup ends.
- **Important:** The Proxmox host must be able to SSH into the backup server **without a password** (using SSH keys). Run `ssh-copy-id root@<PBS_IP>` from the Proxmox host to set this up.

## Example values

```bash
PBS_MAC="AA:BB:CC:DD:EE:FF"
PBS_IP="192.168.1.1"
MAX_ATTEMPTS=5
TIME_TO_BOOT=15
```
