# Sequence Diagram – Edit/Correct & Reprint Issuance

Captures two extension flows of the base Issue Document use case: applying a correction (status changes to CORRECTED, new artifact version) and reprinting (new artifact version without modification). Both trigger local backup and cloud sync attempts.

```mermaid
%% Rendered from docs/diagrams/sequence-edit-reprint.mmd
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

    Note over Secretary,UI: Edit / Correction Flow
    Secretary->>UI: Open issuance(docId)
    UI->>Repo: fetch IssuanceRecord + artifacts
    Repo-->>UI: record + current artifact
    Secretary->>UI: Submit correction(reason)
    UI->>Iss: editIssuance(docId, reason)
    Iss->>Repo: update IssuanceRecord(status=CORRECTED, reason)
    Repo-->>Iss: updated
    Iss->>PDF: generate(updated data)
    PDF-->>Iss: new PDF bytes
    Iss->>FS: save new artifact (version+1)
    FS-->>Iss: path + hash
    Iss->>Repo: insert DocumentArtifact(version+1, syncStatus=PENDING)
    Repo-->>Iss: artifactId
    Iss-->>UI: correction applied
    UI->>Bkp: queueLocal(new artifact)
    Bkp->>FS: copy to backup location
    FS-->>Bkp: copy OK
    Bkp->>Repo: record BackupLog
    Repo-->>Bkp: logged
    Bkp->>Cloud: upload(new artifact)
    Cloud-->>Bkp: result
    Bkp->>Repo: update Artifact.syncStatus
    Repo-->>Bkp: updated
    Bkp-->>UI: status
    UI-->>Secretary: show updated & backup status

    Note over Secretary,UI: Reprint Flow (no correction)
    Secretary->>UI: Request reprint(docId)
    UI->>Iss: reprint(docId)
    Iss->>Repo: fetch IssuanceRecord
    Repo-->>Iss: record
    Iss->>PDF: generate(existing data)
    PDF-->>Iss: PDF bytes
    Iss->>FS: save new artifact (version+1)
    FS-->>Iss: path + hash
    Iss->>Repo: insert DocumentArtifact(version+1)
    Repo-->>Iss: artifactId
    Iss-->>UI: reprint artifact ready
    UI->>Bkp: queueLocal(artifact)
    Bkp->>Cloud: upload(artifact)
    Cloud-->>Bkp: result
    Bkp-->>UI: sync status
    UI-->>Secretary: print dialog
```
