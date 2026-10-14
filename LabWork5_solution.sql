-- Очистка таблиц перед началом работы (для возможности повторного запуска скрипта)
DROP TABLE IF EXISTS order_details CASCADE;
DROP TABLE IF EXISTS orders CASCADE;
DROP TABLE IF EXISTS products CASCADE;
DROP TABLE IF EXISTS order_items CASCADE;
DROP TABLE IF EXISTS products_fk CASCADE;
DROP TABLE IF EXISTS categories CASCADE;
DROP TABLE IF EXISTS books CASCADE;
DROP TABLE IF EXISTS publishers CASCADE;
DROP TABLE IF EXISTS authors CASCADE;
DROP TABLE IF EXISTS employees_dept CASCADE;
DROP TABLE IF EXISTS student_courses CASCADE;
DROP TABLE IF EXISTS departments CASCADE;
DROP TABLE IF EXISTS course_enrollments CASCADE;
DROP TABLE IF EXISTS users CASCADE;
DROP TABLE IF EXISTS inventory CASCADE;
DROP TABLE IF EXISTS customers CASCADE;
DROP TABLE IF EXISTS bookings CASCADE;
DROP TABLE IF EXISTS products_catalog CASCADE;
DROP TABLE IF EXISTS employees CASCADE;

-- ============================================================================
-- PART 1: CHECK CONSTRAINTS
-- ============================================================================

-- Task 1.1: Basic CHECK Constraint
-- Таблица сотрудников с проверкой возраста (18-65) и положительной зарплаты (>0)
CREATE TABLE employees (
    employee_id INTEGER,
    first_name TEXT,
    last_name TEXT,
    age INTEGER CHECK (age >= 18 AND age <= 65), -- CHECK: возраст должен быть в диапазоне от 18 до 65 лет включительно
    salary NUMERIC CHECK (salary > 0)             -- CHECK: заработная плата должна быть строго положительной
);

-- Task 1.2: Named CHECK Constraint
-- Таблица каталога товаров с именованным ограничением valid_discount
CREATE TABLE products_catalog (
    product_id INTEGER,
    product_name TEXT,
    regular_price NUMERIC,
    discount_price NUMERIC,
    -- Named CHECK constraint: обычная цена > 0, цена со скидкой > 0 и цена со скидкой строго меньше обычной
    CONSTRAINT valid_discount CHECK (
        regular_price > 0 AND
        discount_price > 0 AND
        discount_price < regular_price
    )
);

-- Task 1.3: Multiple Column CHECK
-- Таблица бронирований с проверками нескольких столбцов
CREATE TABLE bookings (
    booking_id INTEGER,
    check_in_date DATE,
    check_out_date DATE,
    num_guests INTEGER CHECK (num_guests BETWEEN 1 AND 10), -- CHECK: количество гостей от 1 до 10
    CONSTRAINT valid_booking_dates CHECK (check_out_date > check_in_date) -- CHECK: дата выезда строго позже даты заезда
);

-- Task 1.4: Testing CHECK Constraints
-- 1. Успешная вставка валидных данных (минимум 2 строки на таблицу)
INSERT INTO employees (employee_id, first_name, last_name, age, salary) VALUES
(1, 'Иван', 'Иванов', 25, 250000),
(2, 'Анна', 'Смирнова', 42, 450000);

INSERT INTO products_catalog (product_id, product_name, regular_price, discount_price) VALUES
(101, 'Ноутбук', 350000, 299000),
(102, 'Мышь беспроводная', 15000, 11990);

INSERT INTO bookings (booking_id, check_in_date, check_out_date, num_guests) VALUES
(201, '2026-11-01', '2026-11-07', 2),
(202, '2026-12-10', '2026-12-15', 4);

-- 2. Попытки вставки невалидных данных (закомментированы с фиксацией ошибок):

-- Ошибка: age < 18
-- INSERT INTO employees VALUES (3, 'Петр', 'Сидоров', 16, 120000);
-- Результат: ERROR: new row for relation "employees" violates check constraint "employees_age_check" (возраст меньше 18 лет)

-- Ошибка: salary <= 0
-- INSERT INTO employees VALUES (4, 'Ольга', 'Кузнецова', 30, -5000);
-- Результат: ERROR: new row for relation "employees" violates check constraint "employees_salary_check" (зарплата отрицательная)

-- Ошибка: discount_price >= regular_price в valid_discount
-- INSERT INTO products_catalog VALUES (103, 'Клавиатура', 20000, 25000);
-- Результат: ERROR: new row for relation "products_catalog" violates check constraint "valid_discount" (скидочная цена выше обычной)

