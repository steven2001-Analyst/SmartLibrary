
--CREATING DATABASE AND DATABASE TABLES

CREATE DATABASE smartlibrary_db;
GO

USE smartlibrary_db;
GO

-- ============================================================
-- SmartLibrary Management System - Tanzania Edition
-- Database Schema with Full Relationships
-- ============================================================

-- 1. BRANCHES

CREATE TABLE branches (
    branch_id          INT PRIMARY KEY,
    branch_name        VARCHAR(200) NOT NULL,
    address            VARCHAR(300) NOT NULL,
    city               VARCHAR(100) NOT NULL,
    region             VARCHAR(100) NOT NULL,
    zip_code           VARCHAR(20),
    phone              VARCHAR(20),
    email              VARCHAR(150),
    opening_hours      VARCHAR(50),
    established_date   DATE,
    capacity           INT CHECK (capacity > 0),
    status             VARCHAR(30) DEFAULT 'Active' CHECK (status IN ('Active', 'Under Renovation', 'Closed'))
);

-- 2. LIBRARIANS (FK: branch_id -> branches)

CREATE TABLE librarians (
    librarian_id   INT PRIMARY KEY,
    branch_id      INT NOT NULL,
    first_name     VARCHAR(100) NOT NULL,
    last_name      VARCHAR(100) NOT NULL,
    email          VARCHAR(150) NOT NULL UNIQUE,
    phone          VARCHAR(20),
    hire_date      DATE NOT NULL,
    position       VARCHAR(100),
    salary_tzs     DECIMAL(12,2) CHECK (salary_tzs >= 0),
    status         VARCHAR(30) DEFAULT 'Active' CHECK (status IN ('Active', 'On Leave', 'Terminated')),
    CONSTRAINT fk_librarian_branch
        FOREIGN KEY (branch_id) REFERENCES branches(branch_id)
        ON UPDATE CASCADE ON DELETE RESTRICT
);

-- 3. MEMBERS

CREATE TABLE members (
    member_id           INT PRIMARY KEY,
    first_name          VARCHAR(100) NOT NULL,
    last_name           VARCHAR(100) NOT NULL,
    email               VARCHAR(150) NOT NULL UNIQUE,
    phone               VARCHAR(20),
    address             VARCHAR(300),
    city                VARCHAR(100),
    region              VARCHAR(100),
    zip_code            VARCHAR(20),
    date_of_birth       DATE,
    membership_type     VARCHAR(30) NOT NULL CHECK (membership_type IN ('Kawaida', 'Bora', 'Mwanafunzi', 'Mzee', 'Shirika')),
    registration_date   DATE NOT NULL,
    expiry_date         DATE,
    max_books_allowed   INT DEFAULT 5 CHECK (max_books_allowed > 0),
    status              VARCHAR(30) DEFAULT 'Active' CHECK (status IN ('Active', 'Suspended', 'Expired', 'Pending')),
    CONSTRAINT chk_expiry_after_registration
        CHECK (expiry_date > registration_date)
);

-- 4. CATEGORIES
CREATE TABLE categories (
    category_id         INT PRIMARY KEY,
    category_name       VARCHAR(100) NOT NULL,
    description         TEXT,
    parent_category_id  INT,
    section_code        VARCHAR(20),
    shelf_range         VARCHAR(50),
    total_books         INT DEFAULT 0,
    CONSTRAINT fk_category_parent
        FOREIGN KEY (parent_category_id) REFERENCES categories(category_id)
        ON UPDATE CASCADE ON DELETE SET NULL
);

-- 5. PUBLISHERS
CREATE TABLE publishers (
    publisher_id     INT PRIMARY KEY,
    publisher_name   VARCHAR(200) NOT NULL,
    address          VARCHAR(300),
    city             VARCHAR(100),
    region           VARCHAR(100),
    country          VARCHAR(100) DEFAULT 'Tanzania',
    phone            VARCHAR(20),
    email            VARCHAR(150),
    website          VARCHAR(200),
    founded_year     INT CHECK (founded_year >= 1800 AND founded_year <= EXTRACT(YEAR FROM CURRENT_DATE)),
    specialization   VARCHAR(100)
);

