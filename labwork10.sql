-- ==================================================
-- 3.1 Setup: Создание таблиц и тестовых данных
-- ==================================================
DROP TABLE IF EXISTS accounts, products, sells;

CREATE TABLE accounts (
    id SERIAL PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    balance DECIMAL(10, 2) DEFAULT 0.00
);

CREATE TABLE products (
    id SERIAL PRIMARY KEY,
    shop VARCHAR(100) NOT NULL,
    product VARCHAR(100) NOT NULL,
    price DECIMAL(10, 2) NOT NULL
);

INSERT INTO accounts (name, balance) VALUES
('Alice', 1000.00),
('Bob', 500.00),
('Wally', 750.00);

INSERT INTO products (shop, product, price) VALUES
('Joe''s Shop', 'Coke', 2.50),
('Joe''s Shop', 'Pepsi', 3.00);


-- ==================================================
-- 3.2 Task 1: Basic Transaction with COMMIT
-- ==================================================
BEGIN;
UPDATE accounts SET balance = balance - 100.00 WHERE name = 'Alice';
UPDATE accounts SET balance = balance + 100.00 WHERE name = 'Bob';
COMMIT;

SELECT * FROM accounts;


-- ==================================================
-- 3.3 Task 2: Using ROLLBACK
-- ==================================================
BEGIN;
UPDATE accounts SET balance = balance - 500.00 WHERE name = 'Alice';
SELECT * FROM accounts WHERE name = 'Alice';
ROLLBACK;
SELECT * FROM accounts WHERE name = 'Alice';


-- ==================================================
-- 3.4 Task 3: Working with SAVEPOINTS
-- ==================================================
BEGIN;
UPDATE accounts SET balance = balance - 100.00 WHERE name = 'Alice';
SAVEPOINT my_savepoint;

UPDATE accounts SET balance = balance + 100.00 WHERE name = 'Bob';
ROLLBACK TO my_savepoint;

UPDATE accounts SET balance = balance + 100.00 WHERE name = 'Wally';
COMMIT;

SELECT * FROM accounts;


-- ==================================================
-- 3.5 Task 4: Isolation Level Demonstration
-- (Для теста открой 2 консоли в DataGrip: Console 1 и Console 2)
-- ==================================================

-- Scenario A: READ COMMITTED (Console 1)
BEGIN TRANSACTION ISOLATION LEVEL READ COMMITTED;
SELECT * FROM products WHERE shop = 'Joe''s Shop';
-- Выполни блок Console 2, затем второй SELECT:
SELECT * FROM products WHERE shop = 'Joe''s Shop';
COMMIT;

/* Console 2:
BEGIN;
DELETE FROM products WHERE shop = 'Joe''s Shop';
INSERT INTO products (shop, product, price) VALUES ('Joe''s Shop', 'Fanta', 3.50);
COMMIT;
*/

-- Scenario B: SERIALIZABLE (Console 1)
BEGIN TRANSACTION ISOLATION LEVEL SERIALIZABLE;
SELECT * FROM products WHERE shop = 'Joe''s Shop';
-- Выполни блок Console 2, затем второй SELECT:
SELECT * FROM products WHERE shop = 'Joe''s Shop';
COMMIT;


-- ==================================================
-- 3.6 Task 5: Phantom Read Demonstration
-- ==================================================

-- Console 1:
BEGIN TRANSACTION ISOLATION LEVEL REPEATABLE READ;
SELECT MAX(price), MIN(price) FROM products WHERE shop = 'Joe''s Shop';
-- Выполни блок Console 2, затем второй SELECT:
SELECT MAX(price), MIN(price) FROM products WHERE shop = 'Joe''s Shop';
COMMIT;

/* Console 2:
BEGIN;
INSERT INTO products (shop, product, price) VALUES ('Joe''s Shop', 'Sprite', 4.00);
COMMIT;
*/


