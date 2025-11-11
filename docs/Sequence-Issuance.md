# Sequence Diagram – Issue Document

This sequence captures the end-to-end issuance flow: authentication, data capture, PDF generation, record persistence, automated local backup, and opportunistic cloud sync.

```mermaid
%% Rendered from docs/diagrams/sequence-issuance.mmd
sequenceDiagram
    autonumber
    actor Secretary
    participant UI as User Interface
    participant Auth as AuthService
    participant Iss as IssuanceService
    participant PDF as PdfService
    participant FS as FileSystem
    participant Repo as DB/Repository
    participant Bkp as BackupService
    participant Cloud as CloudSyncService

    Secretary->>UI: Login(username, password)
    UI->>Auth: authenticate(credentials)
    Auth-->>UI: auth result
    UI-->>Secretary: login success

    Note over Secretary,UI: Start issuance
    Secretary->>UI: Enter requester details, type, purpose
    UI->>Iss: createIssuance(data)
    Iss->>PDF: generate(issuance draft)
    PDF-->>Iss: PDF bytes/path
    Iss->>FS: save PDF artifact
    FS-->>Iss: path + fileHash
    Iss->>Repo: save IssuanceRecord + Artifact(meta)
    Repo-->>Iss: confirm IDs
    Iss-->>UI: issuance created + artifact path
    UI-->>Secretary: show preview/print

    UI->>Bkp: queueLocal(artifact)
    Bkp->>FS: copy to backup location
    FS-->>Bkp: copy OK
    Bkp->>Repo: record BackupLog(status=SUCCESS)
    Repo-->>Bkp: logged
    Bkp->>Cloud: upload(artifact)  
    Note over Cloud: If offline, enqueue and retry when online
    Cloud-->>Bkp: result (SUCCESS/FAILED)
    Bkp->>Repo: update BackupLog + Artifact.syncStatus
    Repo-->>Bkp: updated
    Bkp-->>UI: backup status / alerts
    UI-->>Secretary: notify backup/cloud status

    Note over Secretary,Cloud: End of issuance flow
```
