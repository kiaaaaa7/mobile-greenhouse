-- ============================================================
-- I-WILL GREENHOUSE MONITORING DATABASE
-- Database : gh_monitor
-- Engine   : MySQL 5.7+ / MySQL 8.x
-- ============================================================

CREATE DATABASE IF NOT EXISTS gh_monitor
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;

USE gh_monitor;

SET NAMES utf8mb4;
SET FOREIGN_KEY_CHECKS = 0;

-- ------------------------------------------------------------
-- SENSOR LOGS
-- One row represents one telemetry snapshot.
-- Optional sensors use NULL when unavailable (not zero).
-- Current mobile configuration actively reads DHT_01 and one BH1750.
-- DHT2-DHT4 and the second lux channel are retained as optional DB fields.
-- The mobile uses `turbidity`; `kekeruhan` is retained for the device/schema alias.
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS sensor_logs (
    id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    suhu_dht1 DECIMAL(4,1) NOT NULL,
    rh_dht1 DECIMAL(4,1) NOT NULL,
    suhu_dht2 DECIMAL(4,1) NULL DEFAULT NULL,
    rh_dht2 DECIMAL(4,1) NULL DEFAULT NULL,
    suhu_dht3 DECIMAL(4,1) NULL DEFAULT NULL,
    rh_dht3 DECIMAL(4,1) NULL DEFAULT NULL,
    suhu_dht4 DECIMAL(4,1) NULL DEFAULT NULL,
    rh_dht4 DECIMAL(4,1) NULL DEFAULT NULL,
    ph DECIMAL(3,1) NOT NULL,
    kekeruhan DECIMAL(4,1) NOT NULL DEFAULT 0.0,
    tds INT NULL DEFAULT NULL,
    level_tangki INT NULL DEFAULT NULL,
    lux1 DECIMAL(7,1) NULL DEFAULT NULL,
    lux2 DECIMAL(7,1) NULL DEFAULT NULL,
    turbidity DECIMAL(4,1) NULL DEFAULT NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    INDEX idx_sensor_logs_created_at (created_at),
    INDEX idx_sensor_logs_created_id (created_at, id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ------------------------------------------------------------
-- UPGRADE EXISTING sensor_logs TABLES
-- CREATE TABLE IF NOT EXISTS does not add missing columns.
-- These conditional additions also work with MySQL 5.7 (Laragon).
-- ------------------------------------------------------------
SET @gh_monitor_sql = IF(
    (SELECT COUNT(*) FROM information_schema.COLUMNS
     WHERE TABLE_SCHEMA = DATABASE()
       AND TABLE_NAME = 'sensor_logs'
       AND COLUMN_NAME = 'suhu_dht3') = 0,
    'ALTER TABLE sensor_logs ADD COLUMN suhu_dht3 DECIMAL(4,1) NULL DEFAULT NULL',
    'SELECT 1'
);
PREPARE gh_monitor_stmt FROM @gh_monitor_sql;
EXECUTE gh_monitor_stmt;
DEALLOCATE PREPARE gh_monitor_stmt;

SET @gh_monitor_sql = IF(
    (SELECT COUNT(*) FROM information_schema.COLUMNS
     WHERE TABLE_SCHEMA = DATABASE()
       AND TABLE_NAME = 'sensor_logs'
       AND COLUMN_NAME = 'rh_dht3') = 0,
    'ALTER TABLE sensor_logs ADD COLUMN rh_dht3 DECIMAL(4,1) NULL DEFAULT NULL',
    'SELECT 1'
);
PREPARE gh_monitor_stmt FROM @gh_monitor_sql;
EXECUTE gh_monitor_stmt;
DEALLOCATE PREPARE gh_monitor_stmt;

SET @gh_monitor_sql = IF(
    (SELECT COUNT(*) FROM information_schema.COLUMNS
     WHERE TABLE_SCHEMA = DATABASE()
       AND TABLE_NAME = 'sensor_logs'
       AND COLUMN_NAME = 'suhu_dht4') = 0,
    'ALTER TABLE sensor_logs ADD COLUMN suhu_dht4 DECIMAL(4,1) NULL DEFAULT NULL',
    'SELECT 1'
);
PREPARE gh_monitor_stmt FROM @gh_monitor_sql;
EXECUTE gh_monitor_stmt;
DEALLOCATE PREPARE gh_monitor_stmt;

SET @gh_monitor_sql = IF(
    (SELECT COUNT(*) FROM information_schema.COLUMNS
     WHERE TABLE_SCHEMA = DATABASE()
       AND TABLE_NAME = 'sensor_logs'
       AND COLUMN_NAME = 'rh_dht4') = 0,
    'ALTER TABLE sensor_logs ADD COLUMN rh_dht4 DECIMAL(4,1) NULL DEFAULT NULL',
    'SELECT 1'
);
PREPARE gh_monitor_stmt FROM @gh_monitor_sql;
EXECUTE gh_monitor_stmt;
DEALLOCATE PREPARE gh_monitor_stmt;

SET @gh_monitor_sql = IF(
    (SELECT COUNT(*) FROM information_schema.COLUMNS
     WHERE TABLE_SCHEMA = DATABASE()
       AND TABLE_NAME = 'sensor_logs'
       AND COLUMN_NAME = 'lux1') = 0,
    'ALTER TABLE sensor_logs ADD COLUMN lux1 DECIMAL(7,1) NULL DEFAULT NULL',
    'SELECT 1'
);
PREPARE gh_monitor_stmt FROM @gh_monitor_sql;
EXECUTE gh_monitor_stmt;
DEALLOCATE PREPARE gh_monitor_stmt;

SET @gh_monitor_sql = IF(
    (SELECT COUNT(*) FROM information_schema.COLUMNS
     WHERE TABLE_SCHEMA = DATABASE()
       AND TABLE_NAME = 'sensor_logs'
       AND COLUMN_NAME = 'lux2') = 0,
    'ALTER TABLE sensor_logs ADD COLUMN lux2 DECIMAL(7,1) NULL DEFAULT NULL',
    'SELECT 1'
);
PREPARE gh_monitor_stmt FROM @gh_monitor_sql;
EXECUTE gh_monitor_stmt;
DEALLOCATE PREPARE gh_monitor_stmt;

SET @gh_monitor_sql = IF(
    (SELECT COUNT(*) FROM information_schema.COLUMNS
     WHERE TABLE_SCHEMA = DATABASE()
       AND TABLE_NAME = 'sensor_logs'
       AND COLUMN_NAME = 'turbidity') = 0,
    'ALTER TABLE sensor_logs ADD COLUMN turbidity DECIMAL(4,1) NULL DEFAULT NULL',
    'SELECT 1'
);
PREPARE gh_monitor_stmt FROM @gh_monitor_sql;
EXECUTE gh_monitor_stmt;
DEALLOCATE PREPARE gh_monitor_stmt;

-- Match optionality requested for currently unavailable DHT/LUX channels.
-- The mobile app actively configures only DHT_01 and one BH1750 sensor.
ALTER TABLE sensor_logs
    MODIFY COLUMN suhu_dht2 DECIMAL(4,1) NULL DEFAULT NULL,
    MODIFY COLUMN rh_dht2 DECIMAL(4,1) NULL DEFAULT NULL,
    MODIFY COLUMN suhu_dht3 DECIMAL(4,1) NULL DEFAULT NULL,
    MODIFY COLUMN rh_dht3 DECIMAL(4,1) NULL DEFAULT NULL,
    MODIFY COLUMN suhu_dht4 DECIMAL(4,1) NULL DEFAULT NULL,
    MODIFY COLUMN rh_dht4 DECIMAL(4,1) NULL DEFAULT NULL,
    MODIFY COLUMN lux1 DECIMAL(7,1) NULL DEFAULT NULL,
    MODIFY COLUMN lux2 DECIMAL(7,1) NULL DEFAULT NULL,
    MODIFY COLUMN kekeruhan DECIMAL(4,1) NOT NULL DEFAULT 0.0,
    MODIFY COLUMN turbidity DECIMAL(4,1) NULL DEFAULT NULL;

-- ------------------------------------------------------------
-- SENSOR SETTINGS
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS sensor_settings (
    id INT UNSIGNED NOT NULL AUTO_INCREMENT,
    parameter_key VARCHAR(50) NOT NULL,
    label VARCHAR(100) NOT NULL,
    satuan VARCHAR(20) NOT NULL,
    min_optimal DECIMAL(10,2) NOT NULL,
    max_optimal DECIMAL(10,2) NOT NULL,
    updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
      ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    UNIQUE KEY uq_sensor_settings_parameter_key (parameter_key)
 ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Existing installations may still have DECIMAL(6,2) or narrower columns.
-- Widen both columns before inserting sensor thresholds (idempotent).
ALTER TABLE sensor_settings
    MODIFY COLUMN min_optimal DECIMAL(10,2) NOT NULL,
    MODIFY COLUMN max_optimal DECIMAL(10,2) NOT NULL;

-- ------------------------------------------------------------
-- USERS: insert password hashes generated by backend password_hash().
-- No insecure default plaintext admin credentials are seeded.
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS users (
    id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    name VARCHAR(100) NOT NULL,
    email VARCHAR(190) NOT NULL,
    password VARCHAR(255) NOT NULL,
    role VARCHAR(50) NOT NULL DEFAULT 'Administrator',
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP NULL DEFAULT NULL ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    UNIQUE KEY uq_users_email (email)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ------------------------------------------------------------
-- ACTUATOR EVENT HISTORY
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS actuator_logs (
    id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    actuator_key ENUM('fan','light','water_pump','nutrient_pump') NOT NULL,
    is_on TINYINT(1) NOT NULL,
    source VARCHAR(30) NOT NULL DEFAULT 'app',
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    INDEX idx_actuator_logs_created_at (created_at),
    INDEX idx_actuator_logs_key_created (actuator_key, created_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ------------------------------------------------------------
-- PUMP HISTORY
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS pump_logs (
    id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    pump_key ENUM('water_pump','nutrient_pump') NOT NULL,
    started_at DATETIME NOT NULL,
    stopped_at DATETIME NULL DEFAULT NULL,
    duration_seconds INT UNSIGNED NULL DEFAULT NULL,
    source VARCHAR(30) NOT NULL DEFAULT 'device',
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    INDEX idx_pump_logs_started_at (started_at),
    INDEX idx_pump_logs_pump_started (pump_key, started_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ------------------------------------------------------------
-- ESP NODE STATUS
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS nodes (
    id VARCHAR(40) NOT NULL,
    is_online TINYINT(1) NOT NULL DEFAULT 0,
    last_seen DATETIME NULL DEFAULT NULL,
    updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
      ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ------------------------------------------------------------
-- LATEST ACTUATOR STATES
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS actuator_states (
    actuator_key ENUM('fan','light','water_pump','nutrient_pump') NOT NULL,
    is_on TINYINT(1) NOT NULL DEFAULT 0,
    updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
      ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (actuator_key)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

SET FOREIGN_KEY_CHECKS = 1;

-- ------------------------------------------------------------
-- DEFAULT SENSOR THRESHOLDS (idempotent upsert)
-- ------------------------------------------------------------
-- Remove old thresholds that are not configured in the current mobile app.
-- (DHT2-DHT4, legacy kekeruhan alias, and BH1750 lux thresholds.)
DELETE FROM sensor_settings
WHERE parameter_key IN (
    'suhu_dht2', 'rh_dht2',
    'suhu_dht3', 'rh_dht3',
    'suhu_dht4', 'rh_dht4',
    'kekeruhan', 'lux1', 'lux2'
);

INSERT INTO sensor_settings
(parameter_key, label, satuan, min_optimal, max_optimal)
VALUES
('suhu_dht1', 'Suhu DHT22 1', '°C', 22.00, 30.00),
('rh_dht1', 'Kelembapan DHT22 1', '%', 60.00, 80.00),
('ph', 'pH Air', 'pH', 5.50, 7.50),
('tds', 'Nutrisi Air (TDS)', 'ppm', 500.00, 1500.00),
('turbidity', 'Kekeruhan', 'NTU', 0.00, 10.00),
('level_tangki', 'Level Tangki', '%', 40.00, 100.00)
ON DUPLICATE KEY UPDATE
label = VALUES(label),
satuan = VALUES(satuan),
min_optimal = VALUES(min_optimal),
max_optimal = VALUES(max_optimal);

INSERT INTO actuator_states (actuator_key, is_on)
VALUES
('fan', 0),
('light', 0),
('water_pump', 0),
('nutrient_pump', 0)
ON DUPLICATE KEY UPDATE actuator_key = VALUES(actuator_key);

-- ------------------------------------------------------------
-- OPTIONAL SAMPLE (intentionally not inserted into live database)
-- ------------------------------------------------------------
-- INSERT INTO sensor_logs
-- (suhu_dht1, rh_dht1, suhu_dht2, rh_dht2, ph, kekeruhan,
--  tds, level_tangki, created_at)
-- VALUES (27.5, 74.0, 27.1, 76.0, 6.7, 4.2, 826, 75, NOW());

-- ------------------------------------------------------------
-- VERIFY
-- ------------------------------------------------------------
-- SHOW TABLES;
-- DESCRIBE sensor_logs;
-- SELECT * FROM sensor_settings ORDER BY id;
-- SELECT * FROM sensor_logs ORDER BY created_at DESC LIMIT 10;
