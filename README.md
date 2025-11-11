# Barangay Santol – Document Issuance and Backup System

A transaction‑centric records and document issuance system for Barangay Santol (Silang, Cavite), designed for reliability on limited hardware, with automated local backup and opportunistic cloud sync (Google Drive). This README consolidates the SRS, diagrams, database schema, standards, and development plan to guide implementation.

## Overview
- Scope: Single‑user operation (Barangay Secretary) with System Administrator role for configuration and governance.
- Platform: Desktop/web via XAMPP (PHP + MySQL) on Windows 7+, UI built as a web app; VS Code as primary IDE.
- Key capabilities:
  - Issue and print official barangay documents (Clearance, Residency, Indigency, etc.)
  - Persist issuance records and generated PDFs (versioned artifacts)
  - Automated local backup and cloud sync (retry when online)
  - Search and retrieve past issuances; edit/correct; reprint
  - Reporting: counts per type, monthly logs
  - Secure login; audit trail
  - Soft‑delete and archival (ISO‑friendly, no hard deletes by default)

## Requirements Summary
- Functional Requirements
  1. Input requester details only during issuance
  2. Generate/print official documents
  3. Store digital copy (PDF) + metadata
  4. Retrieve past records
  5. Edit/correct issuance with audit
  6. Automated local backup
  7. Backup status and failure alerts
  8. Cloud backup (Google Drive, encrypted transfer)
  9. Cloud status and alerts
  10. Secure login (Secretary, future roles)
  11. Summary reports (type, monthly)
- Non‑Functional Requirements
  - Fast document generation and record loading
  - User‑friendly UI for non‑technical secretary
  - Backup integrity and reliability
  - Windows 7+, offline‑first with later cloud sync
  - Scalable for future roles
  - Data Privacy Act alignment: per‑transaction PII only
- Constraints & Assumptions
  - Limited desktop hardware; intermittent internet; Google Drive API
  - Secretary has internet at least once a day for cloud sync; data entered is verified

## Conceptual IPO
See `docs/IPO.md` (Mermaid). Inputs: credentials, document type/purpose, requester details, officer‑in‑charge, corrections. Process: authenticate → validate → generate PDF → store issuance → save artifact + hash → auto local backup → opportunistic cloud sync → audit + notifications. Outputs: official PDF, stored record, backup/sync status, audit log, reports.

## Data Flow Diagram (Level 0)
See `docs/DFD-Level-0.md`. Actors: Secretary, System Administrator; externals: Printer, Google Drive API. Processes: Authenticate, Issue/Manage Document, Perform Backup & Cloud Sync, Generate Reports, Manage Users/Roles & Logs, Archive/Restore, Configure Backup/Cloud. Data stores: User Accounts, Issuance Records & Artifacts, System Logs, Backup Archive/Queue, System Settings.

## Use Case Diagram
See `docs/Use-Case.md`. Secretary use cases: Login/Logout, Issue Document (includes Generate PDF, Save Issuance, Queue Local Backup), View/Retrieve Records, Edit/Correct, Reprint, Reports, View Backup Status, Configure Backup/Connect GDrive. Admin use cases: Manage Users & Roles, View/Audit Logs, Archive/Restore Document, Manage Templates, Configure Retention Policy, Configure Backup.

## Class Diagram
See `docs/Class-Diagram.md`. Key classes: User, DocumentIssuanceRecord, DocumentArtifact (composition), BackupLog, ActivityLog; services: AuthService, PdfService, IssuanceService, BackupService, CloudSyncService, DocumentRepository, ReportService, AdminService.

## Sequence Diagrams
- Issuance: `docs/Sequence-Issuance.md` (login → create → PDF → save → local backup → cloud sync with retry)
- Edit/Reprint: `docs/Sequence-Edit-Reprint.md` (artifact versioning + backup/sync)

## Database Schema
- SQL: `docs/database-schema.sql`
- Docs: `docs/Database-Schema.md`
- Highlights
  - Users with roles and activation flag
  - Documents with status lifecycle (ISSUED, CORRECTED, REPRINTED, CANCELLED, ARCHIVED), archived_at/by, deleted_at
  - Versioned artifacts with file hash and cloud sync status
  - Backup logs (type/scope/status/error) and activity logs (action_code enums)
  - Optional residents table for convenience with purge‑friendly `retain_until`
  - System settings and integration tokens for admin‑managed configuration
  - Views: `view_active_documents`, `view_archived_documents`, `view_pending_cloud_sync`, `view_monthly_issuance`

