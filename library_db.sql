-- 1) Create database
CREATE DATABASE IF NOT EXISTS library_db
CHARACTER SET = 'utf8mb4'
COLLATE = 'utf8mb4_unicode_ci';
USE library_db;

-- 2) Publishers
CREATE TABLE publisher (
  publisher_id     INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  name             VARCHAR(255) NOT NULL,
  address          VARCHAR(512),
  website          VARCHAR(255),
  contact_email    VARCHAR(255),
  created_at       TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  UNIQUE(name)
) ENGINE=InnoDB;

-- 3) Authors
CREATE TABLE author (
  author_id   INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  first_name  VARCHAR(100) NOT NULL,
  last_name   VARCHAR(100) NOT NULL,
  bio         TEXT,
  date_of_birth DATE,
  created_at  TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  INDEX(last_name, first_name)
) ENGINE=InnoDB;

-- 4) Categories (genres)
CREATE TABLE category (
  category_id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  name        VARCHAR(100) NOT NULL,
  description VARCHAR(512),
  UNIQUE(name)
) ENGINE=InnoDB;

-- 5) Books (bibliographic record)
CREATE TABLE book (
  book_id      INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  title        VARCHAR(512) NOT NULL,
  subtitle     VARCHAR(512),
  isbn13       CHAR(13),
  isbn10       CHAR(10),
  publisher_id INT UNSIGNED,
  publication_year SMALLINT UNSIGNED,
  pages        SMALLINT UNSIGNED,
  language     VARCHAR(50) DEFAULT 'English',
  summary      TEXT,
  created_at   TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT uq_book_isbn13 UNIQUE (isbn13),
  CONSTRAINT uq_book_isbn10 UNIQUE (isbn10),
  FOREIGN KEY (publisher_id)
    REFERENCES publisher(publisher_id)
    ON UPDATE CASCADE
    ON DELETE SET NULL
) ENGINE=InnoDB;

-- 6) Book <-> Author many-to-many junction
CREATE TABLE book_author (
  book_id   INT UNSIGNED NOT NULL,
  author_id INT UNSIGNED NOT NULL,
  role      VARCHAR(100) DEFAULT 'Author', -- e.g. Author, Editor, Illustrator
  PRIMARY KEY (book_id, author_id),
  FOREIGN KEY (book_id)  REFERENCES book(book_id)  ON DELETE CASCADE ON UPDATE CASCADE,
  FOREIGN KEY (author_id)REFERENCES author(author_id)ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB;

-- 7) Book <-> Category many-to-many junction
CREATE TABLE book_category (
  book_id     INT UNSIGNED NOT NULL,
  category_id INT UNSIGNED NOT NULL,
  PRIMARY KEY (book_id, category_id),
  FOREIGN KEY (book_id)     REFERENCES book(book_id)     ON DELETE CASCADE ON UPDATE CASCADE,
  FOREIGN KEY (category_id) REFERENCES category(category_id) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB;

-- 8) Physical copies of a book
CREATE TABLE book_copy (
  copy_id      BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  book_id      INT UNSIGNED NOT NULL,
  barcode      VARCHAR(64) NOT NULL,
  accession_no VARCHAR(64) NULL, -- library accession number if used
  location     VARCHAR(200) DEFAULT 'Main Library - Stacks',
  status       ENUM('available','on_loan','reserved','lost','maintenance') NOT NULL DEFAULT 'available',
  purchase_date DATE,
  price        DECIMAL(9,2),
  created_at   TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  UNIQUE(barcode),
  FOREIGN KEY (book_id) REFERENCES book(book_id)
    ON DELETE CASCADE
    ON UPDATE CASCADE,
  INDEX(book_id),
  INDEX(status)
) ENGINE=InnoDB;

-- 9) Members (patrons)
CREATE TABLE member (
  member_id   INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  first_name  VARCHAR(100) NOT NULL,
  last_name   VARCHAR(100) NOT NULL,
  date_of_birth DATE,
  email       VARCHAR(255),
  phone       VARCHAR(50),
  address     VARCHAR(512),
  joined_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  status      ENUM('active','suspended','expired') NOT NULL DEFAULT 'active',
  UNIQUE(email),
  INDEX(last_name, first_name)
) ENGINE=InnoDB;

-- 10) Membership card (one-to-one with member)
CREATE TABLE membership_card (
  card_id     BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  member_id   INT UNSIGNED NOT NULL UNIQUE,
  card_number VARCHAR(64) NOT NULL UNIQUE,
  issued_date DATE NOT NULL,
  expiry_date DATE,
  active      BOOLEAN NOT NULL DEFAULT TRUE,
  FOREIGN KEY (member_id) REFERENCES member(member_id)
    ON DELETE CASCADE
    ON UPDATE CASCADE
) ENGINE=InnoDB;

