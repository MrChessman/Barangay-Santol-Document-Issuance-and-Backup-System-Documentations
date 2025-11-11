# Database Schema

Relational schema for the Barangay Records and Document Issuance Management System with Automated Local and Cloud Backup. Designed for MySQL (XAMPP) using InnoDB and `utf8mb4`.

## Design Principles
- Transaction-centric: issued documents and their artifacts are the primary persistent records.
- Minimal PII: resident data optional/ephemeral; snapshots in `documents` preserve audit trail.
- Versioning: `document_artifacts` tracks multiple versions (reprints, corrections).
- Integrity & Audit: `activity_logs`, `backup_logs` provide traceability and operational health.
- Extensibility: roles can be expanded beyond Secretary (Admin, future roles).

## Core Tables
1. `users` – authentication & authorization.
2. `documents` – issuance metadata & status lifecycle (ISSUED, CORRECTED, REPRINTED, CANCELLED, ARCHIVED).
3. `document_artifacts` – versioned file representations (PDF etc.).
4. `document_repository` – general file storage (templates, scanned assets) decoupled from artifacts.
5. `backup_logs` – local/cloud backup attempts (scope and status).
6. `activity_logs` – atomic actions for audit & compliance.
7. `system_settings` – key/value settings managed by System Administrator (backup paths, retention days, cloud folder IDs, UI flags). Secure values should be encrypted in the app layer.
8. `integration_tokens` – encrypted token storage for external providers (e.g., Google Drive refresh token), tied to `users.updated_by` and with active flag.
9. `residents` (optional/ephemeral) – convenience table if allowed by privacy policy; otherwise omit and rely on document snapshots.
10. `report_metrics` (optional) – precomputed aggregates for performance/reporting.

## Key Enumerations
- `documents.status`: ISSUED | CORRECTED | REPRINTED | CANCELLED | ARCHIVED
- `document_artifacts.sync_status`: PENDING | SYNCED | FAILED
- `backup_logs.backup_type`: Local | Cloud
- `backup_logs.backup_scope`: AutoPerIssuance | ScheduledBatch
- `backup_logs.status`: Success | Failed | Pending
- `activity_logs.action_code`: LOGIN | ISSUE_CREATE | ISSUE_EDIT | ISSUE_REPRINT | BACKUP_START | BACKUP_SUCCESS | BACKUP_FAIL | CLOUD_SYNC_SUCCESS | CLOUD_SYNC_FAIL | REPORT_VIEW

## Foreign Key Behavior
| Child Table | FK Column | Parent | On Delete | On Update | Rationale |
|-------------|-----------|--------|-----------|-----------|-----------|
| documents | resident_id | residents | SET NULL | CASCADE | Preserve issuance if resident purged |
| documents | issued_by | users | SET NULL | CASCADE | Keep historical document even if user removed |
| document_artifacts | document_id | documents | CASCADE | CASCADE | Artifact lifecycle owned by issuance |
| document_artifacts | added_by | users | SET NULL | CASCADE | Keep artifact if user removed |
| document_repository | document_id | documents | SET NULL | CASCADE | Decouple generic files from issuance |
| document_repository | added_by | users | SET NULL | CASCADE | Preserve file on user removal |
| backup_logs | triggered_by | users | SET NULL | CASCADE | Retain operations history |
| activity_logs | user_id | users | SET NULL | CASCADE | Retain audit history |
| system_settings | updated_by | users | SET NULL | CASCADE | Track who changed configurations |
| integration_tokens | updated_by | users | SET NULL | CASCADE | Track who rotated tokens |

Avoid cascading deletes that would erase audit or issuance history.

## Privacy & Retention
- Resident data optional. If retained, set a `retain_until` date and schedule purge (e.g., CRON or app scheduler).
- Snapshots (`requester_name`, `requester_address`) remain inside `documents` for legal traceability.
- Do not log PII in `activity_logs`—reference by `entity_id`.
- Encrypt backups externally (e.g., zip + AES-256) before cloud upload; transfer over TLS (Google Drive API).

