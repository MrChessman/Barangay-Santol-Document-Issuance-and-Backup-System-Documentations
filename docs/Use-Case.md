# Use Case Diagram

This diagram captures functional scope for the Barangay Santol Document Issuance & Backup System (Week 4). It reflects requirement constraints: single current actor (Secretary) plus an internal scheduler that triggers cloud sync when internet becomes available.

```mermaid
%% Rendered from docs/diagrams/use-case.mmd
flowchart LR
  SEC([Barangay Secretary]):::actor
  SCH([System Scheduler]):::actor

  subgraph SYS[System Boundary]
    UC_Login((Login)):::uc
    UC_Logout((Logout)):::uc

    UC_Issue((Issue Document)):::uc
    UC_GenPDF((Generate PDF)):::uc
    UC_SaveIss((Save Issuance Record)):::uc
    UC_QueueLocal((Queue Local Backup)):::uc
    UC_Reprint((Reprint Document)):::uc
    UC_Edit((Edit/Correct Issuance)):::uc

    UC_ViewRecords((View/Retrieve Records)):::uc

    UC_Reports((View/Print Reports)):::uc
    UC_Filter((Filter by Date/Type)):::uc
    UC_Export((Export CSV/PDF)):::uc

    UC_BackupStatus((View Backup Status/Alerts)):::uc
    UC_ConfigBackup((Configure Backup Settings)):::uc
    UC_GDriveAuth((Connect Google Drive)):::uc

    UC_CloudSync((Cloud Sync Backup)):::uc
  end

  SEC -- uses --> UC_Login
  SEC -- uses --> UC_Logout
  SEC -- uses --> UC_Issue
  SEC -- uses --> UC_ViewRecords
  SEC -- uses --> UC_Reprint
  SEC -- uses --> UC_Edit
  SEC -- uses --> UC_Reports
  SEC -- uses --> UC_BackupStatus
  SEC -- uses --> UC_ConfigBackup
  SEC -- uses --> UC_GDriveAuth

  SCH -- triggers --> UC_CloudSync

  UC_Issue -- <<include>> --> UC_GenPDF
  UC_Issue -- <<include>> --> UC_SaveIss
  UC_Issue -- <<include>> --> UC_QueueLocal

  UC_Reports -- <<include>> --> UC_Filter
  UC_Reports -- <<include>> --> UC_Export

  UC_Edit -- <<extend>> --> UC_Issue
  UC_Reprint -- <<extend>> --> UC_Issue

  UC_QueueLocal -- <<include>> --> UC_CloudSync

  UC_ConfigBackup -- <<include>> --> UC_GDriveAuth

  classDef actor fill:#f0f8ff,stroke:#1d70b8,stroke-width:1px;
  classDef uc fill:#fff,stroke:#111,stroke-width:1px,rx:40,ry:40;
```

Key Decisions & Traceability
- Issue Document includes Generate PDF, Save Issuance, Queue Local Backup to ensure atomic workflow.
- Edit/Correct and Reprint extend Issue Document because they reuse core issuance steps with altered triggers and audit requirements.
- Cloud Sync is included from Queue Local Backup (opportunistic sync) and can also be triggered by a scheduler when connectivity returns.
- Backup settings and Google Drive connection are separated to future-proof role expansion (e.g., an admin actor later).

If you need a pure UML version exported as an image later, I can add a PlantUML variant.
