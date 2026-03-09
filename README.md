# 🛡️ Bash System Administration Scripts

A collection of Bash scripts for incremental backups, system monitoring and log rotation, automated via systemd services and timers.

---

## 📁 Project Structure

```
.
├── scripts/
│   ├── backup.sh          # Incremental backup with sha256 verification
│   ├── monitor.sh         # System monitoring and anomaly detection
│   ├── rotate-logs.sh     # Log compression and rotation
│   └── lib.sh             # Shared functions library
├── systemd/
│   ├── backup.service     # systemd service for backup.sh
│   ├── backup.timer       # systemd timer (Mon–Fri at 21:00)
│   ├── monitor.service    # systemd service for monitor.sh
│   └── monitor.timer      # systemd timer (every hour)
├── backups/               # Backup destination (auto-created)
└── logs/                  # Log files (auto-created)
```

---

## 📄 Script Descriptions

### `lib.sh` — Shared Functions Library
Not executed directly. Loaded by the other scripts via `source`. Provides:
- **`log_msg`** — Writes a timestamped, color-coded message to both the terminal and a log file. Supports levels: `INFO`, `WARN`, `ERROR`, `OK`.
- **`check_command`** — Verifies that a given command is installed and available in `$PATH`.

---

### `backup.sh` — Incremental Backup Script
Performs an incremental backup from a source directory to a destination using `rsync`. Supports a dry-run simulation mode and generates `sha256` hashes of all copied files as verification evidence.

**Usage:**
```bash
./backup.sh -o <source> -d <destination> -l <log_file> [--dry-run]
```

| Flag | Description |
|------|-------------|
| `-o` | Source directory to back up |
| `-d` | Destination directory for the backup |
| `-l` | Log file path |
| `--dry-run` | Simulates the backup without copying anything |
| `-h` | Shows help and exits |

**Features:**
- Lock file mechanism (`/tmp/backup.lock`) to prevent concurrent executions.
- Uses `rsync -av --delete` to mirror the source, preserving permissions and timestamps.
- Generates a `hashes_sha256.txt` file in the destination (skipped in dry-run mode).
- All output is logged with timestamps and severity levels.

---

### `monitor.sh` — System Monitoring Script
Checks the health of the system and logs any anomalies. Monitors disk usage, CPU usage, RAM usage, and failed SSH authentication attempts.

**Usage:**
```bash
./monitor.sh -l <log_file>
```

| Flag | Description |
|------|-------------|
| `-l` | Log file path |
| `-h` | Shows help and exits |

**Default thresholds:**

| Resource | Threshold |
|----------|-----------|
| Disk | 80% |
| CPU | 90% |
| Memory | 90% |

**Features:**
- Checks all mounted partitions via `df`.
- Calculates real CPU usage from `top`.
- Checks RAM usage via `free`.
- Counts failed password attempts from `/var/log/auth.log` and warns if more than 10 are found.
- Sends warnings to the system log via `logger`.

---

### `rotate-logs.sh` — Log Rotation Script
Compresses all `.log` files in a given directory by adding a timestamp to the filename and clearing the original. Deletes compressed logs older than a configurable number of days.

**Usage:**
```bash
./rotate-logs.sh -d <log_directory> -l <log_file>
```

| Flag | Description |
|------|-------------|
| `-d` | Directory containing the logs to rotate |
| `-l` | Log file path for the rotation process itself |
| `-h` | Shows help and exits |

**Features:**
- Compresses each `.log` file with `gzip`, appending a `YYYYMMDD_HHMMSS` timestamp.
- Clears (but does not delete) the original log file after compression.
- Automatically removes compressed `.log.gz` files older than **30 days** (configurable via `MAX_DIES`).

---

## ⏰ Systemd Automation

The backup and monitor scripts are automated via systemd service and timer units.

---

### `backup.service` + `backup.timer`
Runs `backup.sh` automatically from Monday to Friday at **21:00**, backing up the user's `prova` directory into `basic-automation/backups/`.

- **Type:** `oneshot` — systemd launches the script and waits for it to finish.
- **Schedule:** `Mon-Fri 21:00:00`
- **Persistent:** if the system was off at the scheduled time, the job runs on next boot.
- **Output:** both stdout and stderr are forwarded to the systemd journal (`journalctl`).

---

### `monitor.service` + `monitor.timer`
Runs `monitor.sh` automatically **every hour**, logging results to `basic-automation/logs/monitor.log`.

- **Type:** `oneshot` — systemd launches the script and waits for it to finish.
- **Schedule:** `hourly`
- **Persistent:** if the system was off at the scheduled time, the job runs on next boot.
- **Output:** both stdout and stderr are forwarded to the systemd journal (`journalctl`).

---

### Installing the systemd Units

Before installing, replace all occurrences of `**USER**` in the `.service` files with your actual username:

```bash
sed -i 's/\*\*USER\*\*/your_username/g' systemd/backup.service
sed -i 's/\*\*USER\*\*/your_username/g' systemd/monitor.service
```

Then copy the units and enable them:

```bash
# Copy unit files
sudo cp systemd/*.service /etc/systemd/system/
sudo cp systemd/*.timer   /etc/systemd/system/

# Reload systemd
sudo systemctl daemon-reload

# Enable and start timers
sudo systemctl enable --now backup.timer
sudo systemctl enable --now monitor.timer
```

**Check timer status:**
```bash
systemctl list-timers --all
```

**Check logs via journal:**
```bash
journalctl -u backup.service
journalctl -u monitor.service
```

---

## ⚙️ Requirements

- **Bash** 4.0+
- **rsync** (for `backup.sh`)
- **gzip** (for `rotate-logs.sh`)
- **bc** (for CPU calculation in `monitor.sh`)
- **sha256sum** (for hash generation in `backup.sh`)
- **systemd** (for timer-based automation)
- All scripts must be in the same directory as `lib.sh`

---

## 🚀 Quick Start (manual execution)

```bash
# Clone the repository and make scripts executable
chmod +x scripts/*.sh

# Run a backup (dry-run first to test)
./scripts/backup.sh -o /data/source -d /data/backup -l logs/backup.log --dry-run

# Run a real backup
./scripts/backup.sh -o /data/source -d /data/backup -l logs/backup.log

# Monitor the system
./scripts/monitor.sh -l logs/monitor.log

# Rotate logs
./scripts/rotate-logs.sh -d logs/ -l logs/rotate.log
```

---

## 📝 Log Format

All scripts produce logs in the following format:

```
[YYYY-MM-DD HH:MM:SS] [LEVEL] message
```

Example:
```
[2026-03-09 14:32:01] [INFO]  ===== BACKUP START =====
[2026-03-09 14:32:01] [INFO]  Source: /home/**USER**/**DIR**
[2026-03-09 14:32:02] [OK]    rsync completed successfully
[2026-03-09 14:32:03] [OK]    Hashes saved to: /home/**USER**/basic-automation/backups/hashes_sha256.txt
[2026-03-09 14:32:03] [INFO]  ===== BACKUP END (SUCCESSFUL) =====
```

---

## 🔒 Security Notes

- The backup destination directory is created with `chmod 700` (owner access only).
- The `hashes_sha256.txt` file is created with `chmod 600` (owner read/write only).
- The lock file at `/tmp/backup.lock` prevents simultaneous backup executions.
- systemd services run as a non-root user (`**USER**`) for least-privilege execution.
