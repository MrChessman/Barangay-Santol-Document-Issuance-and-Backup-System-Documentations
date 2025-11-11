# Entity–Relationship Diagram (Option B)

This ERD implements a transaction-centric schema with versioned document artifacts, minimal PII, audit logging, and backup tracking. It aligns with the Data Privacy Act by avoiding a persistent resident master table.

```mermaid
%% Rendered from docs/diagrams/erd.mmd
erDiagram
    USER ||--o{ DOCUMENT_ISSUANCE_RECORD : "issued_by"
    DOCUMENT_ISSUANCE_RECORD ||--o{ DOCUMENT_ARTIFACT : "has"
    USER ||--o{ DOCUMENT_ARTIFACT : "added_by"
    USER ||--o{ BACKUP_LOG : "triggered_by"
    USER ||--o{ ACTIVITY_LOG : "performs"

    USER {
        int User_ID PK
        string Username "UNIQUE"
        string Password_Hash
        string Full_Name
        string Role
        boolean Is_Active
        datetime Last_Login
        datetime Created_At
        datetime Updated_At
    }

    DOCUMENT_ISSUANCE_RECORD {
        int Document_ID PK
        string Requester_Name
        string Requester_Address "nullable"
        string Purpose
        string Purpose_Category "nullable"
        string Document_Type
        string OR_Number "nullable, unique when present"
        string Status "ENUM: ISSUED|CANCELLED|REPRINTED|CORRECTED"
        string Correction_Reason "nullable"
        int Issued_By FK "-> USER.User_ID"
        datetime Issuance_DateTime
        datetime Created_At
        datetime Updated_At
    }

    DOCUMENT_ARTIFACT {
        int Artifact_ID PK
        int Document_ID FK "-> DOCUMENT_ISSUANCE_RECORD.Document_ID"
        int Version_Number
        string File_Name
        string File_Path
        string File_Hash
        string Cloud_File_ID "nullable"
        string Sync_Status "ENUM: PENDING|SYNCED|FAILED"
        int Added_By FK "-> USER.User_ID"
        datetime Added_At
    }

    BACKUP_LOG {
        int Backup_ID PK
        string Backup_Type "ENUM: LOCAL|CLOUD"
        string Backup_Scope "ENUM: AutoPerIssuance|ScheduledBatch"
        string Status "ENUM: SUCCESS|FAILED|PENDING"
        string Error_Message "nullable"
        datetime Started_At
        datetime Ended_At
        int Triggered_By FK "nullable -> USER.User_ID"
    }

    ACTIVITY_LOG {
        int Log_ID PK
        int User_ID FK "-> USER.User_ID"
        string Action_Code "ENUM: LOGIN|ISSUE_CREATE|ISSUE_EDIT|ISSUE_REPRINT|BACKUP_START|BACKUP_SUCCESS|BACKUP_FAIL|CLOUD_SYNC_SUCCESS|CLOUD_SYNC_FAIL|REPORT_VIEW"
        string Entity_Type "nullable"
        int Entity_ID "nullable"
        string Remarks "nullable"
        datetime Timestamp
    }
```

Notes
- Artifact versioning: Each reprint/correction can create a new artifact row with a higher Version_Number.
- Integrity: File_Hash supports integrity checks and report reproducibility.
- Backup tracking: BACKUP_LOG captures both local and cloud attempts, including timing and errors.
- Constraints to enforce in SQL:
  - USER.Username UNIQUE
  - DOCUMENT_ISSUANCE_RECORD.OR_Number UNIQUE WHERE NOT NULL
  - Foreign keys for all FK fields with ON UPDATE CASCADE, ON DELETE RESTRICT.

If you need a simplified variant (File_Path directly on issuance and no artifact table), say so and I’ll add an Option A diagram alongside this one.
