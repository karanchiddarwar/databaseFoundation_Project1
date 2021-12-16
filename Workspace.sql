--Load Tables
SELECT * FROM project1_books_load;
SELECT * FROM project1_book_copies_load;
SELECT * FROM project1_borrowers_load;
SELECT * FROM project1_library_branch_load;

SELECT * FROM project1_books; --25000
SELECT * FROM project1_authors; --15649
SELECT * FROM project1_book_authors; --30240
SELECT * FROM project1_library_branch; --5
SELECT * FROM project1_book_copies ORDER BY isbn, branch_id; --94338
SELECT * FROM project1_borrower; --1000
SELECT * FROM project1_book_loans; --400
SELECT * FROM project1_fines; --50

--Required Tables
--1
--Book

--DROP TABLE project1_books;
--rollback;

CREATE TABLE project1_books (
isbn VARCHAR2(26 BYTE),
title VARCHAR2(1024 BYTE),
PRIMARY KEY (isbn));

SELECT * FROM project1_books;
SELECT COUNT(*) FROM project1_books; -- 25,000

INSERT INTO project1_books (isbn, title)
SELECT TRIM(isbn10), TRIM(title) FROM project1_books_load;

COMMIT;



--2
--Authors

--DROP TABLE project1_authors;
--rollback;


CREATE TABLE project1_authors (
author_id NUMBER GENERATED ALWAYS as IDENTITY(START with 100001 INCREMENT by 1),
name VARCHAR2(1024 BYTE),
PRIMARY KEY (author_id));

SELECT * FROM project1_authors ORDER BY author_id;
SELECT COUNT(*) FROM project1_authors; --15649

--Get Distinct Authors from books_load table
--Creating a Dummy Table to temporarily hold values
--book_authors_dummy table contains unique list of authors along with their book(isbn)
CREATE TABLE book_authors_dummy (
author VARCHAR2(1024 BYTE),
isbn VARCHAR2(26 BYTE));

SELECT * FROM book_authors_dummy; --WHERE isbn = '3499151502'
SELECT DISTINCT(author) FROM book_authors_dummy;
SELECT COUNT(DISTINCT(author)) FROM book_authors_dummy; --15649

--PL/SQL to fetch comma seperated Authors and store that in book_authors_dummy
BEGIN
FOR temp IN (SELECT author, isbn10 FROM project1_books_load)
LOOP
    IF (regexp_count(temp.author, ',') + 1) = 1 THEN
        INSERT INTO book_authors_dummy (author, isbn) VALUES (temp.author, temp.isbn10);
    ELSIF (regexp_count(temp.author, ',') + 1) = 2 THEN
        INSERT INTO book_authors_dummy (author, isbn) VALUES (regexp_substr(temp.author, '[^,]+', 1, 1), temp.isbn10);
        INSERT INTO book_authors_dummy (author, isbn) VALUES (regexp_substr(temp.author, '[^,]+', 1, 2), temp.isbn10);
    ELSIF (regexp_count(temp.author, ',') + 1) = 3 THEN
        INSERT INTO book_authors_dummy (author, isbn) VALUES (regexp_substr(temp.author, '[^,]+', 1, 1), temp.isbn10);
        INSERT INTO book_authors_dummy (author, isbn) VALUES (regexp_substr(temp.author, '[^,]+', 1, 2), temp.isbn10);
        INSERT INTO book_authors_dummy (author, isbn) VALUES (regexp_substr(temp.author, '[^,]+', 1, 3), temp.isbn10);
    ELSIF (regexp_count(temp.author, ',') + 1) = 4 THEN
        INSERT INTO book_authors_dummy (author, isbn) VALUES (regexp_substr(temp.author, '[^,]+', 1, 1), temp.isbn10);
        INSERT INTO book_authors_dummy (author, isbn) VALUES (regexp_substr(temp.author, '[^,]+', 1, 2), temp.isbn10);
        INSERT INTO book_authors_dummy (author, isbn) VALUES (regexp_substr(temp.author, '[^,]+', 1, 3), temp.isbn10);
        INSERT INTO book_authors_dummy (author, isbn) VALUES (regexp_substr(temp.author, '[^,]+', 1, 4), temp.isbn10);
    ELSIF (regexp_count(temp.author, ',') + 1) = 5 THEN
        INSERT INTO book_authors_dummy (author, isbn) VALUES (regexp_substr(temp.author, '[^,]+', 1, 1), temp.isbn10);
        INSERT INTO book_authors_dummy (author, isbn) VALUES (regexp_substr(temp.author, '[^,]+', 1, 2), temp.isbn10);
        INSERT INTO book_authors_dummy (author, isbn) VALUES (regexp_substr(temp.author, '[^,]+', 1, 3), temp.isbn10);
        INSERT INTO book_authors_dummy (author, isbn) VALUES (regexp_substr(temp.author, '[^,]+', 1, 4), temp.isbn10);
        INSERT INTO book_authors_dummy (author, isbn) VALUES (regexp_substr(temp.author, '[^,]+', 1, 5), temp.isbn10);
    END IF;
