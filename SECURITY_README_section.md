# 🛡️ AI-Powered Windows Security Health Check (2026)

> Combining **Cisco Cybersecurity Essentials** skills with **Machine Learning (scikit-learn)**  
> to produce a practical, SOC-ready security audit tool for Windows 10/11.

---

## 🏗️ Component: Data Labeling & Classification

> **Purpose:** Transform raw Windows security telemetry into a structured, labeled dataset  
> that trains the ML engine to classify threats, flag misconfigurations, and  
> prioritise remediation — automatically.

---

## 1. 🗂️ Defined Security Check Categories

Rooted in **Cisco Cybersecurity Essentials** principles, every security finding collected from Windows 10/11 endpoints was assigned to one of the following categories:

| Category Code | Check Type                  | Windows Telemetry Source                              |
|---------------|-----------------------------|-------------------------------------------------------|
| `SEC-FW`      | Firewall & Network Defence  | Windows Defender Firewall state, inbound/outbound rules |
| `SEC-AV`      | Antivirus & Threat Protection | Windows Security Center, Defender real-time status  |
| `SEC-UPD`     | Patch & Update Compliance   | Windows Update, WSUS, pending KB articles            |
| `SEC-UAC`     | User Account Control        | UAC policy level, admin privilege audit              |
| `SEC-CRED`    | Credential & Account Security | Password policy, guest account, default admin status |
| `SEC-ENC`     | Encryption & Data Protection | BitLocker drive status, TPM chip state               |
| `SEC-LOG`     | Audit Logging & Monitoring  | Event log retention, audit policy, SIEM readiness    |
| `SEC-NET`     | Network Configuration       | Open ports, SMBv1 status, RDP exposure               |
| `SEC-APP`     | Application Control         | AppLocker policy, unsigned software, startup items   |
| `SEC-BOOT`    | Boot & Firmware Integrity   | Secure Boot, UEFI settings, boot sequence            |

---

### Severity Levels

Each finding was assigned a severity level aligned with **NIST SP 800-30** risk tiers
and Cisco's threat prioritisation framework:

| Severity | Label       | SOC Response Time | Criteria                                                        |
|----------|-------------|-------------------|-----------------------------------------------------------------|
| `SEV-1`  | Critical    | Immediate         | Active exploit risk, system fully exposed, no defence layer     |
| `SEV-2`  | High        | < 4 hours         | Major misconfiguration, significant attack surface open         |
| `SEV-3`  | Medium      | < 24 hours        | Partial gap, defence-in-depth weakened but not broken           |
| `SEV-4`  | Low         | < 72 hours        | Minor deviation from hardening baseline, low exploit likelihood |
| `SEV-5`  | Informational | Next cycle      | Best-practice gap, no immediate risk                            |

---

## 2. 📏 Labeling Rules for Security Classification

Rule-based labeling was applied to every collected Windows security check **before**
feeding findings into the scikit-learn pipeline. This ensures the ML model learns
from clean, consistent ground truth — not noisy, ambiguous inputs.

### Core Labeling Logic

```python
# Firewall
IF windows_firewall_enabled == False
    → category = SEC-FW, severity = SEV-1

IF firewall_inbound_rule CONTAINS ["allow all", "any → any"]
    → category = SEC-FW, severity = SEV-2

# Antivirus
IF defender_realtime_protection == False
    → category = SEC-AV, severity = SEV-1

IF defender_definitions_age_days > 7
    → category = SEC-AV, severity = SEV-2

# Patch Compliance
IF pending_critical_updates > 0 AND days_since_last_patch > 30
    → category = SEC-UPD, severity = SEV-1

IF pending_critical_updates > 0 AND days_since_last_patch <= 30
    → category = SEC-UPD, severity = SEV-2

# Account Security
IF guest_account_enabled == True
    → category = SEC-CRED, severity = SEV-2

IF default_admin_account_active == True
    → category = SEC-CRED, severity = SEV-1

IF password_max_age_days == 0   # password never expires
    → category = SEC-CRED, severity = SEV-3

# Network Exposure
IF smb_v1_enabled == True
    → category = SEC-NET, severity = SEV-1   # EternalBlue vector

IF rdp_exposed_to_internet == True AND nla_enabled == False
    → category = SEC-NET, severity = SEV-1

# Encryption
IF bitlocker_status == "Off" AND drive_type == "System"
    → category = SEC-ENC, severity = SEV-2

# Logging
IF audit_log_max_size_mb < 20
    → category = SEC-LOG, severity = SEV-3

IF security_event_log_enabled == False
    → category = SEC-LOG, severity = SEV-1
```

### Escalation Overrides

| Condition                                       | Override Action              |
|-------------------------------------------------|------------------------------|
| ≥ 3 SEV-1 findings on same endpoint             | Flag endpoint as **CRITICAL HOST** |
| SEV-1 finding on a Domain Controller            | Auto-escalate to **P0 SOC alert**  |
| Firewall OFF + AV OFF simultaneously            | Compound risk → SEV-1 both categories |
| Finding persists across 2+ consecutive audits   | Escalate severity by one level       |

---

