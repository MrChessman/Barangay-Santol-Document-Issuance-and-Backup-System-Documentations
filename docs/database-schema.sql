-- Database Schema – Barangay Records and Document Issuance Management System
-- Target: MySQL/InnoDB (XAMPP). Use utf8mb4.
-- Option B (transaction-centric) with optional ephemeral residents table.

CREATE DATABASE IF NOT EXISTS barangay_docs CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE barangay_docs;

-- Users table
CREATE TABLE users (
  user_id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  username VARCHAR(50) NOT NULL UNIQUE,
  password_hash VARCHAR(255) NOT NULL,
  role ENUM('Secretary','Admin') NOT NULL DEFAULT 'Secretary',
  full_name VARCHAR(100) NULL,
  is_active TINYINT(1) NOT NULL DEFAULT 1,
  last_login DATETIME NULL,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at DATETIME NULL DEFAULT NULL ON UPDATE CURRENT_TIMESTAMP,
  CONSTRAINT chk_users_active CHECK (is_active IN (0,1))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Ephemeral resident info (optional). If policy forbids retention > transaction, schedule purge.
CREATE TABLE residents (
  resident_id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  first_name VARCHAR(50) NOT NULL,
  last_name VARCHAR(50) NOT NULL,
  address VARCHAR(150) NULL,
  purpose VARCHAR(255) NULL,
  date_encoded DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  -- Flag to mark rows scheduled for purge
  retain_until DATETIME NULL,
  deleted_at DATETIME NULL,
  INDEX idx_residents_date (date_encoded)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Issuance record; snapshot of requester data preserved even if resident purged.
CREATE TABLE documents (
  document_id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  resident_id INT UNSIGNED NULL,
  requester_name VARCHAR(100) NOT NULL,
  requester_address VARCHAR(255) NULL,
  document_type VARCHAR(50) NOT NULL,
  purpose VARCHAR(255) NULL,
  date_issued DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  or_number VARCHAR(50) NULL,
  issued_by INT UNSIGNED NULL,
  status ENUM('ISSUED','CORRECTED','REPRINTED','CANCELLED','ARCHIVED') NOT NULL DEFAULT 'ISSUED',
  correction_reason VARCHAR(255) NULL,
  archived_at DATETIME NULL,
  archived_by INT UNSIGNED NULL,
  deleted_at DATETIME NULL,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at DATETIME NULL DEFAULT NULL ON UPDATE CURRENT_TIMESTAMP,
  CONSTRAINT fk_documents_resident FOREIGN KEY (resident_id) REFERENCES residents(resident_id)
    ON UPDATE CASCADE ON DELETE SET NULL,
  CONSTRAINT fk_documents_user FOREIGN KEY (issued_by) REFERENCES users(user_id)
    ON UPDATE CASCADE ON DELETE SET NULL,
  CONSTRAINT fk_documents_archiver FOREIGN KEY (archived_by) REFERENCES users(user_id)
    ON UPDATE CASCADE ON DELETE SET NULL,
  INDEX idx_documents_date (date_issued),
  INDEX idx_documents_type (document_type),
  INDEX idx_documents_status (status),
  INDEX idx_documents_archived_at (archived_at),
  UNIQUE KEY uniq_or_number (or_number)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Document artifacts (versioned PDF copies)
CREATE TABLE document_artifacts (
  artifact_id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  document_id INT UNSIGNED NOT NULL,
  version_number INT NOT NULL DEFAULT 1,
  file_name VARCHAR(255) NOT NULL,
  file_path VARCHAR(255) NOT NULL,
  file_hash CHAR(64) NOT NULL,
  cloud_file_id VARCHAR(128) NULL,
  sync_status ENUM('PENDING','SYNCED','FAILED') NOT NULL DEFAULT 'PENDING',
  added_by INT UNSIGNED NULL,
  added_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  deleted_at DATETIME NULL,
  CONSTRAINT fk_artifact_document FOREIGN KEY (document_id) REFERENCES documents(document_id)
    ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_artifact_user FOREIGN KEY (added_by) REFERENCES users(user_id)
    ON UPDATE CASCADE ON DELETE SET NULL,
  UNIQUE KEY uniq_document_version (document_id, version_number),
  INDEX idx_artifact_sync (sync_status),
  INDEX idx_artifact_added (added_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Document repository (generic file store: templates, scanned docs, etc.)
CREATE TABLE document_repository (
  repository_id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  category ENUM('template','scanned','issued','other') NOT NULL,
  file_name VARCHAR(255) NOT NULL,
  file_path VARCHAR(255) NOT NULL,
  file_hash CHAR(64) NULL,
  date_added DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  added_by INT UNSIGNED NULL,
  document_id INT UNSIGNED NULL,
  notes VARCHAR(255) NULL,
  deleted_at DATETIME NULL,
  CONSTRAINT fk_repo_user FOREIGN KEY (added_by) REFERENCES users(user_id)
    ON UPDATE CASCADE ON DELETE SET NULL,
  CONSTRAINT fk_repo_document FOREIGN KEY (document_id) REFERENCES documents(document_id)
    ON UPDATE CASCADE ON DELETE SET NULL,
  INDEX idx_repo_category (category),
  INDEX idx_repo_doc (document_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Backup operations log
CREATE TABLE backup_logs (
  backup_id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  backup_date DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  backup_type ENUM('Local','Cloud') NOT NULL,
  backup_scope ENUM('AutoPerIssuance','ScheduledBatch') NOT NULL DEFAULT 'AutoPerIssuance',
  status ENUM('Success','Failed','Pending') NOT NULL,
  file_path VARCHAR(255) NULL,
  triggered_by INT UNSIGNED NULL,
  error_message VARCHAR(255) NULL,
  CONSTRAINT fk_backup_user FOREIGN KEY (triggered_by) REFERENCES users(user_id)
    ON UPDATE CASCADE ON DELETE SET NULL,
  INDEX idx_backup_date (backup_date),
  INDEX idx_backup_type (backup_type),
  INDEX idx_backup_status (status)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Activity/Audit log
CREATE TABLE activity_logs (
  log_id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  user_id INT UNSIGNED NULL,
  action_code ENUM('LOGIN','ISSUE_CREATE','ISSUE_EDIT','ISSUE_REPRINT','BACKUP_START','BACKUP_SUCCESS','BACKUP_FAIL','CLOUD_SYNC_SUCCESS','CLOUD_SYNC_FAIL','REPORT_VIEW') NOT NULL,
  entity_type VARCHAR(50) NULL,
  entity_id INT UNSIGNED NULL,
  remarks TEXT NULL,
  ip_address VARCHAR(45) NULL,
  timestamp DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_activity_user FOREIGN KEY (user_id) REFERENCES users(user_id)
    ON UPDATE CASCADE ON DELETE SET NULL,
  INDEX idx_activity_time (timestamp),
  INDEX idx_activity_action (action_code)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- System-wide settings managed by System Administrator
CREATE TABLE system_settings (
  setting_id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  category ENUM('backup','retention','ui','security','integration','other') NOT NULL DEFAULT 'other',
  setting_key VARCHAR(100) NOT NULL,
  setting_value TEXT NULL,
  is_secure TINYINT(1) NOT NULL DEFAULT 0,
  updated_by INT UNSIGNED NULL,
  updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  CONSTRAINT uq_system_setting UNIQUE (category, setting_key),
  CONSTRAINT fk_setting_user FOREIGN KEY (updated_by) REFERENCES users(user_id)
    ON UPDATE CASCADE ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- External integration tokens (e.g., Google Drive). Store encrypted in app, keep binary blob here.
CREATE TABLE integration_tokens (
  token_id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  provider ENUM('google_drive') NOT NULL,
  account_email VARCHAR(100) NULL,
  refresh_token VARBINARY(1024) NULL,
  token_hash CHAR(64) NULL,
  expires_at DATETIME NULL,
  is_active TINYINT(1) NOT NULL DEFAULT 1,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at DATETIME NULL DEFAULT NULL ON UPDATE CURRENT_TIMESTAMP,
  updated_by INT UNSIGNED NULL,
  CONSTRAINT fk_token_user FOREIGN KEY (updated_by) REFERENCES users(user_id)
    ON UPDATE CASCADE ON DELETE SET NULL,
  INDEX idx_tokens_provider (provider),
  INDEX idx_tokens_active (is_active)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Optional metrics aggregation (for performance reports)
CREATE TABLE report_metrics (
  metric_id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  metric_key VARCHAR(100) NOT NULL,
  metric_value BIGINT NOT NULL,
  period_start DATE NOT NULL,
  period_end DATE NOT NULL,
  generated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  UNIQUE KEY uniq_metric_period (metric_key, period_start, period_end)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- SECURITY & PRIVACY IMPLEMENTATION NOTES (not executable SQL):
-- 1. Store bcrypt/argon2 password hashes in users.password_hash.
-- 2. Schedule purge of residents table: DELETE WHERE retain_until < NOW().
-- 3. Consider encrypting file_path or storing outside DB with hashed references only.
-- 4. For backups: ensure archive encryption (e.g., AES-256) outside DB layer.
-- 5. Avoid logging requester_name or PII in activity_logs. Use entity_id referencing documents.

-- INDEXING SUMMARY:
-- users(username) UNIQUE for login.
-- documents(date_issued, document_type) for reporting filters.
-- artifact (document_id, version_number) unique for version control.
-- activity_logs(timestamp, action_code) for audit queries.
-- backup_logs(backup_date, status) for monitoring.

-- Example view for monthly issuance counts
CREATE OR REPLACE VIEW view_monthly_issuance AS
SELECT DATE_FORMAT(date_issued,'%Y-%m') AS month,
       document_type,
       COUNT(*) AS total
FROM documents
GROUP BY month, document_type;

-- Example view for unsynced artifacts
CREATE OR REPLACE VIEW view_pending_cloud_sync AS
SELECT artifact_id, document_id, file_path, added_at
FROM document_artifacts
WHERE sync_status = 'FAILED' OR sync_status = 'PENDING';

-- Views to work with soft-deletes/archival
CREATE OR REPLACE VIEW view_active_documents AS
SELECT * FROM documents
WHERE (deleted_at IS NULL) AND (status <> 'ARCHIVED');

CREATE OR REPLACE VIEW view_archived_documents AS
SELECT * FROM documents
WHERE (deleted_at IS NULL) AND (status = 'ARCHIVED');

-- Trigger examples (optional): ensure OR number uniqueness only when not null - already handled by unique index with nullable.
-- Clean-up script placeholder:
-- DELETE FROM residents WHERE retain_until IS NOT NULL AND retain_until < NOW();

-- Optional safety: prevent hard delete of documents (commented by default)
-- DELIMITER $$
-- CREATE TRIGGER trg_documents_prevent_delete
-- BEFORE DELETE ON documents FOR EACH ROW
-- BEGIN
--   SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Hard delete is not allowed. Archive the document instead.';
-- END$$
-- DELIMITER ;