END LOOP;
END;
/


--Insert distinct authors from book_authors_dummy to project1_authors table
INSERT INTO project1_authors (name) 
SELECT DISTINCT author FROM book_authors_dummy;

--Drop dummy table
--DROP TABLE book_authors_dummy;

SELECT COUNT(*) FROM project1_authors; -- 15649
  
COMMIT;



--3
--Book Authors

--DROP TABLE project1_book_authors;
--rollback;

CREATE TABLE project1_book_authors (
author_id NUMBER(38,0),
isbn VARCHAR2(26 BYTE));

SELECT * FROM project1_book_authors;
SELECT COUNT(*) FROM project1_book_authors; --30240

SELECT ba_dummy.author AS author_name, ba_dummy.isbn AS isbn, a.author_id AS author_id FROM book_authors_dummy ba_dummy
INNER JOIN project1_authors a ON TRIM(a.name) = TRIM(ba_dummy.author);

--INSERTING values in book_authors table by joining authors table (which contains author_id) with book_authors_dummy (which contains author name and isbn)
INSERT INTO project1_book_authors (author_id, isbn)
SELECT DISTINCT temp.author_id, temp.isbn FROM(
SELECT ba_dummy.author AS author_name, ba_dummy.isbn AS isbn, a.author_id AS author_id FROM book_authors_dummy ba_dummy
INNER JOIN project1_authors a ON TRIM(a.name) = TRIM(ba_dummy.author)) temp;


--Primary Key Addition

CREATE INDEX book_authors_idx ON project1_book_authors(author_id,isbn);

ALTER TABLE project1_book_authors ADD CONSTRAINT pk_authorID_isbn PRIMARY KEY (author_id, isbn);

--CREATE INDEX book_authors_idx ON project1_book_authors(author_id);
--ALTER TABLE project1_book_authors ADD CONSTRAINT pk_authorID PRIMARY KEY (author_id) NOVALIDATE;
--ALTER TABLE project1_book_authors DROP CONSTRAINT pk_authorID;
--DROP INDEX book_authors_idx;

--Foreign Key Addition
ALTER TABLE project1_book_authors
ADD CONSTRAINT AuthorID_FK
FOREIGN KEY (author_id) REFERENCES project1_authors(author_id);

ALTER TABLE project1_book_authors
ADD CONSTRAINT ISBN_FK
FOREIGN KEY (isbn) REFERENCES project1_books(isbn);

COMMIT;



--4
--Library_branch

--DROP TABLE project1_library_branch;
--rollback;

CREATE TABLE project1_library_branch (
branch_id NUMBER(38,0),
branch_name VARCHAR2(26 BYTE),
address VARCHAR2(128 BYTE),
PRIMARY KEY (branch_id));

SELECT * FROM project1_library_branch;
SELECT COUNT(*) FROM project1_library_branch; --5

INSERT INTO project1_library_branch 
SELECT * FROM project1_library_branch_load;

