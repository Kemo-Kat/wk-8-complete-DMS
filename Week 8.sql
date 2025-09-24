

-- Library Management System Database
-- Created by: AI Assistant
-- Date: 2024-01-15

-- Create the database
CREATE DATABASE IF NOT EXISTS library_management_system;
USE library_management_system;

-- Drop existing tables (if any) in correct order to handle foreign key constraints
DROP TABLE IF EXISTS book_loans;
DROP TABLE IF EXISTS book_reservations;
DROP TABLE IF EXISTS book_authors;
DROP TABLE IF EXISTS book_copies;
DROP TABLE IF EXISTS books;
DROP TABLE IF EXISTS authors;
DROP TABLE IF EXISTS publishers;
DROP TABLE IF EXISTS library_members;
DROP TABLE IF EXISTS library_staff;
DROP TABLE IF EXISTS departments;
DROP TABLE IF EXISTS book_categories;

-- 1. Book Categories Table (Lookup table)
CREATE TABLE book_categories (
    category_id INT AUTO_INCREMENT PRIMARY KEY,
    category_name VARCHAR(100) NOT NULL UNIQUE,
    description TEXT,
    created_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- 2. Publishers Table
CREATE TABLE publishers (
    publisher_id INT AUTO_INCREMENT PRIMARY KEY,
    publisher_name VARCHAR(200) NOT NULL,
    address VARCHAR(255),
    city VARCHAR(100),
    state VARCHAR(100),
    country VARCHAR(100),
    phone VARCHAR(20),
    email VARCHAR(150),
    website VARCHAR(200),
    established_year YEAR,
    CONSTRAINT chk_publisher_email CHECK (email LIKE '%@%.%')
);

-- 3. Authors Table
CREATE TABLE authors (
    author_id INT AUTO_INCREMENT PRIMARY KEY,
    first_name VARCHAR(100) NOT NULL,
    last_name VARCHAR(100) NOT NULL,
    birth_date DATE,
    death_date DATE,
    nationality VARCHAR(100),
    biography TEXT,
    CONSTRAINT chk_author_dates CHECK (death_date IS NULL OR birth_date < death_date)
);

-- 4. Books Table (Main entity)
CREATE TABLE books (
    book_id INT AUTO_INCREMENT PRIMARY KEY,
    isbn VARCHAR(20) UNIQUE NOT NULL,
    title VARCHAR(500) NOT NULL,
    edition VARCHAR(50),
    publication_year YEAR,
    category_id INT NOT NULL,
    publisher_id INT NOT NULL,
    language VARCHAR(50) DEFAULT 'English',
    page_count INT,
    summary TEXT,
    price DECIMAL(10,2),
    created_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    last_updated TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    
    CONSTRAINT fk_book_category 
        FOREIGN KEY (category_id) REFERENCES book_categories(category_id)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT fk_book_publisher 
        FOREIGN KEY (publisher_id) REFERENCES publishers(publisher_id)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT chk_publication_year CHECK (publication_year BETWEEN 1500 AND YEAR(CURRENT_DATE)),
    CONSTRAINT chk_page_count CHECK (page_count > 0)
);

-- 5. Book-Authors Relationship Table (Many-to-Many)
CREATE TABLE book_authors (
    book_id INT,
    author_id INT,
    author_order INT NOT NULL DEFAULT 1,
    
    PRIMARY KEY (book_id, author_id),
    CONSTRAINT fk_ba_book 
        FOREIGN KEY (book_id) REFERENCES books(book_id)
        ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_ba_author 
        FOREIGN KEY (author_id) REFERENCES authors(author_id)
        ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT chk_author_order CHECK (author_order > 0)
);

-- 6. Book Copies Table (One-to-Many with Books)
CREATE TABLE book_copies (
    copy_id INT AUTO_INCREMENT PRIMARY KEY,
    book_id INT NOT NULL,
    barcode VARCHAR(50) UNIQUE NOT NULL,
    acquisition_date DATE NOT NULL,
    acquisition_cost DECIMAL(8,2),
    condition ENUM('Excellent', 'Good', 'Fair', 'Poor', 'Damaged') DEFAULT 'Good',
    status ENUM('Available', 'Checked Out', 'Reserved', 'Under Repair', 'Lost') DEFAULT 'Available',
    location VARCHAR(100),
    notes TEXT,
    
    CONSTRAINT fk_copy_book 
        FOREIGN KEY (book_id) REFERENCES books(book_id)
        ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT chk_acquisition_date CHECK (acquisition_date <= CURRENT_DATE)
);

-- 7. Departments Table (for staff organization)
CREATE TABLE departments (
    department_id INT AUTO_INCREMENT PRIMARY KEY,
    department_name VARCHAR(100) NOT NULL UNIQUE,
    description TEXT,
    phone_extension VARCHAR(10)
);

-- 8. Library Staff Table
CREATE TABLE library_staff (
    staff_id INT AUTO_INCREMENT PRIMARY KEY,
    first_name VARCHAR(100) NOT NULL,
    last_name VARCHAR(100) NOT NULL,
    email VARCHAR(150) UNIQUE NOT NULL,
    phone VARCHAR(20),
    department_id INT NOT NULL,
    position VARCHAR(100) NOT NULL,
    hire_date DATE NOT NULL,
    salary DECIMAL(10,2),
    status ENUM('Active', 'On Leave', 'Terminated') DEFAULT 'Active',
    
    CONSTRAINT fk_staff_department 
        FOREIGN KEY (department_id) REFERENCES departments(department_id)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT chk_hire_date CHECK (hire_date <= CURRENT_DATE),
    CONSTRAINT chk_salary CHECK (salary >= 0)
);

-- 9. Library Members Table
CREATE TABLE library_members (
    member_id INT AUTO_INCREMENT PRIMARY KEY,
    first_name VARCHAR(100) NOT NULL,
    last_name VARCHAR(100) NOT NULL,
    email VARCHAR(150) UNIQUE NOT NULL,
    phone VARCHAR(20),
    address VARCHAR(255),
    city VARCHAR(100),
    state VARCHAR(100),
    zip_code VARCHAR(20),
    membership_type ENUM('Student', 'Faculty', 'Staff', 'Community', 'Premium') DEFAULT 'Community',
    membership_start_date DATE NOT NULL,
    membership_end_date DATE,
    status ENUM('Active', 'Suspended', 'Expired', 'Cancelled') DEFAULT 'Active',
    max_books_allowed INT DEFAULT 5,
    
    CONSTRAINT chk_membership_dates CHECK (membership_end_date IS NULL OR membership_start_date < membership_end_date),
    CONSTRAINT chk_max_books CHECK (max_books_allowed BETWEEN 1 AND 20)
);

-- 10. Book Loans Table (Transactions)
CREATE TABLE book_loans (
    loan_id INT AUTO_INCREMENT PRIMARY KEY,
    copy_id INT NOT NULL,
    member_id INT NOT NULL,
    staff_id INT NOT NULL,
    checkout_date DATE NOT NULL,
    due_date DATE NOT NULL,
    return_date DATE,
    fine_amount DECIMAL(8,2) DEFAULT 0,
    fine_paid BOOLEAN DEFAULT FALSE,
    
    CONSTRAINT fk_loan_copy 
        FOREIGN KEY (copy_id) REFERENCES book_copies(copy_id)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT fk_loan_member 
        FOREIGN KEY (member_id) REFERENCES library_members(member_id)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT fk_loan_staff 
        FOREIGN KEY (staff_id) REFERENCES library_staff(staff_id)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT chk_loan_dates CHECK (
        checkout_date <= due_date AND 
        (return_date IS NULL OR checkout_date <= return_date)
    ),
    CONSTRAINT chk_fine_amount CHECK (fine_amount >= 0)
);

-- 11. Book Reservations Table
CREATE TABLE book_reservations (
    reservation_id INT AUTO_INCREMENT PRIMARY KEY,
    book_id INT NOT NULL,
    member_id INT NOT NULL,
    reservation_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    status ENUM('Pending', 'Fulfilled', 'Cancelled') DEFAULT 'Pending',
    priority INT DEFAULT 1,
    notes TEXT,
    
    CONSTRAINT fk_reservation_book 
        FOREIGN KEY (book_id) REFERENCES books(book_id)
        ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_reservation_member 
        FOREIGN KEY (member_id) REFERENCES library_members(member_id)
        ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT chk_priority CHECK (priority > 0),
    CONSTRAINT uq_active_reservation UNIQUE (book_id, member_id, status)
);

-- Create indexes for better performance
CREATE INDEX idx_books_title ON books(title);
CREATE INDEX idx_books_isbn ON books(isbn);
CREATE INDEX idx_members_email ON library_members(email);
CREATE INDEX idx_loans_dates ON book_loans(checkout_date, due_date);
CREATE INDEX idx_copies_status ON book_copies(status);
CREATE INDEX idx_authors_name ON authors(last_name, first_name);

-- Insert sample data for demonstration
INSERT INTO book_categories (category_name, description) VALUES
('Fiction', 'Imaginative literary works'),
('Science Fiction', 'Futuristic and scientific themes'),
('Mystery', 'Crime and detective stories'),
('Biography', 'Accounts of peoples lives'),
('Science', 'Scientific and technical books'),
('History', 'Historical events and accounts'),
('Technology', 'Computer science and IT'),
('Art', 'Visual arts and design');

INSERT INTO departments (department_name, description, phone_extension) VALUES
('Circulation', 'Handles book loans and returns', '101'),
('Reference', 'Research assistance and information', '102'),
('Technical Services', 'Cataloging and technical processing', '103'),
('Administration', 'Library management and administration', '104');

INSERT INTO publishers (publisher_name, city, country, established_year) VALUES
('Penguin Random House', 'New York', 'USA', 2013),
('HarperCollins', 'New York', 'USA', 1989),
('Simon & Schuster', 'New York', 'USA', 1924),
('Oxford University Press', 'Oxford', 'UK', 1586);

INSERT INTO authors (first_name, last_name, birth_date, nationality) VALUES
('George', 'Orwell', '1903-06-25', 'British'),
('J.K.', 'Rowling', '1965-07-31', 'British'),
('Isaac', 'Asimov', '1920-01-02', 'American'),
('Agatha', 'Christie', '1890-09-15', 'British'),
('Stephen', 'Hawking', '1942-01-08', 'British');

INSERT INTO library_staff (first_name, last_name, email, department_id, position, hire_date) VALUES
('Sarah', 'Johnson', 's.johnson@library.edu', 1, 'Circulation Manager', '2020-03-15'),
('Michael', 'Chen', 'm.chen@library.edu', 2, 'Reference Librarian', '2021-06-01'),
('Emily', 'Davis', 'e.davis@library.edu', 3, 'Cataloging Specialist', '2019-11-20');

INSERT INTO library_members (first_name, last_name, email, membership_type, membership_start_date) VALUES
('John', 'Smith', 'john.smith@email.com', 'Student', '2024-01-01'),
('Maria', 'Garcia', 'maria.garcia@email.com', 'Faculty', '2023-09-15'),
('David', 'Brown', 'david.brown@email.com', 'Community', '2024-01-10');

-- Display table relationships information
SELECT 
    TABLE_NAME,
    COLUMN_NAME,
    CONSTRAINT_NAME,
    REFERENCED_TABLE_NAME,
    REFERENCED_COLUMN_NAME
FROM information_schema.KEY_COLUMN_USAGE
WHERE TABLE_SCHEMA = 'library_management_system' 
AND REFERENCED_TABLE_NAME IS NOT NULL
ORDER BY TABLE_NAME;

-- Show database summary
SELECT 
    'Database Created Successfully' as status,
    'Library Management System' as system_name,
    CURRENT_TIMESTAMP as created_time;