## Backup & Cloud Sync Strategy
- Local backup runs automatically after each issuance and on reprint/correction; logs every attempt.
- Cloud sync uploads artifacts when connectivity is available; failures remain queued with status=PENDING/FAILED and are retried.
- Transport security: TLS via Google API; encrypt archives (AES‑256) before upload.
- Integrity: file_hash stored per artifact; periodic verification supported.

## Privacy & Compliance
- Data Privacy Act alignment: No master resident registry required. PII is captured per transaction and persisted minimally for legal audit (snapshots in `documents`).
- Soft delete/archival: default operations avoid hard deletes. Admin can archive/restore; retention policies govern eventual purges.
- Access control: login with hashed passwords; use role checks for Admin operations; minimize PII in logs.

## Development Platform & Tools
- OS: Windows 7+ (target desktop environment)
- IDE: VS Code
- Runtime: XAMPP (Apache, PHP 7.3+ compatible with Win7, MySQL/InnoDB)
- Libraries (proposed):
  - PDF generation: mPDF or TCPDF for PHP; consider wkhtmltopdf if HTML templates
  - Google Drive: Google API PHP Client (TLS 1.2 support required)
  - Password hashing: password_hash (bcrypt) or libsodium/Argon2 if supported
- Diagramming: Mermaid (rendered via mermaid-cli)
- Version control: Git

## Project Timeline (Aligned 10‑Week Plan)
- Week 1–2: Done (Orientation, Requirements)
- Week 3–4: Conceptual + Detailed Design (IPO, DFD L0, ERD, Use Case, Class, Sequence; finalize DB schema; wireframes)
- Week 5: Front‑end scaffold (Bootstrap, layout, forms, template previews)
- Week 6: Back‑end setup (PHP–MySQL connectivity, repos/services, CRUD)
- Week 7: Core modules (Issuance + PDF + Artifact versioning, Backup, Cloud Sync, Auth, Reports)
- Week 8: Integration & Prototype Testing (unit tests, offline/online scenarios)
- Week 9: System Testing & ISO 25010 evaluation + UAT
- Week 10: Finalization, documentation, packaging, defense

## Architecture Notes
- Pattern: Layered (Controllers/Routes → Services → Repositories → DB). Keep PdfService and Backup/Cloud services injectable.
- Templates: store under DocumentRepository (category='template'); checksum for drift control.
- File storage: Use relative paths; abstract via a storage service to allow future move to different directory or object store.
- Error handling: Centralized error/logging; surface user‑friendly backup/sync status on UI.

## API/Module Contracts (sketch)
- IssuanceService
  - createIssuance(data) → {documentId, artifactId}
  - editIssuance(id, reason) → {documentId, artifactId}
  - reprint(id) → {artifactId}
  - archive(id, byUser) / restore(id, byUser)
- BackupService
  - queueLocal(artifact) → void
  - performLocalBackup(artifact) → bool
  - configure(settings) → void
- CloudSyncService
  - upload(artifact) → bool
  - retryQueued() → {processed, failed}

## Coding Guidelines
- Use prepared statements/parameterized queries; never interpolate SQL.
- Validate inputs; server‑side enforce required fields by doc type.
- Hash passwords with password_hash (bcrypt) or Argon2 if available.
- Centralize enums (status, action codes) to avoid divergence between DB and app.
- Log actions with action_code and entity references; avoid writing PII to logs.

## How to Run (initial)
1. Install XAMPP and start Apache + MySQL
2. Create DB
   - Import `docs/database-schema.sql` via phpMyAdmin or mysql CLI
3. Configure application settings (to be implemented)
   - Insert baseline rows into `system_settings` (backup path, retention days, cloud folder id)
   - Set up Google Drive credentials; store token in `integration_tokens` (encrypted by app)
4. Templates
   - Upload initial templates to `document_repository` (category='template')

## Try It (diagram rendering)
```powershell
# From repository root (Windows PowerShell)
# Requires mermaid-cli installed globally
mmdc -i "docs/diagrams/use-case.mmd" -o "docs/diagrams/use-case.png" -b white -s 1.2
mmdc -i "docs/diagrams/dfd-level-0.mmd" -o "docs/diagrams/dfd-level-0.png" -b white -s 1.2
mmdc -i "docs/diagrams/class-diagram.mmd" -o "docs/diagrams/class-diagram.png" -b white -s 1.2
```

## Next Steps
- Seed initial admin/secretary users (bcrypt), baseline `system_settings`
- Build minimal PHP skeleton (routing, service wiring, PDO or mysqli)
- Implement Issuance → PDF → Artifact → Backup → Sync happy path
- Add UI for backup status and admin settings

This document is the authoritative guide for implementation and review; updates here should reflect any scope or design revisions during development.