-- Ошибка: check_out_date <= check_in_date в valid_booking_dates
-- INSERT INTO bookings VALUES (203, '2026-11-10', '2026-11-05', 2);
-- Результат: ERROR: new row for relation "bookings" violates check constraint "valid_booking_dates" (дата выезда раньше даты заезда)

-- Ошибка: num_guests вне диапазона 1-10
-- INSERT INTO bookings VALUES (204, '2026-11-01', '2026-11-05', 0);
-- Результат: ERROR: new row for relation "bookings" violates check constraint "bookings_num_guests_check" (гостей меньше 1)


-- ============================================================================
-- PART 2: NOT NULL CONSTRAINTS
-- ============================================================================

-- Task 2.1: NOT NULL Implementation
CREATE TABLE customers (
    customer_id INTEGER NOT NULL,          -- Обязательное поле
    email TEXT NOT NULL,                  -- Обязательное поле
    phone TEXT,                           -- Разрешено значение NULL
    registration_date DATE NOT NULL       -- Обязательное поле
);

-- Task 2.2: Combining Constraints
CREATE TABLE inventory (
    item_id INTEGER NOT NULL,
    item_name TEXT NOT NULL,
    quantity INTEGER NOT NULL CHECK (quantity >= 0),   -- Не NULL и неотрицательное число
    unit_price NUMERIC NOT NULL CHECK (unit_price > 0), -- Не NULL и строго больше нуля
    last_updated TIMESTAMP NOT NULL
);

-- Task 2.3: Testing NOT NULL
-- 1. Успешная вставка полных записей
INSERT INTO customers (customer_id, email, phone, registration_date) VALUES
(1, 'almas@example.com', '+77011234567', '2026-01-15');

INSERT INTO inventory (item_id, item_name, quantity, unit_price, last_updated) VALUES
(1, 'Монитор 27"', 15, 120000.00, CURRENT_TIMESTAMP);

-- 2. Попытка вставки NULL в поле с ограничением NOT NULL
-- INSERT INTO customers (customer_id, email, phone, registration_date) VALUES (2, NULL, '+77029876543', '2026-02-01');
-- Результат: ERROR: null value in column "email" of relation "customers" violates not-null constraint

-- INSERT INTO inventory (item_id, item_name, quantity, unit_price, last_updated) VALUES (2, 'SSD 1TB', NULL, 35000, CURRENT_TIMESTAMP);
-- Результат: ERROR: null value in column "quantity" of relation "inventory" violates not-null constraint

-- 3. Вставка записи с NULL в поле, допускающее отсутствие значения (phone)
INSERT INTO customers (customer_id, email, phone, registration_date) VALUES
(3, 'daniyar@example.com', NULL, '2026-02-10');


-- ============================================================================
-- PART 3: UNIQUE CONSTRAINTS
-- ============================================================================

-- Task 3.1: Single Column UNIQUE
CREATE TABLE users (
    user_id INTEGER,
    username TEXT UNIQUE, -- Значение логина должно быть уникальным
    email TEXT UNIQUE,    -- Электронная почта должна быть уникальной
    created_at TIMESTAMP
);

-- Task 3.2: Multi-Column UNIQUE
CREATE TABLE course_enrollments (
    enrollment_id INTEGER,
    student_id INTEGER,
    course_code TEXT,
    semester TEXT,
    -- Студент не может записаться на один и тот же курс дважды в одном семестре
    CONSTRAINT unique_student_course_semester UNIQUE (student_id, course_code, semester)
);

-- Task 3.3: Named UNIQUE Constraints
-- Демонстрация добавления именованных ограничений через ALTER TABLE (как указано в задании)
-- Сначала пересоздадим таблицу users без встроенных UNIQUE:
DROP TABLE users;
CREATE TABLE users (
    user_id INTEGER,
    username TEXT,
    email TEXT,
    created_at TIMESTAMP
);

-- Добавление явных именованных ограничений
ALTER TABLE users ADD CONSTRAINT unique_username UNIQUE (username);
ALTER TABLE users ADD CONSTRAINT unique_email UNIQUE (email);

-- Тестирование UNIQUE:
INSERT INTO users (user_id, username, email, created_at) VALUES
(1, 'alex_dev', 'alex@corp.kz', CURRENT_TIMESTAMP);

-- Попытка вставить дубликат username
-- INSERT INTO users (user_id, username, email, created_at) VALUES (2, 'alex_dev', 'alex2@corp.kz', CURRENT_TIMESTAMP);
-- Результат: ERROR: duplicate key value violates unique constraint "unique_username"