COMMIT;



--5
--Book_copies

--DROP TABLE project1_book_copies;
--rollback;

CREATE TABLE project1_book_copies (
book_id NUMBER GENERATED ALWAYS as IDENTITY(START with 200001 INCREMENT by 1),
isbn VARCHAR2(26 BYTE),
branch_id NUMBER(38,0),
PRIMARY KEY (book_id));

SELECT * FROM project1_book_copies ORDER BY isbn, branch_id;
SELECT COUNT(*) FROM project1_book_copies; --94338

--PL SQL to insert data

BEGIN
FOR temp IN (SELECT book_id, branch_id, no_of_copies FROM project1_book_copies_load WHERE no_of_copies <> 0 ORDER BY book_id, branch_id)
LOOP
FOR i IN 1..temp.no_of_copies
LOOP
INSERT INTO project1_book_copies (isbn,branch_id) VALUES (temp.book_id, temp.branch_id);
END LOOP;
END LOOP;
END;
/

--Foreign Key Addition
ALTER TABLE project1_book_copies
ADD CONSTRAINT ISBN_BC_FK
FOREIGN KEY (isbn) REFERENCES project1_books(isbn);

ALTER TABLE project1_book_copies
ADD CONSTRAINT BranchID_FK
FOREIGN KEY (branch_id) REFERENCES project1_library_branch(branch_id);

COMMIT;



--6
--Borrower

--DROP TABLE project1_borrower;
--rollback;

CREATE TABLE project1_borrower (
card_no VARCHAR2(26 BYTE),
ssn VARCHAR2(26 BYTE),
fname VARCHAR2(26 BYTE),
lname VARCHAR2(26 BYTE),
address VARCHAR2(1024 BYTE),
phone VARCHAR2(26 BYTE),
PRIMARY KEY (card_no));

SELECT * FROM project1_borrower;
SELECT COUNT(*) FROM project1_borrower; --1000

INSERT INTO project1_borrower(card_no, ssn, fname, lname, address, phone)
SELECT id0000id, ssn, first_name, last_name, address, phone FROM project1_borrowers_load;

COMMIT;



--7
--Book_loans

--DROP TABLE project1_book_loans;
--rollback;

CREATE TABLE project1_book_loans (
loan_id NUMBER GENERATED ALWAYS as IDENTITY(START with 300001 INCREMENT by 1),
book_id NUMBER(38,0),
card_no VARCHAR2(26 BYTE),
date_out DATE,
due_date DATE,
date_in DATE,
PRIMARY KEY (loan_id));

SELECT * FROM project1_book_loans;
SELECT COUNT(*) FROM project1_book_loans;

--Foreign Key Addition
ALTER TABLE project1_book_loans
ADD CONSTRAINT BookID_FK
FOREIGN KEY (book_id) REFERENCES project1_book_copies(book_id);

ALTER TABLE project1_book_loans
ADD CONSTRAINT CardNO_FK
FOREIGN KEY (card_no) REFERENCES project1_borrower(card_no);

COMMIT;



--8
--Fines

--DROP TABLE project1_fines;
--rollback;

CREATE TABLE project1_fines (
loan_id NUMBER,
fine_amt NUMBER(38,1),
paid VARCHAR2(26 BYTE));

SELECT * FROM project1_fines;
SELECT COUNT(*) FROM project1_fines; --50

--Primary Key Addition
ALTER TABLE project1_fines
ADD CONSTRAINT LoanID_PK PRIMARY KEY (loan_id);

--Foreign Key Addition
ALTER TABLE project1_fines
ADD CONSTRAINT LoanID_FK
FOREIGN KEY (loan_id) REFERENCES project1_book_loans(loan_id);


COMMIT;


----------------------------------------------------------------------------------------------------------------------------------------------------------------------------


--Data Load, Normalization, data generation 


