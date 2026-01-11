CREATE DATABASE project;

DROP TABLE IF EXISTS customer_to_card;
DROP TABLE IF EXISTS card;
DROP TABLE IF EXISTS card_type;

DROP TABLE IF EXISTS customer_to_loan;
DROP TABLE IF EXISTS loan;
DROP TABLE IF EXISTS loan_type;
DROP TABLE IF EXISTS loan_status;

DROP TABLE IF EXISTS transaction;
DROP TABLE IF EXISTS transaction_type;

DROP TABLE IF EXISTS customer_to_account;
DROP TABLE IF EXISTS account;
DROP TABLE IF EXISTS account_type;

DROP TABLE IF EXISTS branch;

DROP TABLE IF EXISTS customer;

-- Create a customer table that stores information about each customer
CREATE TABLE IF NOT EXISTS customer(
    customer_id INTEGER PRIMARY KEY, 
    first_name VARCHAR(200),
    last_name VARCHAR(200),
    age INTEGER,
    gender VARCHAR(100),
    address VARCHAR(1000),
    city VARCHAR(200),
    contact_number VARCHAR(20),
    email VARCHAR(355)
);

CREATE INDEX IF NOT EXISTS idx_customer_name ON customer(first_name, last_name);
CREATE INDEX IF NOT EXISTS idx_email ON customer(email);

-- Create an account type table that stores different types of account
CREATE TABLE IF NOT EXISTS account_type (
    account_type_id serial PRIMARY KEY,
    account_type VARCHAR(100)
);

CREATE UNIQUE INDEX IF NOT EXISTS idx_account_type ON account_type(account_type);

-- Create an account table that stores information about each account
CREATE TABLE IF NOT EXISTS account (
    account_id serial PRIMARY KEY,
    account_type_id INTEGER,
    account_balance NUMERIC(20,2),
    date_opened DATE,
    last_transaction_date DATE,
    CONSTRAINT fk_account_type FOREIGN KEY (account_type_id)
    REFERENCES account_type (account_type_id)
);

CREATE INDEX IF NOT EXISTS idx_account_type_id ON account(account_type_id);

/* Create a bridge table between customer and account tables to normalize the many-to-many relationships.
One customer can have many accounts, and one account can be owned by many customers */

CREATE TABLE IF NOT EXISTS customer_to_account(
    customer_account_id serial PRIMARY KEY,
    customer_id INTEGER,
    account_id INTEGER,
    CONSTRAINT fk_customer_id FOREIGN KEY (customer_id)
    REFERENCES customer (customer_id),
    CONSTRAINT fk_account_id FOREIGN KEY (account_id)
    REFERENCES account (account_id)
);

CREATE INDEX IF NOT EXISTS idx_cus_acc ON customer_to_account(customer_id, account_id);

-- Create a transaction type table that stores different types of transactions
CREATE TABLE IF NOT EXISTS transaction_type (
    transaction_type_id serial PRIMARY KEY,
    transaction_type VARCHAR(100)
);

CREATE UNIQUE INDEX IF NOT EXISTS idx_transaction_type ON transaction_type(transaction_type);

-- Create a branch table that stores different branches of the bank
CREATE TABLE IF NOT EXISTS branch (
    branch_id INTEGER PRIMARY KEY
);

-- Create a transaction table that stores information about each transaction
CREATE TABLE IF NOT EXISTS transaction (
    transaction_id INTEGER PRIMARY KEY,
    account_id INTEGER,
    branch_id INTEGER,
    transaction_date DATE,
    transaction_type_id INTEGER,
    transaction_amount NUMERIC(20, 2),
    account_balance_after NUMERIC(20, 2),
    CONSTRAINT fk_account_id FOREIGN KEY (account_id)
    REFERENCES account (account_id),
    CONSTRAINT fk_branch_id FOREIGN KEY (branch_id)
    REFERENCES branch (branch_id),
    CONSTRAINT fk_transaction_type FOREIGN KEY (transaction_type_id)
    REFERENCES transaction_type (transaction_type_id)
);

CREATE INDEX IF NOT EXISTS idx_account_id ON transaction(account_id);
CREATE INDEX IF NOT EXISTS idx_branch_id_trans ON transaction(branch_id);
CREATE INDEX IF NOT EXISTS idx_transaction_date ON transaction(transaction_date);
CREATE INDEX IF NOT EXISTS idx_transaction_amount ON transaction(transaction_amount);
CREATE INDEX IF NOT EXISTS idx_transaction_type_id ON transaction(transaction_type_id);