-- Попытка вставить дубликат email
-- INSERT INTO users (user_id, username, email, created_at) VALUES (3, 'alex_new', 'alex@corp.kz', CURRENT_TIMESTAMP);
-- Результат: ERROR: duplicate key value violates unique constraint "unique_email"


-- ============================================================================
-- PART 4: PRIMARY KEY CONSTRAINTS
-- ============================================================================

-- Task 4.1: Single Column Primary Key
CREATE TABLE departments (
    dept_id INTEGER PRIMARY KEY, -- Первичный ключ: уникален и автоматически NOT NULL
    dept_name TEXT NOT NULL,
    location TEXT
);

-- Вставка минимум 3 департаментов
INSERT INTO departments (dept_id, dept_name, location) VALUES
(10, 'IT & Development', 'Алматы, БЦ Нурлы Тау'),
(20, 'Human Resources', 'Алматы, Главный офис'),
(30, 'Finance & Accounting', 'Астана, Финансовый центр');

-- Попытка вставить дубликат dept_id:
-- INSERT INTO departments (dept_id, dept_name, location) VALUES (10, 'Marketing', 'Шымкент');
-- Результат: ERROR: duplicate key value violates unique constraint "departments_pkey"

-- Попытка вставить NULL в dept_id:
-- INSERT INTO departments (dept_id, dept_name, location) VALUES (NULL, 'Logistics', 'Караганда');
-- Результат: ERROR: null value in column "dept_id" of relation "departments" violates not-null constraint

-- Task 4.2: Composite Primary Key
CREATE TABLE student_courses (
    student_id INTEGER,
    course_id INTEGER,
    enrollment_date DATE,
    grade TEXT,
    PRIMARY KEY (student_id, course_id) -- Составной первичный ключ
);

INSERT INTO student_courses VALUES (1001, 501, '2026-09-01', 'A');
INSERT INTO student_courses VALUES (1001, 502, '2026-09-01', 'B+');

-- Попытка вставить дублирующуюся пару (student_id, course_id):
-- INSERT INTO student_courses VALUES (1001, 501, '2026-09-15', 'A-');
-- Результат: ERROR: duplicate key value violates unique constraint "student_courses_pkey"

/*
-- Task 4.3: Comparison Exercise (Теоретическое сравнение):
1. The difference between UNIQUE and PRIMARY KEY:
   - PRIMARY KEY однозначно идентифицирует кортеж (строку) в таблице и строго запрещает
     значения NULL во всех входящих в него столбцах.
   - UNIQUE обеспечивает уникальность непустых значений, но по стандарту SQL разрешает
     хранить значения NULL (причем в PostgreSQL несколько строк могут содержать NULL в поле UNIQUE).

2. When to use a single-column vs. composite PRIMARY KEY:
   - Одиночный PK (single-column) используется для независимых сущностей (пользователи, товары),
     часто в виде автоинкрементного ID или UUID.
   - Составной PK (composite) применяется в связующих таблицах (junction / associative tables)
     при моделировании связей «многие ко многим» (M:N), когда уникальность строки определяется
     комбинацией двух или более внешних ключей (например, student_id + course_id).

3. Why a table can have only one PRIMARY KEY but multiple UNIQUE constraints:
   - Таблица может иметь только один PRIMARY KEY, так как первичный ключ определяет физическую
     и концептуальную сущностную идентичность (Entity Integrity) строки в реляционной модели.
   - Ограничений UNIQUE может быть множество, так как у одной сущности может быть несколько
     альтернативных ключей (кандидатов), требующих уникальности (например: ИИН, номер паспорта,
     email, телефон, логин).
*/


-- ============================================================================
-- PART 5: FOREIGN KEY CONSTRAINTS
-- ============================================================================

-- Task 5.1: Basic Foreign Key
CREATE TABLE employees_dept (
    emp_id INTEGER PRIMARY KEY,
    emp_name TEXT NOT NULL,
    dept_id INTEGER REFERENCES departments(dept_id), -- Внешний ключ, ссылается на departments
    hire_date DATE
);

-- Тест 1: Успешная вставка сотрудника с существующим dept_id
INSERT INTO employees_dept (emp_id, emp_name, dept_id, hire_date) VALUES
(101, 'Дамир Касымов', 10, '2026-03-01');