## Soft Delete and Archival (ISO-friendly)
- No hard deletes by default. Key tables support soft delete/archival fields:
  - documents: `status` includes ARCHIVED, plus `archived_at`, `archived_by`, and `deleted_at` (soft delete)
  - document_artifacts, document_repository, residents: `deleted_at`
- Use provided views:
  - `view_active_documents` → all non-archived, non-deleted records
  - `view_archived_documents` → archived but not deleted
- Suggested operations:
```sql
-- Archive a document (preferred over DELETE)
UPDATE documents
SET status='ARCHIVED', archived_at=NOW(), archived_by=?
WHERE document_id=? AND deleted_at IS NULL;

-- Restore from archive
UPDATE documents
SET status='ISSUED', archived_at=NULL, archived_by=NULL
WHERE document_id=? AND deleted_at IS NULL;

-- Soft delete (only per retention policy, not routine)
UPDATE documents
SET deleted_at=NOW()
WHERE document_id=?;

-- Optional: block hard deletes (enable trigger in SQL file if desired)
```

## Indexing Strategy
- `users(username)` UNIQUE for fast login.
- `documents(date_issued)` and `documents(document_type)` for reporting filters.
- `document_artifacts(document_id, version_number)` UNIQUE for version lookup.
- `activity_logs(timestamp)` and `activity_logs(action_code)` for audit queries.
- `backup_logs(backup_date, status)` for monitoring.
- Add fulltext index on `activity_logs.remarks` if searching free-form notes later.

## Views
- `view_monthly_issuance` groups by month and type for summary reports.
- `view_pending_cloud_sync` lists artifacts needing cloud attention (FAILED or PENDING).

## Optional Enhancements
- Add `scheduler_jobs` table for retry logic metadata.
- Introduce `permissions` table if more granular RBAC required beyond role enum.
- Implement triggers to append immutable audit rows (instead of relying on application logic).

## DDL Reference
See `database-schema.sql` for executable CREATE statements, views, and notes.

## Migration & Deployment Notes
- Run `database-schema.sql` once during setup (ensure correct DB name or adapt to existing schema).
- If using MySQL < 5.7, remove CHECK constraints (MySQL enforced only in 8+).
- Ensure `sql_mode` includes `STRICT_TRANS_TABLES` for data integrity.
- Periodic job: purge residents: `DELETE FROM residents WHERE retain_until IS NOT NULL AND retain_until < NOW();`

## Sample Query Snippets
```sql
-- Count documents by type in current month
SELECT document_type, COUNT(*) AS total
FROM documents
WHERE date_issued >= DATE_FORMAT(CURDATE(), '%Y-%m-01')
  AND date_issued < DATE_ADD(DATE_FORMAT(CURDATE(), '%Y-%m-01'), INTERVAL 1 MONTH)
GROUP BY document_type;

-- Retrieve latest artifact for a document
SELECT * FROM document_artifacts
WHERE document_id = ?
ORDER BY version_number DESC
LIMIT 1;

-- Pending cloud sync artifacts
SELECT artifact_id, document_id, file_path
FROM view_pending_cloud_sync;
```

## Validation Checklist
- [ ] Unique username enforced
- [ ] OR number uniqueness validated (NULL allowed)
- [ ] Artifact version increments correctly
- [ ] Backup logs write on each local/cloud attempt
- [ ] Activity log entries cover all auditable actions
- [ ] Residents purge policy documented
- [ ] Cloud sync uses TLS + encrypted archives

## Divergences From Earlier Draft
- Consolidated status enums to reflect lifecycle actions (Active/Archived replaced by explicit statuses).
- Added `document_artifacts` for version control instead of storing single `file_path` in documents only.
- Introduced sync status enum for cloud tracking.
- Added optional `report_metrics` table for future optimization.

## Next Steps
- Implement hashing & backup encryption in application layer.
- Add automated job for residents purge and cloud retry.
- Populate initial document templates into `document_repository` (category='template').

This schema aligns with functional and non-functional requirements while minimizing long-term PII retention.
