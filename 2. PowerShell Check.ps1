Run powershell security check
.\security-check.ps1
This creates a timestamped folder logs_YYYYMMDD_HHMMSS\ containing:

logs_20250318_143022/
├── firewall-status.csv
├── antivirus-status.csv
├── defender-status.csv
├── process-logs.csv
├── network-connections.csv
├── failed-logins.csv
├── scheduled-tasks.csv
└── startup-items.csv
