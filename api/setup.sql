-- ============================================================
--  setup.sql  –  Versi 2 (dengan auth & user isolation)
--  Jalankan script ini di phpMyAdmin
--  Database: expense_tracker
-- ============================================================

DROP DATABASE IF EXISTS expense_tracker;
CREATE DATABASE expense_tracker
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;

USE expense_tracker;

-- ── Tabel users (baru) ────────────────────────────────────
CREATE TABLE IF NOT EXISTS users (
  id                INT AUTO_INCREMENT PRIMARY KEY,
  email             VARCHAR(200) NOT NULL UNIQUE,
  password_hash     VARCHAR(255) NOT NULL,
  name              VARCHAR(100) NOT NULL DEFAULT '',
  token             VARCHAR(128) NULL,
  token_expires_at  DATETIME     NULL,
  created_at        TIMESTAMP    DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB;

-- Seed akun admin default
INSERT IGNORE INTO users (id, email, password_hash, name) VALUES
  (1, 'admin@gmail.com', '$2y$10$zROfh9VZ6S8Y0HLN5PNChOOb9cOqrd8D3kstBZSLWCZar9eKY73QK', 'Admin');
-- Password default untuk admin: 'admin123' (hash bcrypt)

-- ── Tabel categories ──────────────────────────────────────
CREATE TABLE IF NOT EXISTS categories (
  id    INT AUTO_INCREMENT PRIMARY KEY,
  name  VARCHAR(100)  NOT NULL,
  icon  VARCHAR(10)   NOT NULL DEFAULT '📁',
  color VARCHAR(10)   NOT NULL DEFAULT '#6C63FF'
) ENGINE=InnoDB;

-- ── Tabel tags ────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS tags (
  id    INT AUTO_INCREMENT PRIMARY KEY,
  name  VARCHAR(100) NOT NULL,
  color VARCHAR(10)  NOT NULL DEFAULT '#6C63FF'
) ENGINE=InnoDB;

-- ── Tabel expenses (dengan user_id) ───────────────────────
CREATE TABLE IF NOT EXISTS expenses (
  id          INT AUTO_INCREMENT PRIMARY KEY,
  user_id     INT            NOT NULL,
  title       VARCHAR(200)   NOT NULL,
  amount      DECIMAL(15,2)  NOT NULL,
  category_id INT            NOT NULL,
  date        DATE           NOT NULL,
  note        TEXT,
  created_at  TIMESTAMP      DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (user_id)     REFERENCES users(id)      ON DELETE CASCADE,
  FOREIGN KEY (category_id) REFERENCES categories(id) ON DELETE CASCADE
) ENGINE=InnoDB;

-- ── Tabel pivot expense ↔ tag ─────────────────────────────
CREATE TABLE IF NOT EXISTS expense_tags (
  expense_id INT NOT NULL,
  tag_id     INT NOT NULL,
  PRIMARY KEY (expense_id, tag_id),
  FOREIGN KEY (expense_id) REFERENCES expenses(id) ON DELETE CASCADE,
  FOREIGN KEY (tag_id)     REFERENCES tags(id)     ON DELETE CASCADE
) ENGINE=InnoDB;

-- ── Data awal (seed) ──────────────────────────────────────
INSERT IGNORE INTO categories (id, name, icon, color) VALUES
  (1, 'Makanan',      '🍔', '#FF6B6B'),
  (2, 'Transport',    '🚗', '#4ECDC4'),
  (3, 'Belanja',      '🛒', '#45B7D1'),
  (4, 'Hiburan',      '🎬', '#F7DC6F'),
  (5, 'Kesehatan',    '💊', '#82E0AA'),
  (6, 'Pendidikan',   '📚', '#BB8FCE'),
  (7, 'Tagihan',      '💡', '#F0B27A'),
  (8, 'Lainnya',      '📦', '#AEB6BF');

INSERT IGNORE INTO tags (id, name, color) VALUES
  (1, 'Penting',   '#FF6B6B'),
  (2, 'Rutin',     '#4ECDC4'),
  (3, 'Mendesak',  '#F7DC6F'),
  (4, 'Pribadi',   '#BB8FCE');

-- Sample expenses untuk user admin (id=1)
INSERT IGNORE INTO expenses (id, user_id, title, amount, category_id, date, note) VALUES
  (1, 1, 'Makan Siang',     25000,  1, CURDATE(),            'Warteg depan kos'),
  (2, 1, 'Bensin Motor',    50000,  2, CURDATE(),            NULL),
  (3, 1, 'Beli Buku',       85000,  6, DATE_SUB(CURDATE(),INTERVAL 1 DAY), 'Buku Flutter'),
  (4, 1, 'Tagihan Listrik', 150000, 7, DATE_SUB(CURDATE(),INTERVAL 2 DAY), NULL);

INSERT IGNORE INTO expense_tags (expense_id, tag_id) VALUES
  (1, 2), (2, 2), (3, 4), (4, 1), (4, 3);

-- ── Migrasi jika tabel expenses sudah ada (jalankan manual) ─
-- ALTER TABLE expenses ADD COLUMN user_id INT NOT NULL DEFAULT 1 AFTER id;
-- ALTER TABLE expenses ADD FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE;