-- 6. BOOKS (FK: category_id -> categories, publisher_id -> publishers, branch_id -> branches)
CREATE TABLE books (
    book_id            INT PRIMARY KEY,
    title              VARCHAR(500) NOT NULL,
    author             VARCHAR(200) NOT NULL,
    isbn               VARCHAR(20) UNIQUE,
    category_id        INT NOT NULL,
    publisher_id       INT NOT NULL,
    publication_year   INT CHECK (publication_year >= 1800 AND publication_year <= EXTRACT(YEAR FROM CURRENT_DATE)),
    edition            VARCHAR(50),
    language           VARCHAR(50) DEFAULT 'Kiswahili',
    page_count         INT CHECK (page_count > 0),
    price_tzs          DECIMAL(12,2) CHECK (price_tzs >= 0),
    format             VARCHAR(50) CHECK (format IN ('Hardcover', 'Paperback', 'Kitabu cha Kidijitali', 'Kitabu cha Sauti')),
    total_copies       INT DEFAULT 1 CHECK (total_copies >= 0),
    available_copies   INT DEFAULT 0 CHECK (available_copies >= 0),
    branch_id          INT NOT NULL,
    condition          VARCHAR(30) CHECK (condition IN ('Mpya', 'Bora zaidi', 'Nzuri', 'Kawaida', 'Chakavu', 'Haribika')),
    rack_number        VARCHAR(20),
    date_added         DATE DEFAULT CURRENT_DATE,
    description        TEXT,
    CONSTRAINT chk_copies_available
        CHECK (available_copies <= total_copies),
    CONSTRAINT fk_book_category
        FOREIGN KEY (category_id) REFERENCES categories(category_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_book_publisher
        FOREIGN KEY (publisher_id) REFERENCES publishers(publisher_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_book_branch
        FOREIGN KEY (branch_id) REFERENCES branches(branch_id)
        ON UPDATE CASCADE ON DELETE RESTRICT
);

-- 7. ISSUED_BOOKS (FK: member_id -> members, book_id -> books, librarian_id -> librarians)
CREATE TABLE issued_books (
    issue_id       INT PRIMARY KEY,
    book_id        INT NOT NULL,
    member_id      INT NOT NULL,
    librarian_id   INT NOT NULL,
    issue_date     DATE NOT NULL,
    due_date       DATE NOT NULL,
    status         VARCHAR(30) DEFAULT 'Imetolewa' CHECK (status IN ('Imetolewa', 'Imechelewa', 'Imepotea', 'Imerejeshwa')),
    notes          TEXT,
    CONSTRAINT chk_due_after_issue
        CHECK (due_date > issue_date),
    CONSTRAINT fk_issued_book
        FOREIGN KEY (book_id) REFERENCES books(book_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_issued_member
        FOREIGN KEY (member_id) REFERENCES members(member_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_issued_librarian
        FOREIGN KEY (librarian_id) REFERENCES librarians(librarian_id)
        ON UPDATE CASCADE ON DELETE RESTRICT
);

-- 8. RETURNED_BOOKS (FK: issue_id -> issued_books [One-to-One], book_id -> books, member_id -> members, librarian_id -> librarians)
CREATE TABLE returned_books (
    return_id            INT PRIMARY KEY,
    issue_id             INT NOT NULL UNIQUE,
    book_id              INT NOT NULL,
    member_id            INT NOT NULL,
    librarian_id         INT NOT NULL,
    return_date          DATE NOT NULL,
    condition_at_return  VARCHAR(30) CHECK (condition_at_return IN ('Bora zaidi', 'Nzuri', 'Kawaida', 'Chakavu', 'Haribika')),
    days_late            INT DEFAULT 0 CHECK (days_late >= 0),
    fine_applied_tzs     DECIMAL(12,2) DEFAULT 0.00 CHECK (fine_applied_tzs >= 0),
    notes                TEXT,
    CONSTRAINT fk_return_issue
        FOREIGN KEY (issue_id) REFERENCES issued_books(issue_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_return_book
        FOREIGN KEY (book_id) REFERENCES books(book_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_return_member
        FOREIGN KEY (member_id) REFERENCES members(member_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_return_librarian
        FOREIGN KEY (librarian_id) REFERENCES librarians(librarian_id)
        ON UPDATE CASCADE ON DELETE RESTRICT
);

-- 9. RESERVATIONS (FK: member_id -> members, book_id -> books)
CREATE TABLE reservations (
    reservation_id    INT PRIMARY KEY,
    book_id           INT NOT NULL,
    member_id         INT NOT NULL,
    reservation_date  DATE NOT NULL,
    status            VARCHAR(30) DEFAULT 'Inasubiri' CHECK (status IN ('Inasubiri', 'Imetimizwa', 'Imeghairiwa', 'Imeisha')),
    priority          VARCHAR(20) DEFAULT 'Kawaida' CHECK (priority IN ('Kawaida', 'Haraka', 'Dharura')),
    queue_position    INT CHECK (queue_position > 0),
    fulfilled_date    DATE,
    expiry_date       DATE,
    notes             TEXT,
    CONSTRAINT chk_fulfilled_after_reservation
        CHECK (fulfilled_date IS NULL OR fulfilled_date >= reservation_date),
    CONSTRAINT fk_reservation_book
        FOREIGN KEY (book_id) REFERENCES books(book_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_reservation_member
        FOREIGN KEY (member_id) REFERENCES members(member_id)
        ON UPDATE CASCADE ON DELETE RESTRICT
);

-- 10. FINES (FK: member_id -> members, issue_id -> issued_books [One-to-One], processed_by -> librarians)
CREATE TABLE fines (
    fine_id          INT PRIMARY KEY,
    member_id        INT NOT NULL,
    issue_id         INT NOT NULL UNIQUE,
    fine_date        DATE NOT NULL,
    fine_amount_tzs  DECIMAL(12,2) NOT NULL CHECK (fine_amount_tzs >= 0),
    fine_type        VARCHAR(50) NOT NULL CHECK (fine_type IN ('Ucheleweshaji', 'Kitabu kilichopotea', 'Kitabu kilichoharibika', 'Ada ya usindikaji')),
    days_overdue     INT DEFAULT 0 CHECK (days_overdue >= 0),
    amount_paid_tzs  DECIMAL(12,2) DEFAULT 0.00 CHECK (amount_paid_tzs >= 0),
    status           VARCHAR(30) DEFAULT 'Haijalipwa' CHECK (status IN ('Haijalipwa', 'Imelipwa', 'Imesamehwa', 'Sehemu')),
    payment_date     DATE,
    payment_method   VARCHAR(50) CHECK (payment_method IN ('Tasadhi', 'Kadi ya Mkopo', 'Kadi ya Malipo', 'Mtandao', 'M-Pesa', 'Tigo Pesa', 'Airtel Money', 'Halopesa')),
    waiver_reason    TEXT,
    processed_by     INT,
    CONSTRAINT chk_paid_not_exceed_fine
        CHECK (amount_paid_tzs <= fine_amount_tzs),
    CONSTRAINT fk_fine_member
        FOREIGN KEY (member_id) REFERENCES members(member_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_fine_issue
        FOREIGN KEY (issue_id) REFERENCES issued_books(issue_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_fine_processed_by
        FOREIGN KEY (processed_by) REFERENCES librarians(librarian_id)
        ON UPDATE CASCADE ON DELETE SET NULL
);

-- 11. AUDIT_LOGS (FK: book_id -> books, performed_by -> librarians)
CREATE TABLE audit_logs (
    log_id          INT PRIMARY KEY,
    book_id         INT NOT NULL,
    action          VARCHAR(100) NOT NULL,
    action_date     DATE NOT NULL,
    action_time     TIME NOT NULL,
    performed_by    INT NOT NULL,
    table_affected  VARCHAR(50) NOT NULL CHECK (table_affected IN ('books', 'members', 'issued_books', 'returned_books', 'reservations', 'fines', 'librarians', 'categories', 'publishers', 'branches')),
    record_id       INT,
    old_value       TEXT,
    new_value       TEXT,
    ip_address      VARCHAR(45),
    user_agent      VARCHAR(200),
    status          VARCHAR(30) CHECK (status IN ('Mafanikio', 'Imeshindwa', 'Sehemu')),
    details         TEXT,
    CONSTRAINT fk_audit_book
        FOREIGN KEY (book_id) REFERENCES books(book_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_audit_performed_by
        FOREIGN KEY (performed_by) REFERENCES librarians(librarian_id)
        ON UPDATE CASCADE ON DELETE RESTRICT
);


-- ============================================================
-- INDEXES for Performance
-- ============================================================
CREATE INDEX idx_librarians_branch        ON librarians(branch_id);
CREATE INDEX idx_books_category           ON books(category_id);
CREATE INDEX idx_books_publisher          ON books(publisher_id);
CREATE INDEX idx_books_branch             ON books(branch_id);
CREATE INDEX idx_issued_books_book        ON issued_books(book_id);
CREATE INDEX idx_issued_books_member      ON issued_books(member_id);
CREATE INDEX idx_issued_books_librarian   ON issued_books(librarian_id);
CREATE INDEX idx_issued_books_status      ON issued_books(status);
CREATE INDEX idx_issued_books_due_date    ON issued_books(due_date);
CREATE INDEX idx_returned_books_issue     ON returned_books(issue_id);
CREATE INDEX idx_returned_books_member    ON returned_books(member_id);
CREATE INDEX idx_reservations_book        ON reservations(book_id);
CREATE INDEX idx_reservations_member      ON reservations(member_id);
CREATE INDEX idx_reservations_status      ON reservations(status);
CREATE INDEX idx_fines_member             ON fines(member_id);
CREATE INDEX idx_fines_issue              ON fines(issue_id);
CREATE INDEX idx_fines_status             ON fines(status);
CREATE INDEX idx_audit_logs_book          ON audit_logs(book_id);
CREATE INDEX idx_audit_logs_performed_by  ON audit_logs(performed_by);
CREATE INDEX idx_audit_logs_action_date   ON audit_logs(action_date);
CREATE INDEX idx_categories_parent        ON categories(parent_category_id);
CREATE INDEX idx_members_status           ON members(status);
CREATE INDEX idx_members_membership_type  ON members(membership_type);


-- ============================================================
-- RELATIONSHIP SUMMARY
-- ============================================================
--
--  Parent Table     Child Table       FK Column        Relationship
--  ---------------  ----------------  ---------------  ------------
--  branches         librarians        branch_id        One-to-Many
--  categories       books             category_id      One-to-Many
--  publishers       books             publisher_id     One-to-Many
--  branches         books             branch_id        One-to-Many
--  members          issued_books      member_id        One-to-Many
--  books            issued_books      book_id          One-to-Many
--  librarians       issued_books      librarian_id     One-to-Many
--  issued_books     returned_books    issue_id         One-to-One
--  books            returned_books    book_id          One-to-Many
--  members          returned_books    member_id        One-to-Many
--  librarians       returned_books    librarian_id     One-to-Many
--  members          reservations      member_id        One-to-Many
--  books            reservations      book_id          One-to-Many
--  members          fines             member_id        One-to-Many
--  issued_books     fines             issue_id         One-to-One
--  librarians       fines             processed_by     One-to-Many
--  books            audit_logs        book_id          One-to-Many
--  librarians       audit_logs        performed_by     One-to-Many
--  categories       categories        parent_category_id Self-Referencing
--