--2
--Book Search and Availability
--Final
SELECT f.isbn, f.title, f.authors, f.branch_availability FROM (
SELECT t.isbn AS isbn, b.title AS title, t.authors AS authors, book_copies.available_at_branch AS branch_availability, t.isbn||b.title||t.authors AS search_string FROM project1_books b
INNER JOIN (SELECT ba.isbn AS isbn, LISTAGG(DISTINCT(a.name), ', ') AS authors FROM project1_book_authors ba
INNER JOIN project1_authors a ON ba.author_id = a.author_id
GROUP BY ba.isbn) t ON b.isbn = t.isbn
INNER JOIN (SELECT isbn, LISTAGG(DISTINCT(branch_id), ', ') AS available_at_branch FROM project1_book_copies GROUP BY isbn) book_copies ON book_copies.isbn = b.isbn) f
WHERE LOWER(f.search_string) LIKE '%eye%'; --INPUT



--3
--Book_loans record sorting
SELECT c_no AS borrower, b_id AS book FROM(
SELECT b.*, bc.*, DENSE_RANK() OVER(order by c_no) as borrower_rank, ROW_NUMBER() OVER(partition by c_no order by c_no,b_id) as borrower_book_rank FROM(
SELECT * FROM(
SELECT *
FROM (
SELECT bc.book_id AS b_id
FROM project1_book_copies bc
ORDER BY DBMS_RANDOM.RANDOM)
WHERE ROWNUM<=100)) bc,
(SELECT * FROM(
SELECT *
FROM (
SELECT b.card_no AS c_no
FROM project1_borrower b
ORDER BY DBMS_RANDOM.RANDOM)
WHERE ROWNUM<=200)) b)
WHERE borrower_rank = borrower_book_rank OR borrower_rank = borrower_book_rank - 1 OR (borrower_rank = 100 AND borrower_book_rank = 1) 
OR borrower_rank = borrower_book_rank + 100 OR borrower_rank = borrower_book_rank + 101 OR (borrower_rank = 101 AND borrower_book_rank = 2);


--Book_loans data load
--Insert Recors In Book_loans
DECLARE

startDate  DATE := TO_DATE('01-JAN-2012');
i NUMBER := 0;
row_number NUMBER := 1;

BEGIN

FOR temp IN (SELECT c_no AS borrower, b_id AS book FROM(
SELECT b.*, bc.*, DENSE_RANK() OVER(order by c_no) as borrower_rank, ROW_NUMBER() OVER(partition by c_no order by c_no,b_id) as borrower_book_rank FROM(
SELECT * FROM(
SELECT *
FROM (
SELECT bc.book_id AS b_id
FROM project1_book_copies bc
ORDER BY DBMS_RANDOM.RANDOM)
WHERE ROWNUM<=100)) bc,
(SELECT * FROM(
SELECT *
FROM (
SELECT b.card_no AS c_no
FROM project1_borrower b
ORDER BY DBMS_RANDOM.RANDOM)
WHERE ROWNUM<=200)) b)
WHERE borrower_rank = borrower_book_rank OR borrower_rank = borrower_book_rank - 1 OR (borrower_rank = 100 AND borrower_book_rank = 1) 
OR borrower_rank = borrower_book_rank + 100 OR borrower_rank = borrower_book_rank + 101 OR (borrower_rank = 101 AND borrower_book_rank = 2))

LOOP

IF (row_number > 0 AND row_number <= 300) THEN
INSERT INTO project1_book_loans (book_id,card_no,date_out,due_date,date_in) VALUES (temp.book, temp.borrower,(startDate+i),(startDate+i+2),(startDate+i+2));
i := i+3;
row_number := row_number+1;

ELSIF (row_number > 300 AND row_number <= 310 AND MOD(row_number, 2) <> 0) THEN
INSERT INTO project1_book_loans (book_id,card_no,date_out,due_date,date_in) VALUES (temp.book, temp.borrower,(startDate+i),(startDate+i+2),(startDate+i+3));
i := i+3;
row_number := row_number+1;