-- Тест 2: Попытка вставки сотрудника с несуществующим dept_id (например, 999)
-- INSERT INTO employees_dept (emp_id, emp_name, dept_id, hire_date) VALUES (102, 'Ерлан Сатов', 999, '2026-03-05');
-- Результат: ERROR: insert or update on table "employees_dept" violates foreign key constraint "employees_dept_dept_id_fkey"
-- Подробности: Key (dept_id)=(999) is not present in table "departments".

-- Task 5.2: Multiple Foreign Keys (Библиотечная система)
CREATE TABLE authors (
    author_id INTEGER PRIMARY KEY,
    author_name TEXT NOT NULL,
    country TEXT
);

CREATE TABLE publishers (
    publisher_id INTEGER PRIMARY KEY,
    publisher_name TEXT NOT NULL,
    city TEXT
);

CREATE TABLE books (
    book_id INTEGER PRIMARY KEY,
    title TEXT NOT NULL,
    author_id INTEGER REFERENCES authors(author_id),
    publisher_id INTEGER REFERENCES publishers(publisher_id),
    publication_year INTEGER,
    isbn TEXT UNIQUE
);

-- Заполнение демонстрационными данными:
INSERT INTO authors VALUES (1, 'Мухтар Ауэзов', 'Казахстан'), (2, 'Лев Толстой', 'Россия');
INSERT INTO publishers VALUES (10, 'Жазушы', 'Алматы'), (20, 'АСТ', 'Москва');
INSERT INTO books VALUES
(1001, 'Путь Абая', 1, 10, 1942, '978-601-200-001'),
(1002, 'Война и мир', 2, 20, 1869, '978-5-17-090-002');

-- Task 5.3: ON DELETE Options
CREATE TABLE categories (
    category_id INTEGER PRIMARY KEY,
    category_name TEXT NOT NULL
);

CREATE TABLE products_fk (
    product_id INTEGER PRIMARY KEY,
    product_name TEXT NOT NULL,
    category_id INTEGER REFERENCES categories(category_id) ON DELETE RESTRICT -- RESTRICT запрещает удаление родителя
);

CREATE TABLE orders (
    order_id INTEGER PRIMARY KEY,
    order_date DATE NOT NULL
);

CREATE TABLE order_items (
    item_id INTEGER PRIMARY KEY,
    order_id INTEGER REFERENCES orders(order_id) ON DELETE CASCADE, -- CASCADE удаляет дочерние записи при удалении заказа
    product_id INTEGER REFERENCES products_fk(product_id),
    quantity INTEGER CHECK (quantity > 0)
);

-- Подготовка данных для тестирования ON DELETE:
INSERT INTO categories VALUES (1, 'Электроника');
INSERT INTO products_fk VALUES (101, 'Смартфон', 1);

INSERT INTO orders VALUES (5001, '2026-10-14');
INSERT INTO order_items VALUES (1, 5001, 101, 2);

-- Тест 1: Попытка удалить категорию, на которую ссылаются товары (RESTRICT)
-- DELETE FROM categories WHERE category_id = 1;
-- Результат: ERROR: update or delete on table "categories" violates foreign key constraint "products_fk_category_id_fkey" on table "products_fk"
-- Подробности: Key (category_id)=(1) is still referenced from table "products_fk". (Удаление успешно заблокировано).

-- Тест 2: Удаление заказа с каскадным удалением позиций (CASCADE)
DELETE FROM orders WHERE order_id = 5001;
-- Результат: Заказ 5001 удален. Позиция item_id = 1 в order_items удалилась автоматически.
-- Проверка: SELECT * FROM order_items WHERE order_id = 5001; -- Возвращает 0 строк.


-- ============================================================================
-- PART 6: PRACTICAL APPLICATION (E-commerce Database Design)
-- ============================================================================

-- Очистка таблиц перед созданием схемы Task 6.1
DROP TABLE IF EXISTS order_details CASCADE;
DROP TABLE IF EXISTS orders CASCADE;
DROP TABLE IF EXISTS products CASCADE;
DROP TABLE IF EXISTS customers CASCADE;

-- 1. Таблица покупателей
CREATE TABLE customers (
    customer_id INTEGER PRIMARY KEY,
    name TEXT NOT NULL,
    email TEXT NOT NULL UNIQUE,                                -- Email уникален и не NULL
    phone TEXT,
    registration_date DATE NOT NULL DEFAULT CURRENT_DATE
);

-- 2. Таблица товаров
CREATE TABLE products (
    product_id INTEGER PRIMARY KEY,
    name TEXT NOT NULL,
    description TEXT,
    price NUMERIC NOT NULL CHECK (price >= 0),                 -- Цена неотрицательная
    stock_quantity INTEGER NOT NULL CHECK (stock_quantity >= 0) -- Остаток на складе неотрицательный
);