-- 11) Staff / librarians
CREATE TABLE staff (
  staff_id    INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  first_name  VARCHAR(100) NOT NULL,
  last_name   VARCHAR(100) NOT NULL,
  email       VARCHAR(255) UNIQUE,
  role        VARCHAR(100) NOT NULL, -- e.g. Librarian, Admin, Technician
  hired_date  DATE,
  active      BOOLEAN DEFAULT TRUE
) ENGINE=InnoDB;

-- 12) Loans (borrowing history) -> each loan references a specific physical copy and a member
CREATE TABLE loan (
  loan_id        BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  copy_id        BIGINT UNSIGNED NOT NULL,
  member_id      INT UNSIGNED NOT NULL,
  staff_issued   INT UNSIGNED, -- staff who issued the loan
  loan_date      DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  due_date       DATETIME NOT NULL,
  return_date    DATETIME NULL,
  status         ENUM('active','returned','overdue','lost') NOT NULL DEFAULT 'active',
  fine_accrued   DECIMAL(8,2) NOT NULL DEFAULT 0.00,
  notes          VARCHAR(1000),
  CONSTRAINT fk_loan_copy FOREIGN KEY (copy_id)
    REFERENCES book_copy(copy_id)
    ON DELETE RESTRICT
    ON UPDATE CASCADE,
  CONSTRAINT fk_loan_member FOREIGN KEY (member_id)
    REFERENCES member(member_id)
    ON DELETE CASCADE
    ON UPDATE CASCADE,
  CONSTRAINT fk_loan_staff FOREIGN KEY (staff_issued)
    REFERENCES staff(staff_id)
    ON DELETE SET NULL
    ON UPDATE CASCADE,
  INDEX(member_id),
  INDEX(copy_id),
  INDEX(status)
) ENGINE=InnoDB;

-- 13) Reservations / Holds
CREATE TABLE reservation (
  reservation_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  book_id        INT UNSIGNED NOT NULL, -- reservation targets a logical book (first available copy)
  member_id      INT UNSIGNED NOT NULL,
  reserved_on    DATETIME DEFAULT CURRENT_TIMESTAMP,
  status         ENUM('active','fulfilled','cancelled','expired') NOT NULL DEFAULT 'active',
  expire_on      DATETIME,
  notes          VARCHAR(512),
  FOREIGN KEY (book_id)   REFERENCES book(book_id)   ON DELETE CASCADE ON UPDATE CASCADE,
  FOREIGN KEY (member_id) REFERENCES member(member_id) ON DELETE CASCADE ON UPDATE CASCADE,
  INDEX(member_id),
  INDEX(book_id)
) ENGINE=InnoDB;

-- 14) Fines / Payments
CREATE TABLE fine_payment (
  payment_id   BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  member_id    INT UNSIGNED NOT NULL,
  loan_id      BIGINT UNSIGNED,
  amount       DECIMAL(9,2) NOT NULL,
  paid_on      DATETIME DEFAULT CURRENT_TIMESTAMP,
  method       ENUM('cash','card','online') DEFAULT 'cash',
  notes        VARCHAR(512),
  FOREIGN KEY (member_id) REFERENCES member(member_id) ON DELETE CASCADE ON UPDATE CASCADE,
  FOREIGN KEY (loan_id)   REFERENCES loan(loan_id)     ON DELETE SET NULL ON UPDATE CASCADE,
  INDEX(member_id)
) ENGINE=InnoDB;

-- 15) Audit / activity log (optional, useful for tracking)
CREATE TABLE activity_log (
  log_id     BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  entity     VARCHAR(100) NOT NULL, -- e.g., 'loan','book_copy','member'
  entity_id  VARCHAR(64) NOT NULL,
  action     VARCHAR(50) NOT NULL,  -- e.g., 'create','update','delete','return'
  performed_by VARCHAR(100),
  performed_at DATETIME DEFAULT CURRENT_TIMESTAMP,
  details    TEXT
) ENGINE=InnoDB;

-- 16) Optional: view to show current loans for members (read-only)
CREATE OR REPLACE VIEW vw_active_loans AS
SELECT l.loan_id, l.copy_id, bc.barcode, b.title, l.member_id, m.first_name, m.last_name,
       l.loan_date, l.due_date, l.return_date, l.status
FROM loan l
JOIN book_copy bc ON l.copy_id = bc.copy_id
JOIN book b ON bc.book_id = b.book_id
JOIN member m ON l.member_id = m.member_id
WHERE l.status = 'active';

-- Useful constraints / triggers note:
-- Preventing double-loan of a copy is best enforced by application logic or a trigger that
-- checks book_copy.status before inserting a loan and updates it to 'on_loan'.
-- Alternatively, maintain status in book_copy and update it transactionally with loan inserts.

-- Example helper index: quickly find available copies of a book
CREATE INDEX idx_bookcopy_book_status ON book_copy(book_id, status);