ELSIF (row_number > 310 AND row_number <= 320 AND MOD(row_number, 2) <> 0) THEN
INSERT INTO project1_book_loans (book_id,card_no,date_out,due_date,date_in) VALUES (temp.book, temp.borrower,(startDate+i),(startDate+i+2),(startDate+i+4));
i := i+4;
row_number := row_number+1;

ELSIF (row_number > 320 AND row_number <= 330 AND MOD(row_number, 2) <> 0) THEN
INSERT INTO project1_book_loans (book_id,card_no,date_out,due_date,date_in) VALUES (temp.book, temp.borrower,(startDate+i),(startDate+i+2),(startDate+i+5));
i := i+4;
row_number := row_number+1;

ELSIF (row_number > 330 AND row_number <= 340 AND MOD(row_number, 2) <> 0) THEN
INSERT INTO project1_book_loans (book_id,card_no,date_out,due_date,date_in) VALUES (temp.book, temp.borrower,(startDate+i),(startDate+i+2),(startDate+i+6));
i := i+5;
row_number := row_number+1;

ELSIF (row_number > 340 AND row_number <= 350 AND MOD(row_number, 2) <> 0) THEN
INSERT INTO project1_book_loans (book_id,card_no,date_out,due_date,date_in) VALUES (temp.book, temp.borrower,(startDate+i),(startDate+i+2),(startDate+i+7));
i := i+5;
row_number := row_number+1;

ELSIF (row_number > 350 AND row_number <= 360 AND MOD(row_number, 2) <> 0) THEN
INSERT INTO project1_book_loans (book_id,card_no,date_out,due_date,date_in) VALUES (temp.book, temp.borrower,(startDate+i),(startDate+i+2),(startDate+i+8));
i := i+6;
row_number := row_number+1;

ELSIF (row_number > 360 AND row_number <= 370 AND MOD(row_number, 2) <> 0) THEN
INSERT INTO project1_book_loans (book_id,card_no,date_out,due_date,date_in) VALUES (temp.book, temp.borrower,(startDate+i),(startDate+i+2),(startDate+i+9));
i := i+6;
row_number := row_number+1;

ELSIF (row_number > 370 AND row_number <= 380 AND MOD(row_number, 2) <> 0) THEN
INSERT INTO project1_book_loans (book_id,card_no,date_out,due_date,date_in) VALUES (temp.book, temp.borrower,(startDate+i),(startDate+i+2),(startDate+i+10));
i := i+7;
row_number := row_number+1;

ELSIF (row_number > 380 AND row_number <= 390 AND MOD(row_number, 2) <> 0) THEN
INSERT INTO project1_book_loans (book_id,card_no,date_out,due_date,date_in) VALUES (temp.book, temp.borrower,(startDate+i),(startDate+i+2),(startDate+i+11));
i := i+7;
row_number := row_number+1;

ELSIF (row_number > 390 AND row_number <= 400 AND MOD(row_number, 2) <> 0) THEN
INSERT INTO project1_book_loans (book_id,card_no,date_out,due_date,date_in) VALUES (temp.book, temp.borrower,(startDate+i),(startDate+i+2),(startDate+i+12));
i := i+8;
row_number := row_number+1;

ELSE
INSERT INTO project1_book_loans (book_id,card_no,date_out,due_date,date_in) VALUES (temp.book, temp.borrower,(startDate+i),(startDate+i+2),(startDate+i+2));
i := i+8;
row_number := row_number+1;

END IF;
END LOOP;
END;
/


--Validating exactly 200 Unique borrowers in Book Loans Table
SELECT COUNT(DISTINCT card_no) FROM project1_book_loans; --200

--Validating exactly 100 Unique books in Book Loans Table
SELECT COUNT(DISTINCT book_id) FROM project1_book_loans; --100

--Validating exactly 400 records in Book Loans Table
SELECT COUNT(*) FROM project1_book_loans; --400

SELECT * FROM project1_book_loans;


--Insert Records in Fines Table
BEGIN

