# Data Flow Diagram – Level 0

This DFD Level 0 models the high-level data movement for the Barangay Santol Document Issuance and Backup System, aligned with the Week 2 requirements (transaction-centric data, automated local backup, and opportunistic cloud sync).

```mermaid
%% Sourced from docs/diagrams/dfd-level-0.mmd
flowchart LR
  SEC([Secretary])
  P1[[1.0 Authenticate User]]
  P2[[2.0 Issue / Manage Document]]
  P3[[3.0 Perform Backup & Cloud Sync Queue]]
  P4[[4.0 Generate Reports]]
  P5[[5.0 Manage Logs & Access]]
  D1[(D1 User Account Data)]
  D2[(D2 Issuance Records & Artifacts)]
  D3[(D3 System Logs)]
  D4[(D4 Backup Archive / Sync Queue)]
  PRN([Printer])
  CLOUD[(Google Drive API)]

  SEC -- Login Credentials --> P1
  P1 -- Access Granted --> SEC
  P1 -- Validate / Read --> D1

  SEC -- Document Request + Requester Details --> P2
  P2 -- Store Document Data --> D2
  P2 -- Retrieve for Reprint/Edit --> D2
  P2 -- Log Actions --> D3
  P2 -- Print Command --> PRN
  PRN -- Printed Output --> SEC

  P3 -- Read Issuance Metadata & Artifacts --> D2
  P3 -- Write Backup Data / Queue --> D4
  P3 -- Log Backup Events --> D3
  P3 -- Status / Alerts --> SEC
  P3 -- Encrypted Upload --> CLOUD
  CLOUD -- Sync Result / Error --> P3

  SEC -- View Logs / Reports --> P4
  P4 -- Read Stats --> D2
  P4 -- Read Logs --> D3
  P4 -- Reports / Insights --> SEC

  SEC -- (Future) Manage Users & Logs --> P5
  P5 -- Update / Read --> D1
  P5 -- Read / Purge --> D3

  classDef external fill:#f0f8ff,stroke:#1d70b8,stroke-width:1px;
  class SEC,PRN,CLOUD external;
```

Alignment notes
- Privacy: No standalone resident master table; issuance-only details flow through Process 2.0 and persist as Issuance Records in D2.
- Backup: Process 3.0 performs automated local backup to D4 and queues for cloud sync; encrypted upload via Google Drive API with retry behavior represented.
- Reports: Process 4.0 reads from D2 (issuance stats) and D3 (audit/system logs); earlier versions that wrote “document stats” to logs have been corrected.
- Scope: Only the Secretary is an external actor for MVP. "Manage Logs & Access" (5.0) is included for future expansion but can be hidden if your current scope restricts to a single user.

If you want a PNG/SVG export committed too, I can add a rendered image next.