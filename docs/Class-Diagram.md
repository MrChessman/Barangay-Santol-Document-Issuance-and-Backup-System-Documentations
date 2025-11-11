# Class Diagram – Barangay Santol Document Issuance System

This UML-style class diagram reflects the Option B data and service architecture: transaction-centric issuance records, versioned artifacts, backup and cloud sync services, and audit/reporting.

```mermaid
%% Rendered from docs/diagrams/class-diagram.mmd
classDiagram
  class User {
    +int userId
    +string username
    +string passwordHash
    +string fullName
    +string role
    +bool isActive
    +datetime lastLogin
    +login(username, password) bool
    +logout() void
  }
  class DocumentIssuanceRecord {
    +int documentId
    +string requesterName
    +string requesterAddress
    +string purpose
    +string purposeCategory
    +string documentType
    +string orNumber
    +string status
    +string correctionReason
    +datetime issuanceDateTime
    +create() void
    +edit(correctionReason) void
    +reprint() void
  }
  class DocumentArtifact {
    +int artifactId
    +int versionNumber
    +string fileName
    +string filePath
    +string fileHash
    +string cloudFileId
    +string syncStatus
  }
  class BackupLog {
    +int backupId
    +string backupType
    +string backupScope
    +string status
    +string errorMessage
    +datetime startedAt
    +datetime endedAt
  }
  class ActivityLog {
    +int logId
    +string actionCode
    +string entityType
    +int entityId
    +string remarks
    +datetime timestamp
  }
  class AuthService {
    +login(username, password) bool
  }
  class PdfService {
    +generate(issuance: DocumentIssuanceRecord) string
  }
  class BackupService {
    +queueLocal(artifact: DocumentArtifact) void
    +performLocalBackup(artifact: DocumentArtifact) bool
    +recordLog(log: BackupLog) void
  }
  class CloudSyncService {
    +upload(artifact: DocumentArtifact) bool
    +retryQueued() void
  }
  class IssuanceService {
    +createIssuance(data) DocumentIssuanceRecord
    +reprint(documentId) DocumentArtifact
    +editIssuance(documentId, correctionReason) DocumentIssuanceRecord
  }
  class ReportService {
    +getSummaryByType(month) Map
    +getMonthlyIssuanceLog(month) List
  }
  User "1" --> "0..*" DocumentIssuanceRecord : issued_by
  DocumentIssuanceRecord "1" *-- "0..*" DocumentArtifact : contains
  User "1" --> "0..*" DocumentArtifact : added_by
  User "1" --> "0..*" BackupLog : triggered_by
  User "1" --> "0..*" ActivityLog : performs
  BackupService --> BackupLog : writes
  CloudSyncService --> BackupLog : updates
  IssuanceService --> DocumentIssuanceRecord : manages
  IssuanceService --> DocumentArtifact : creates
  IssuanceService ..> PdfService : uses
  IssuanceService ..> BackupService : uses
  BackupService ..> CloudSyncService : uses
  ReportService ..> DocumentIssuanceRecord : reads
  ReportService ..> ActivityLog : reads
  AuthService ..> User : verifies
```

Legend
- Association (solid arrow): semantic link (e.g., User issued_by DocumentIssuanceRecord)
- Composition (*--): Issuance owns artifacts; if issuance deleted, artifacts removed
- Dependency (..>): uses at runtime without ownership
- Multiplicities: "1" single instance; "0..*" many; owned artifacts may have multiple versions.

Future Extensions
- Add Role/Permission class if multi-user introduced.
- Introduce SchedulerService for retrying cloud sync.
- Add ValidationService if field rules grow.

If you want a PNG/SVG export, run Mermaid CLI (already installed). I can run those commands for you on request.