FOR temp IN (SELECT loan_id, book_id, card_no, date_out, due_date, date_in, TO_NUMBER(date_in - due_date) AS fine_amount, MOD(ROWNUM, 3) AS is_fine_applicable  FROM project1_book_loans WHERE ((date_in - due_date) >= 1))
    LOOP
        IF temp.is_fine_applicable = 0 THEN
        INSERT INTO project1_fines (loan_id, fine_amt, paid) VALUES (temp.loan_id, temp.fine_amount * 15, 'NO');
        ELSE
        INSERT INTO project1_fines (loan_id, fine_amt, paid) VALUES (temp.loan_id, temp.fine_amount * 15, 'YES');
        END IF;
    END LOOP;

END;
/

--Validating exactly 50 records in Fines Table
SELECT COUNT(*) FROM project1_fines; --50

SELECT * FROM project1_fines;

SELECT * FROM project1_book_loans;

--Validating exactly 50 unique card_no in Fines Table
SELECT COUNT(DISTINCT temp.card_no) FROM(
SELECT bl.card_no AS card_no, f.loan_id FROM project1_book_loans bl
INNER JOIN project1_fines f ON bl.loan_id = f.loan_id) temp; --50

COMMIT;










----------------------------------------------------------------------------------------------------------------------------------------------------------------------------

--BOOK AUTHORS Table Workspace

--DROP TABLE book_authors_dummy;

CREATE TABLE book_authors_dummy (
author VARCHAR2(1024 BYTE),
isbn VARCHAR2(26 BYTE));

SELECT * FROM book_authors_dummy WHERE LOWER(author) LIKE 'h%' ORDER BY author;
SELECT COUNT(DISTINCT(author)) FROM book_authors_dummy;

SELECT * FROM book_authors_dummy;


----------------------------------------------------------------------------------------------------------------------------------------------------------------------------

--Reports

--Top 10 Books with most copies. Include Book Title and Author Name
SELECT bc.isbn, bc.book_copies, a.authors, b.title FROM
(SELECT isbn, COUNT(isbn) AS book_copies FROM project1_book_copies GROUP BY isbn) bc
INNER JOIN (SELECT ba.isbn AS isbn, LISTAGG(DISTINCT(a.name), ', ') AS authors FROM project1_book_authors ba
INNER JOIN project1_authors a ON ba.author_id = a.author_id
GROUP BY ba.isbn) a ON bc.isbn = a.isbn
INNER JOIN project1_books b ON bc.isbn = b.isbn ORDER BY bc.book_copies DESC FETCH FIRST 10 ROWS ONLY;

--Books that were checked in after 9 days of due date. Include Book Title, Borrower's Name
SELECT book_loans.book_id AS book_id, book.title AS title, borrower.fullb AS borrower FROM(
SELECT book_id, card_no FROM project1_book_loans WHERE TO_NUMBER(date_in - due_date) > 9) book_loans
INNER JOIN (SELECT bc.book_id AS book_id, bc.isbn AS isbn, b.title AS title FROM project1_book_copies bc
INNER JOIN project1_books b ON bc.isbn = b.isbn) book ON book_loans.book_id = book.book_id
INNER JOIN (SELECT card_no, fname||' '||lname AS fullb FROM project1_borrower) borrower ON book_loans.card_no = borrower.card_no;

--Authors, whose names start with H, with Author with most books appearing first. Include Book Titles
SELECT a.name, t.author_id AS author_id, COUNT(t.isbn) AS book_count, LISTAGG(t.title, ' | ') AS books FROM(
SELECT ba.author_id AS author_id, b.isbn AS isbn, b.title AS title FROM(
SELECT author_id, isbn FROM project1_book_authors) ba
INNER JOIN (SELECT isbn, title FROM project1_books) b ON ba.isbn = b.isbn) t
INNER JOIN (SELECT author_id, name FROM project1_authors) a ON t.author_id = a.author_id
WHERE a.name LIKE 'H%' GROUP BY t.author_id, a.name ORDER BY COUNT(t.isbn) DESC;


--Drop Dummy Tables
DROP TABLE book_authors_dummy;
DROP TABLE book_copies_dummy;

