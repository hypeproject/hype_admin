CREATE TABLE IF NOT EXISTS hype_admin_bans (
  id            INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  license       VARCHAR(64)  NOT NULL,
  discord       VARCHAR(32)  NULL,
  steam         VARCHAR(32)  NULL,
  ip            VARCHAR(45)  NULL,
  tokens        JSON         NULL,
  player_name   VARCHAR(96)  NOT NULL,
  reason        VARCHAR(512) NOT NULL,
  evidence      VARCHAR(512) NULL,
  admin_license VARCHAR(64)  NOT NULL,
  admin_name    VARCHAR(96)  NOT NULL,
  created_at    TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
  expires_at    TIMESTAMP    NULL,
  active        TINYINT(1)   NOT NULL DEFAULT 1,
  unban_license VARCHAR(64)  NULL,
  unban_name    VARCHAR(96)  NULL,
  unban_reason  VARCHAR(512) NULL,
  unbanned_at   TIMESTAMP    NULL,
  INDEX idx_license_active (license, active),
  INDEX idx_discord (discord),
  INDEX idx_expires (expires_at)
);

CREATE TABLE IF NOT EXISTS hype_admin_punishments (
  id            INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  type          ENUM('warn','mute','kick') NOT NULL,
  license       VARCHAR(64)  NOT NULL,
  player_name   VARCHAR(96)  NOT NULL,
  reason        VARCHAR(512) NOT NULL,
  admin_license VARCHAR(64)  NOT NULL,
  admin_name    VARCHAR(96)  NOT NULL,
  expires_at    TIMESTAMP    NULL,
  acknowledged  TINYINT(1)   NOT NULL DEFAULT 0,
  created_at    TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
  INDEX idx_license_type (license, type)
);

CREATE TABLE IF NOT EXISTS hype_admin_logs (
  id             INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  category       VARCHAR(32)  NOT NULL,
  action         VARCHAR(64)  NOT NULL,
  admin_license  VARCHAR(64)  NULL,
  admin_name     VARCHAR(96)  NULL,
  target_license VARCHAR(64)  NULL,
  target_name    VARCHAR(96)  NULL,
  detail         JSON         NULL,
  coords         VARCHAR(64)  NULL,
  created_at     TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
  INDEX idx_created (created_at),
  INDEX idx_admin (admin_license),
  INDEX idx_category_action (category, action)
);

CREATE TABLE IF NOT EXISTS hype_admin_reports (
  id                 INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  reporter_license   VARCHAR(64)   NOT NULL,
  reporter_name      VARCHAR(96)   NOT NULL,
  target_license     VARCHAR(64)   NULL,
  category           VARCHAR(32)   NOT NULL,
  message            VARCHAR(1024) NOT NULL,
  coords             VARCHAR(64)   NULL,
  status             ENUM('open','claimed','resolved','closed') NOT NULL DEFAULT 'open',
  claimed_by_license VARCHAR(64)   NULL,
  claimed_by_name    VARCHAR(96)   NULL,
  claimed_at         TIMESTAMP     NULL,
  resolution         VARCHAR(1024) NULL,
  created_at         TIMESTAMP     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at         TIMESTAMP     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  INDEX idx_status (status)
);

CREATE TABLE IF NOT EXISTS hype_admin_report_messages (
  id             INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  report_id      INT UNSIGNED  NOT NULL,
  sender_license VARCHAR(64)   NOT NULL,
  sender_name    VARCHAR(96)   NOT NULL,
  is_staff       TINYINT(1)    NOT NULL DEFAULT 0,
  message        VARCHAR(1024) NOT NULL,
  created_at     TIMESTAMP     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  INDEX idx_report (report_id),
  CONSTRAINT fk_report FOREIGN KEY (report_id)
    REFERENCES hype_admin_reports(id) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS hype_admin_notes (
  id            INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  license       VARCHAR(64)   NOT NULL,
  note          VARCHAR(1024) NOT NULL,
  admin_license VARCHAR(64)   NOT NULL,
  admin_name    VARCHAR(96)   NOT NULL,
  created_at    TIMESTAMP     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  INDEX idx_license (license)
);