-- ==================================================
-- 3.7 Task 6: Dirty Read Demonstration
-- ==================================================

-- Console 1:
BEGIN TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;
SELECT * FROM products WHERE shop = 'Joe''s Shop';
-- Выполни UPDATE в Console 2 (без COMMIT), затем SELECT:
SELECT * FROM products WHERE shop = 'Joe''s Shop';
-- Выполни ROLLBACK в Console 2, затем SELECT:
SELECT * FROM products WHERE shop = 'Joe''s Shop';
COMMIT;

/* Console 2:
BEGIN;
UPDATE products SET price = 99.99 WHERE product = 'Fanta';
ROLLBACK;
*/


-- ==================================================
-- 4. Independent Exercises
-- ==================================================

-- Exercise 1: Перевод $200 от Bob к Wally с проверкой баланса
BEGIN;

DO $$
DECLARE
    bob_balance DECIMAL(10, 2);
BEGIN
    SELECT balance INTO bob_balance
    FROM accounts
    WHERE name = 'Bob'
    FOR UPDATE;

    IF bob_balance IS NULL THEN
        RAISE EXCEPTION 'Account Bob not found';
    ELSIF bob_balance < 200.00 THEN
        RAISE EXCEPTION 'Insufficient funds: Bob has only %', bob_balance;
    ELSE
        UPDATE accounts SET balance = balance - 200.00 WHERE name = 'Bob';
        UPDATE accounts SET balance = balance + 200.00 WHERE name = 'Wally';
    END IF;
END $$;

COMMIT;


-- Exercise 2: Транзакция с несколькими Savepoints
BEGIN;

INSERT INTO products (shop, product, price)
VALUES ('Joe''s Shop', 'Juice', 5.00);

SAVEPOINT sp_after_insert;

UPDATE products SET price = 6.50
WHERE shop = 'Joe''s Shop' AND product = 'Juice';

SAVEPOINT sp_after_update;

DELETE FROM products
WHERE shop = 'Joe''s Shop' AND product = 'Juice';

ROLLBACK TO sp_after_insert;

COMMIT;

SELECT * FROM products WHERE shop = 'Joe''s Shop';


-- Exercise 3: Одновременное снятие денег двумя пользователями
UPDATE accounts SET balance = 100.00 WHERE name = 'Alice';

-- Вариант 1: READ COMMITTED (запустить в 2 консолях параллельно)
BEGIN TRANSACTION ISOLATION LEVEL READ COMMITTED;
SELECT balance FROM accounts WHERE name = 'Alice';
UPDATE accounts SET balance = balance - 80.00 WHERE name = 'Alice';
COMMIT;

-- Вариант 2: SERIALIZABLE (запустить в 2 консолях параллельно)
BEGIN TRANSACTION ISOLATION LEVEL SERIALIZABLE;
SELECT balance FROM accounts WHERE name = 'Alice';
UPDATE accounts SET balance = balance - 80.00 WHERE name = 'Alice';
COMMIT;


-- Exercise 4: Проблема MAX < MIN в таблице Sells
CREATE TABLE sells (
    shop VARCHAR(100) NOT NULL,
    product VARCHAR(100) NOT NULL,
    price DECIMAL(10, 2) NOT NULL
);

INSERT INTO sells VALUES
('Joe''s Shop', 'Coke', 2.50),
('Joe''s Shop', 'Pepsi', 3.00);

-- Решение с транзакцией (Салли):
BEGIN TRANSACTION ISOLATION LEVEL REPEATABLE READ;
SELECT MAX(price) FROM sells WHERE shop = 'Joe''s Shop';
SELECT MIN(price) FROM sells WHERE shop = 'Joe''s Shop';
COMMIT;

-- Транзакция Джо (в другой консоли):
/*
BEGIN;
DELETE FROM sells WHERE shop = 'Joe''s Shop';
INSERT INTO sells VALUES ('Joe''s Shop', 'Fanta', 3.50);
COMMIT;
*/