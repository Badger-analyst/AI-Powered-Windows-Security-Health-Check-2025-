#Run ai analysis
pip install -r requirements.txt
python analyze-logs.py

Review results
logs_20250318_143022/
├── anomalies-processes.csv   ← ML-flagged + rule-hit processes
├── anomalies-network.csv     ← C2/RAT port connections
├── anomalies-startup.csv     ← Suspicious registry startup items
└── security-report.md        ← Human-readable summary with risk score