## 3. 🗃️ Structuring Raw Telemetry into Labeled Datasets

### Raw Telemetry Schema (Collected from Windows Endpoint)

```
endpoint_id | audit_timestamp | os_version | check_name | raw_value | check_passed
```

### Labeled Dataset Schema (After Processing)

```
endpoint_id | audit_timestamp | os_version | check_name | raw_value |
check_passed | category | severity | risk_score | label_source | label_confidence
```

### Transformation Pipeline

| Step | Action                                              | Tool / Method                    |
|------|-----------------------------------------------------|----------------------------------|
| 1    | Collected raw security check outputs via PowerShell | `subprocess` + `winreg`          |
| 2    | Normalised boolean flags and string values          | `pandas` — dtype standardisation |
| 3    | Applied rule-based labeling logic                   | Python conditional classification |
| 4    | Calculated composite risk score (0–100)             | Weighted severity formula        |
| 5    | Flagged low-confidence labels for human review      | Confidence threshold < 0.80      |
| 6    | Exported final labeled dataset                      | `pandas.to_csv()`                |

### Risk Score Formula

```
risk_score = (SEV-1 count × 40) + (SEV-2 count × 25) +
             (SEV-3 count × 15) + (SEV-4 count × 10) +
             (SEV-5 count × 2)

capped at 100 — endpoint scores ≥ 75 are flagged for immediate SOC review
```

### Dataset Split for ML Training

```
Total Labeled Audit Records : 3,500
├── Training Set             : 2,450  (70%)
├── Validation Set           :   525  (15%)
└── Test Set                 :   525  (15%)
```

---

## 4. 🤖 How Labeled Data Powers the ML Triage Engine

The labeled dataset feeds directly into a **scikit-learn classification pipeline**
that predicts category and severity for new, unseen audit findings in real time.

```
Windows 10/11 Endpoint
        │
        ▼
  PowerShell Security Audit
  (collect raw check values)
        │
        ▼
  Feature Extraction
  (normalise, encode, risk score)
        │
        ▼
  scikit-learn Classifier
  (trained on labeled audit data)
        │
        ▼
  Predicted: Category + Severity
        │
        ▼
  SOC Dashboard / Alert Output
  (remediation priority assigned)
```

### scikit-learn Model Details

| Component         | Choice                                | Rationale                                  |
|-------------------|---------------------------------------|--------------------------------------------|
| Model             | `RandomForestClassifier`              | Handles mixed feature types, interpretable |
| Feature encoding  | `LabelEncoder` + `StandardScaler`     | Normalises severity weights                |
| Multi-output      | `MultiOutputClassifier`               | Predicts category AND severity together    |
| Evaluation metric | `classification_report` (F1, precision, recall) | Imbalanced class handling       |
| Explainability    | `feature_importances_`                | Shows which checks matter most to the model|

### Automation Benefits Unlocked by Labeling

| Benefit                        | Impact                                                  |
|--------------------------------|---------------------------------------------------------|
| ✅ Auto-classification          | No manual triage — findings categorised instantly       |
| ✅ Risk scoring                 | Each endpoint gets a 0–100 SOC risk score automatically |
| ✅ Remediation prioritisation   | SEV-1 items surface first, every time                   |
| ✅ Trend detection              | Labeled history reveals recurring misconfigurations     |
| ✅ Power BI integration         | Labeled fields feed security dashboards directly        |
| ✅ Cisco framework alignment    | Categories map to Cisco Cybersecurity Essentials domains|

---

## 5. 🔗 Cisco Cybersecurity Essentials Alignment

This classification schema directly maps to Cisco's core security domains:

| Cisco Domain              | Mapped Category(ies)        |
|---------------------------|-----------------------------|
| Endpoint Protection       | `SEC-AV`, `SEC-APP`         |
| Network Defence           | `SEC-FW`, `SEC-NET`         |
| Identity & Access         | `SEC-UAC`, `SEC-CRED`       |
| Data Protection           | `SEC-ENC`                   |
| Monitoring & Response     | `SEC-LOG`                   |
| System Hardening          | `SEC-UPD`, `SEC-BOOT`       |

---

## 📁 Repository Structure

```
Neo-Moloi/
├── audit/
│   ├── collect_checks.ps1          # PowerShell telemetry collector
│   └── raw_audit_output.csv        # Unprocessed endpoint findings
├── dataset/
│   ├── security_checks_labeled.csv # Labeled training dataset
│   └── labeling_rules.py           # Rule engine for classification
├── model/
│   ├── train_classifier.py         # scikit-learn training pipeline
│   ├── predict.py                  # Real-time prediction on new audits
│   └── model_report.txt            # Accuracy, F1, classification report
├── dashboard/
│   └── security_health.pbix        # Power BI SOC dashboard
└── README.md
```

---

## 👤 Author

**Neo Moloi (Badger Analyst)**  
Junior Power BI & Security Data Analyst  
Cisco Cybersecurity Essentials | scikit-learn | Windows Security  
[GitHub](https://github.com/Badger-analyst)

---

*Built 2026 — SOC-ready, ML-powered, Cisco-aligned.*
