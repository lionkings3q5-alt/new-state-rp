
-- ========================================
-- NEW STATE RP
-- ACCOUNT DATABASE
-- MySQL
-- ========================================

CREATE DATABASE IF NOT EXISTS newstate_rp
CHARACTER SET utf8mb4
COLLATE utf8mb4_unicode_ci;

USE newstate_rp;

CREATE TABLE IF NOT EXISTS accounts (
    id INT NOT NULL AUTO_INCREMENT,
    username VARCHAR(24) NOT NULL,
    password_hash VARCHAR(255) NOT NULL,
    email VARCHAR(100) DEFAULT NULL,
    money INT NOT NULL DEFAULT 5000,
    score INT NOT NULL DEFAULT 0,
    admin_level INT NOT NULL DEFAULT 0,
    skin INT NOT NULL DEFAULT 0,
    pos_x FLOAT NOT NULL DEFAULT 1481.0,
    pos_y FLOAT NOT NULL DEFAULT -1771.0,
    pos_z FLOAT NOT NULL DEFAULT 18.8,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,

    PRIMARY KEY (id),
    UNIQUE KEY unique_username (username)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS player_logs (
    id INT NOT NULL AUTO_INCREMENT,
    account_id INT NOT NULL,
    action VARCHAR(100) NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,

    PRIMARY KEY (id),
    INDEX account_index (account_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