-- 3. Таблица заказов
CREATE TABLE orders (
    order_id INTEGER PRIMARY KEY,
    customer_id INTEGER NOT NULL REFERENCES customers(customer_id) ON DELETE RESTRICT,
    order_date DATE NOT NULL DEFAULT CURRENT_DATE,
    total_amount NUMERIC NOT NULL CHECK (total_amount >= 0),
    status TEXT NOT NULL CHECK (status IN ('pending', 'processing', 'shipped', 'delivered', 'cancelled'))
);

-- 4. Таблица деталей заказа
CREATE TABLE order_details (
    order_detail_id INTEGER PRIMARY KEY,
    order_id INTEGER NOT NULL REFERENCES orders(order_id) ON DELETE CASCADE,
    product_id INTEGER NOT NULL REFERENCES products(product_id) ON DELETE RESTRICT,
    quantity INTEGER NOT NULL CHECK (quantity > 0),            -- Количество строго положительное (> 0)
    unit_price NUMERIC NOT NULL CHECK (unit_price >= 0)
);

-- Вставка минимум 5 записей в каждую таблицу:
INSERT INTO customers (customer_id, name, email, phone, registration_date) VALUES
(1, 'Алихан Серік', 'alikhan@mail.kz', '+77011112233', '2026-01-10'),
(2, 'Динара Нұрлан', 'dinara@mail.kz', '+77022223344', '2026-02-14'),
(3, 'Берик Ахметов', 'berik@mail.kz', '+77053334455', '2026-03-01'),
(4, 'Айгерим Касымова', 'aigerim@mail.kz', NULL, '2026-04-12'),
(5, 'Мурат Жумабаев', 'murat@mail.kz', '+77774445566', '2026-05-20');

INSERT INTO products (product_id, name, description, price, stock_quantity) VALUES
(101, 'Флагманский смартфон X1', 'AMOLED 120Hz, 256GB', 450000, 25),
(102, 'Ультрабук Pro 14', 'M-серия, 16GB RAM, 512GB SSD', 720000, 10),
(103, 'Беспроводные наушники ANC', 'Активное шумоподавление', 65000, 50),
(104, 'Механическая клавиатура RGB', 'Линейные переключатели', 42000, 18),
(105, 'Игровая мышь 16000 DPI', 'Сверхлегкая, оптическая', 28000, 30);

INSERT INTO orders (order_id, customer_id, order_date, total_amount, status) VALUES
(1001, 1, '2026-10-01', 450000, 'delivered'),
(1002, 2, '2026-10-05', 748000, 'shipped'),
(1003, 3, '2026-10-10', 107000, 'processing'),
(1004, 4, '2026-10-12', 65000, 'pending'),
(1005, 5, '2026-10-13', 0, 'cancelled');

INSERT INTO order_details (order_detail_id, order_id, product_id, quantity, unit_price) VALUES
(1, 1001, 101, 1, 450000),
(2, 1002, 102, 1, 720000),
(3, 1002, 105, 1, 28000),
(4, 1003, 103, 1, 65000),
(5, 1003, 104, 1, 42000);

-- Демонстрация и тестирование ограничений для Task 6.1 (закомментированы с фиксацией ошибок):

-- 1. Тест UNIQUE на email покупателя:
-- INSERT INTO customers VALUES (6, 'Новый Клиент', 'alikhan@mail.kz', '+77019998877', '2026-10-14');
-- Результат: ERROR: duplicate key value violates unique constraint "customers_email_key"

-- 2. Тест CHECK на отрицательную цену товара:
-- INSERT INTO products VALUES (106, 'Бракованный товар', 'Тест', -100, 5);
-- Результат: ERROR: new row for relation "products" violates check constraint "products_price_check"

-- 3. Тест CHECK на недопустимый статус заказа:
-- INSERT INTO orders VALUES (1006, 1, '2026-10-14', 15000, 'in_transit');
-- Результат: ERROR: new row for relation "orders" violates check constraint "orders_status_check"

-- 4. Тест CHECK на неположительное количество в деталях заказа (quantity = 0):
-- INSERT INTO order_details VALUES (6, 1004, 105, 0, 28000);
-- Результат: ERROR: new row for relation "order_details" violates check constraint "order_details_quantity_check"

-- 5. Тест RESTRICT при попытке удалить клиента, у которого есть оформленные заказы:
-- DELETE FROM customers WHERE customer_id = 1;
-- Результат: ERROR: update or delete on table "customers" violates foreign key constraint "orders_customer_id_fkey" on table "orders"