-- Create a loan type table that stores different types of loan
CREATE TABLE IF NOT EXISTS loan_type (
    loan_type_id serial PRIMARY KEY,
    loan_type VARCHAR(100)
);

CREATE UNIQUE INDEX IF NOT EXISTS idx_loan_type ON loan_type(loan_type);

-- Create a loan status table that stores different types of loan status
CREATE TABLE IF NOT EXISTS loan_status (
    loan_status_id serial PRIMARY KEY,
    loan_status VARCHAR(100)
);

CREATE UNIQUE INDEX IF NOT EXISTS idx_loan_status ON loan_status(loan_status);

-- Create a loan table that stores information about each loan
CREATE TABLE IF NOT EXISTS loan(
    loan_id INTEGER PRIMARY KEY,
    branch_id INTEGER,
    loan_amount NUMERIC(20, 2),
    loan_type_id INTEGER,
    interest_rate NUMERIC(5, 2),
    loan_term INTEGER,
    loan_date DATE,
    loan_status_id INTEGER,
    CONSTRAINT fk_branch_id FOREIGN KEY (branch_id)
    REFERENCES branch (branch_id),
    CONSTRAINT fk_loan_type FOREIGN KEY (loan_type_id)
    REFERENCES loan_type (loan_type_id),
    CONSTRAINT fk_loan_status FOREIGN KEY (loan_status_id)
    REFERENCES loan_status (loan_status_id)
);

CREATE INDEX IF NOT EXISTS idx_branch_id_loan ON loan(branch_id);
CREATE INDEX IF NOT EXISTS idx_loan_type_id ON loan(loan_type_id);
CREATE INDEX IF NOT EXISTS idx_loan_amount ON loan(loan_amount);
CREATE INDEX IF NOT EXISTS idx_loan_date ON loan(loan_date);
CREATE INDEX IF NOT EXISTS idx_loan_term ON loan(loan_term);
CREATE INDEX IF NOT EXISTS idx_loan_status_id ON loan(loan_status_id);

/* Create a bridge table between customer and loan tables to normalize the many-to-many relationships.
One customer can apply for many loans, and one loan can involve many customers */

CREATE TABLE IF NOT EXISTS customer_to_loan(
    customer_loan_id serial PRIMARY KEY,
    customer_id INTEGER,
    loan_id INTEGER,
    CONSTRAINT fk_customer_id FOREIGN KEY (customer_id)
    REFERENCES customer (customer_id),
    CONSTRAINT fk_loan_id FOREIGN KEY (loan_id)
    REFERENCES loan (loan_id)
);

CREATE INDEX IF NOT EXISTS idx_cus_loan ON customer_to_loan(customer_id, loan_id);

-- Create a card type table that stores different types of cards
CREATE TABLE IF NOT EXISTS card_type (
    card_type_id serial PRIMARY KEY,
    card_type VARCHAR(100)
);

CREATE UNIQUE INDEX IF NOT EXISTS idx_card_type ON card_type(card_type);

-- Create a card table that stores information about each credit card
CREATE TABLE IF NOT EXISTS card(
    card_id INTEGER PRIMARY KEY,
    card_type_id INTEGER,
    credit_limit NUMERIC(20, 2),
    credit_card_balance NUMERIC(20, 2),
    minimum_payment NUMERIC(20, 2),
    payment_due_date DATE,
    last_payment_date DATE,
    reward_points INTEGER,
    CONSTRAINT fk_card_type FOREIGN KEY (card_type_id)
    REFERENCES card_type (card_type_id)
);

CREATE INDEX IF NOT EXISTS idx_card_type_id ON card(card_type_id);
CREATE INDEX IF NOT EXISTS idx_credit_limit ON card(credit_limit);
CREATE INDEX IF NOT EXISTS idx_payment_due_date ON card(payment_due_date);
CREATE INDEX IF NOT EXISTS idx_last_payment_date ON card(last_payment_date);

/* Create a bridge table between customer and card tables to normalize the many-to-many relationships.
One customer can own many cards, and one card can belong to many customers */

CREATE TABLE IF NOT EXISTS customer_to_card(
    customer_card_id serial PRIMARY KEY,
    customer_id INTEGER,
    card_id INTEGER,
    CONSTRAINT fk_customer_id FOREIGN KEY (customer_id)
    REFERENCES customer (customer_id),
    CONSTRAINT fk_card_id FOREIGN KEY (card_id)
    REFERENCES card (card_id)
);

CREATE INDEX IF NOT EXISTS idx_cus_card ON customer_to_card(customer_id, card_id);

