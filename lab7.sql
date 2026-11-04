-- Всё создаётся в отдельной схеме joins_lab, таблицы в public не затрагиваются.
CREATE SCHEMA IF NOT EXISTS joins_lab;
SET search_path TO joins_lab;

-- Схема из лекции + тестовые данные, подобранные под крайние случаи каждого задания.
DROP TABLE IF EXISTS enrollments, sections, students, prerequisites, courses,
                     instructors, departments, grade_scale CASCADE;

CREATE TABLE departments (
  dept_id  serial PRIMARY KEY,
  name     text NOT NULL UNIQUE,
  budget   numeric(12,2)
);
CREATE TABLE instructors (
  instr_id   serial PRIMARY KEY,
  full_name  text NOT NULL,
  dept_id    int REFERENCES departments,
  manager_id int REFERENCES instructors,
  salary     numeric(10,2) NOT NULL
);
CREATE TABLE courses (
  course_id serial PRIMARY KEY,
  code      text NOT NULL UNIQUE,
  title     text NOT NULL,
  dept_id   int NOT NULL REFERENCES departments,
  credits   int NOT NULL
);
CREATE TABLE prerequisites (
  course_id int REFERENCES courses,
  prereq_id int REFERENCES courses,
  PRIMARY KEY (course_id, prereq_id)
);
CREATE TABLE students (
  student_id serial PRIMARY KEY,
  full_name  text NOT NULL,
  advisor_id int REFERENCES instructors
);
CREATE TABLE sections (
  section_id serial PRIMARY KEY,
  course_id  int NOT NULL REFERENCES courses,
  instr_id   int REFERENCES instructors,
  semester   text NOT NULL,
  starts_on  date NOT NULL,
  capacity   int NOT NULL
);
CREATE TABLE enrollments (
  student_id int REFERENCES students,
  section_id int REFERENCES sections,
  score      numeric(5,2),
  PRIMARY KEY (student_id, section_id)
);
CREATE TABLE grade_scale (
  letter    text PRIMARY KEY,
  min_score numeric(5,2) NOT NULL,
  max_score numeric(5,2) NOT NULL
);

INSERT INTO departments (name, budget) VALUES
  ('Computer Science', 1000000),   -- 1
  ('Mathematics',       600000),   -- 2
  ('Philosophy',        200000);   -- 3: нет курсов (I2)

INSERT INTO instructors (full_name, dept_id, manager_id, salary) VALUES
  ('Aibek Nurlanov',   1, NULL, 500000),  -- 1 руководитель CS
  ('Dana Seitova',     1, 1,    520000),  -- 2 получает больше руководителя (I3)
  ('Erlan Omarov',     1, 1,    300000),  -- 3 без секций в FALL (I7)
  ('Gulnara Abenova',  2, NULL, 400000),  -- 4 \ одинаковая зарплата
  ('Marat Kasymov',    2, 4,    400000),  -- 5 /  в Math (A6)
  ('Saule Zhaksy',  NULL, NULL, 250000);  -- 6 без кафедры

INSERT INTO courses (code, title, dept_id, credits) VALUES
  ('CSE1101', 'Intro to Programming', 1, 5),  -- 1
  ('CSE2101', 'Data Structures',      1, 5),  -- 2
  ('CSE3101', 'Algorithms',           1, 5),  -- 3
  ('CSE4101', 'Compilers',            1, 5),  -- 4
  ('MAT1101', 'Calculus I',           2, 5);  -- 5

INSERT INTO prerequisites VALUES
  (2, 1), (3, 2), (3, 5), (4, 3), (4, 2);     -- CSE4101 -> 3101 -> 2101 -> 1101 и т.д.

INSERT INTO students (full_name, advisor_id) VALUES
  ('Ali',     2),     -- 1
  ('Bota',    2),     -- 2
  ('Chingiz', 2),     -- 3 учится у своего эдвайзера в FALL (I8)
  ('Dias',    NULL),  -- 4
  ('Eva',     5);     -- 5 учится у своего эдвайзера в FALL (I8)

INSERT INTO sections (course_id, instr_id, semester, starts_on, capacity) VALUES
  (1, 1,    '2026-SPRING', '2026-02-01', 30),  -- 1
  (5, 4,    '2026-SPRING', '2026-02-01', 30),  -- 2
  (2, 2,    '2026-SPRING', '2026-02-01', 30),  -- 3
  (2, 2,    '2026-FALL',   '2026-09-01',  2),  -- 4 переполнена (I4)
  (3, NULL, '2026-FALL',   '2026-09-01', 20),  -- 5 без преподавателя (I1, I7, A7)
  (4, 1,    '2026-FALL',   '2026-09-01', 10),  -- 6 пустая (I4)
  (5, 5,    '2026-FALL',   '2026-09-01', 25),  -- 7
  (3, 1,    '2026-SPRING', '2026-02-01', 20),  -- 8
  (4, 1,    '2026-SPRING', '2026-02-01', 20);  -- 9

INSERT INTO enrollments VALUES
  (1,1,95),(2,1,88),(3,1,45),(5,1,70),      -- CSE1101 spring
  (1,2,90),(2,2,60),(3,2,80),               -- MAT1101 spring
  (1,3,89.5),(2,3,92),                      -- CSE2101 spring; 89.5 попадает в «дыру» шкалы (I6)
  (1,8,91),                                 -- CSE3101 spring
  (1,9,85),                                 -- CSE4101 spring -> Ali сдал все курсы CS (A4)
  (3,4,75),(4,4,NULL),(5,4,NULL),           -- CSE2101 fall: 3 студента при capacity 2
  (2,5,NULL),(4,5,NULL),                    -- CSE3101 fall, без преподавателя
  (5,7,NULL);                               -- MAT1101 fall

INSERT INTO grade_scale VALUES
  ('A',90,100),('B',80,89),('C',70,79),('D',60,69),('E',50,59),('F',0,49);


-- Работаем в схеме joins_lab (создаётся скриптом 00_schema_and_test_data.sql).
SET search_path TO joins_lab;

-- =====================================================================
-- PostgreSQL JOINs — решения всех 16 заданий
-- Проверено на PostgreSQL 16 с данными из 00_schema_and_test_data.sql
-- =====================================================================


-- ---------------------------------------------------------------------
-- I1. Секции 2026-FALL с необязательным преподавателем
-- ---------------------------------------------------------------------
-- courses — INNER (у секции курс есть всегда, course_id NOT NULL),
-- instructors — LEFT (instr_id может быть NULL), COALESCE заменяет NULL на 'TBA'.
SELECT s.section_id, c.code, c.title,
       COALESCE(i.full_name, 'TBA') AS instructor
FROM sections s
JOIN courses c          ON c.course_id = s.course_id
LEFT JOIN instructors i ON i.instr_id = s.instr_id
WHERE s.semester = '2026-FALL'
ORDER BY c.code;


-- ---------------------------------------------------------------------
-- I2. Кафедры без курсов (anti-join), два способа
-- ---------------------------------------------------------------------
-- Способ 1: LEFT JOIN + IS NULL. Проверяем PK правой таблицы (он NOT NULL),
-- поэтому NULL в нём означает «совпадения нет», а не «значение пустое».
SELECT d.name
FROM departments d
LEFT JOIN courses c ON c.dept_id = d.dept_id
WHERE c.course_id IS NULL;

-- Способ 2: NOT EXISTS
SELECT d.name
FROM departments d
WHERE NOT EXISTS (SELECT 1 FROM courses c WHERE c.dept_id = d.dept_id);


-- ---------------------------------------------------------------------
-- I3. Self-join
-- ---------------------------------------------------------------------
-- Каждый преподаватель + руководитель. LEFT, чтобы не потерять тех,
-- у кого manager_id IS NULL.
SELECT e.full_name AS instructor, m.full_name AS manager,
       e.salary, m.salary AS manager_salary
FROM instructors e
LEFT JOIN instructors m ON m.instr_id = e.manager_id
ORDER BY e.instr_id;

-- Получают больше руководителя.
-- Почему INNER JOIN: у строк без руководителя m.salary = NULL,
-- e.salary > NULL даёт NULL (не TRUE), и WHERE их всё равно отбросит.
-- То есть LEFT JOIN + этот WHERE = INNER JOIN; писать INNER честнее и понятнее.
SELECT e.full_name, e.salary, m.full_name AS manager, m.salary AS manager_salary
FROM instructors e
JOIN instructors m ON m.instr_id = e.manager_id
WHERE e.salary > m.salary;


-- ---------------------------------------------------------------------
-- I4. Подсчёт с внешним соединением
-- ---------------------------------------------------------------------
-- Полный список (включая пустые секции):
SELECT s.section_id, c.code, COUNT(e.student_id) AS enrolled, s.capacity
FROM sections s
JOIN courses c          ON c.course_id = s.course_id
LEFT JOIN enrollments e ON e.section_id = s.section_id
WHERE s.semester = '2026-FALL'
GROUP BY s.section_id, c.code
ORDER BY s.section_id;

-- Только переполненные:
SELECT s.section_id, c.code, COUNT(e.student_id) AS enrolled, s.capacity
FROM sections s
JOIN courses c          ON c.course_id = s.course_id
LEFT JOIN enrollments e ON e.section_id = s.section_id
WHERE s.semester = '2026-FALL'
GROUP BY s.section_id, c.code
HAVING COUNT(e.student_id) > s.capacity;
-- COUNT(*) посчитал бы строку, которую LEFT JOIN дополнил NULL-ами, -> 1 для пустой секции.
-- COUNT(e.student_id) считает только не-NULL значения -> 0.
-- s.capacity не нужен в GROUP BY: s.section_id — PK, остальные столбцы s от него
-- функционально зависят.


-- ---------------------------------------------------------------------
-- I5. Ловушка ON vs WHERE
-- ---------------------------------------------------------------------
-- Неправильно: WHERE c.code = ... отбрасывает строки, где c.code IS NULL,
-- т.е. ровно тех студентов, которых добавил LEFT JOIN -> фактически INNER JOIN.
SELECT st.full_name, e.score
FROM students st
LEFT JOIN enrollments e ON e.student_id = st.student_id
LEFT JOIN sections s    ON s.section_id = e.section_id
LEFT JOIN courses c     ON c.course_id = s.course_id
WHERE c.code = 'CSE2101' AND s.semester = '2026-FALL';

-- Правильно: сначала внутреннее соединение «запись+секция+курс», затем LEFT JOIN
-- к студентам, а фильтр — в ON.
SELECT st.full_name, e.score
FROM students st
LEFT JOIN (enrollments e
           JOIN sections s ON s.section_id = e.section_id
           JOIN courses  c ON c.course_id  = s.course_id)
       ON e.student_id = st.student_id
      AND c.code = 'CSE2101'
      AND s.semester = '2026-FALL'
ORDER BY st.student_id;
-- Замечание: в результате нельзя отличить «не записан» от «записан, но оценки ещё нет»
-- (оба дают NULL). Если это важно, добавьте (e.student_id IS NOT NULL) AS enrolled.


-- ---------------------------------------------------------------------
-- I6. Non-equi join
-- ---------------------------------------------------------------------
SELECT st.full_name, c.code, e.score, g.letter
FROM enrollments e
JOIN students st USING (student_id)
JOIN sections s  USING (section_id)
JOIN courses  c  USING (course_id)
LEFT JOIN grade_scale g
       ON e.score BETWEEN g.min_score AND g.max_score
ORDER BY c.code, st.full_name;
-- Что будет с 89.5 при шкале 80–89 и 90–100? Оно не попадает ни в один диапазон
-- (89 < 89.5 < 90). С LEFT JOIN letter = NULL, с INNER JOIN строка исчезнет совсем.
-- Если бы диапазоны пересекались (80–90 и 90–100), то 90 дало бы ДВЕ строки.

-- Исправление: полуоткрытые диапазоны [min, next_min). Верхняя граница берётся
-- из следующей строки шкалы, поэтому «дыр» и пересечений не бывает.
SELECT st.full_name, c.code, e.score, g.letter
FROM enrollments e
JOIN students st USING (student_id)
JOIN sections s  USING (section_id)
JOIN courses  c  USING (course_id)
LEFT JOIN (SELECT letter, min_score,
                  LEAD(min_score) OVER (ORDER BY min_score) AS next_min
           FROM grade_scale) g
       ON e.score >= g.min_score
      AND (e.score < g.next_min OR g.next_min IS NULL)
ORDER BY c.code, st.full_name;


-- ---------------------------------------------------------------------
-- I7. FULL OUTER JOIN — сверка
-- ---------------------------------------------------------------------
-- ВНИМАНИЕ: в эталоне из PDF секции НЕ отфильтрованы по кафедре CS.
-- Поэтому любая FALL-секция другой кафедры (например MAT1101 у Marat Kasymov)
-- не находит пары среди преподавателей CS и попадает в результат как
-- «секция без преподавателя» — это ошибка. Исправленная версия:
SELECT i.full_name, s.section_id, s.code
FROM (SELECT *
      FROM instructors
      WHERE dept_id = (SELECT dept_id FROM departments
                       WHERE name = 'Computer Science')) i
FULL JOIN (SELECT s.*, c.code
           FROM sections s
           JOIN courses c USING (course_id)
           JOIN departments d USING (dept_id)
           WHERE s.semester = '2026-FALL'
             AND d.name = 'Computer Science') s
       ON s.instr_id = i.instr_id
WHERE i.instr_id IS NULL OR s.section_id IS NULL;
-- Почему подзапросы: условие в WHERE на столбец одной стороны (например
-- s.semester = ...) выкинет строки, где эта сторона дополнена NULL-ами,
-- и FULL JOIN выродится в LEFT/RIGHT/INNER. А WHERE i.instr_id IS NULL OR
-- s.section_id IS NULL здесь корректен — это и есть фильтр «нет пары».
-- Нюанс: CS-секция, которую ведёт преподаватель другой кафедры, тоже окажется
-- «без пары». Если нужны строго секции с instr_id IS NULL, добавьте это условие
-- для правой стороны.


-- ---------------------------------------------------------------------
-- I8. Составное условие соединения
-- ---------------------------------------------------------------------
SELECT st.full_name, i.full_name AS advisor, c.code
FROM students st
JOIN enrollments e ON e.student_id = st.student_id
JOIN sections s    ON s.section_id = e.section_id
                  AND s.instr_id   = st.advisor_id   -- условие ссылается на 2 таблицы
JOIN instructors i ON i.instr_id   = st.advisor_id
JOIN courses c     ON c.course_id  = s.course_id
WHERE s.semester = '2026-FALL';


-- ---------------------------------------------------------------------
-- A1. Fan-out (двойной подсчёт)
-- ---------------------------------------------------------------------
-- Неправильно: каждая секция соединяется с каждым подопечным -> N×M строк.
SELECT i.full_name, COUNT(s.section_id) AS sections, COUNT(st.student_id) AS advisees
FROM instructors i
LEFT JOIN sections s  ON s.instr_id   = i.instr_id
LEFT JOIN students st ON st.advisor_id = i.instr_id
GROUP BY i.instr_id
ORDER BY i.instr_id;

-- Правильно: агрегировать каждую ветку до соединения (одна строка на преподавателя).
SELECT i.full_name,
       COALESCE(s.cnt, 0) AS sections,
       COALESCE(a.cnt, 0) AS advisees
FROM instructors i
LEFT JOIN (SELECT instr_id, COUNT(*) AS cnt
           FROM sections GROUP BY instr_id) s   ON s.instr_id   = i.instr_id
LEFT JOIN (SELECT advisor_id, COUNT(*) AS cnt
           FROM students GROUP BY advisor_id) a ON a.advisor_id = i.instr_id
ORDER BY i.instr_id;

-- Заплатка COUNT(DISTINCT ...) работает, потому что у дублей одинаковый ключ:
SELECT i.full_name, COUNT(DISTINCT s.section_id), COUNT(DISTINCT st.student_id)
FROM instructors i
LEFT JOIN sections s  ON s.instr_id   = i.instr_id
LEFT JOIN students st ON st.advisor_id = i.instr_id
GROUP BY i.instr_id
ORDER BY i.instr_id;
-- Почему она не спасает SUM/AVG: SUM(DISTINCT x) убирает одинаковые ЗНАЧЕНИЯ,
-- а не дубли строк. Два разных студента с оценкой 80 — это 80+80, но SUM(DISTINCT)
-- даст 80. А без DISTINCT каждое значение умножено на размер другой ветки.
-- AVG по дублированным строкам искажается, если дубли распределены неравномерно,
-- а AVG(DISTINCT) опять схлопывает совпадающие значения. Лечится только
-- предварительной агрегацией.


-- ---------------------------------------------------------------------
-- A2. Top-N в группе через LATERAL
-- ---------------------------------------------------------------------
SELECT c.code, t.full_name, t.score
FROM courses c
LEFT JOIN LATERAL (
        SELECT st.full_name, e.score
        FROM sections s
        JOIN enrollments e ON e.section_id = s.section_id
        JOIN students st   ON st.student_id = e.student_id
        WHERE s.course_id = c.course_id
          AND e.score IS NOT NULL
        ORDER BY e.score DESC
        FETCH FIRST 3 ROWS WITH TIES
) t ON true
ORDER BY c.code, t.score DESC;
-- CROSS JOIN LATERAL — то же, но курсы без оценок пропадут (подзапрос вернул 0 строк).
-- LEFT JOIN LATERAL ... ON true оставляет такой курс одной строкой с NULL.
-- WITH TIES: если 3-е место делят несколько студентов, вернутся все они
-- (строк может быть больше 3). Без WITH TIES — ровно 3, выбор среди равных произвольный.

-- Вариант через оконные функции. RANK() <= 3 ≈ WITH TIES; ROW_NUMBER() <= 3 ≈ ровно 3.
SELECT code, full_name, score
FROM (SELECT c.code, st.full_name, e.score,
             RANK() OVER (PARTITION BY c.course_id ORDER BY e.score DESC) AS rnk
      FROM courses c
      JOIN sections s    ON s.course_id   = c.course_id
      JOIN enrollments e ON e.section_id  = s.section_id
      JOIN students st   ON st.student_id = e.student_id
      WHERE e.score IS NOT NULL) ranked
WHERE rnk <= 3
ORDER BY code, score DESC;
-- Этот вариант теряет курсы без оценок (нужен ещё LEFT JOIN от courses),
-- зато ранжирует всё одним проходом. LATERAL выгоднее, когда групп мало, а
-- есть индекс под ORDER BY внутри подзапроса.


-- ---------------------------------------------------------------------
-- A3. Нарушения пререквизитов
-- ---------------------------------------------------------------------
SELECT st.full_name, c.code AS course, pc.code AS missing_prereq
FROM enrollments e
JOIN sections s      ON s.section_id  = e.section_id
JOIN students st     ON st.student_id = e.student_id
JOIN courses c       ON c.course_id   = s.course_id
JOIN prerequisites p ON p.course_id   = s.course_id
JOIN courses pc      ON pc.course_id  = p.prereq_id
WHERE s.semester = '2026-FALL'
  AND NOT EXISTS (
        SELECT 1
        FROM enrollments e2
        JOIN sections s2 ON s2.section_id = e2.section_id
        WHERE e2.student_id = e.student_id      -- ссылка на внешнюю e
          AND s2.course_id  = p.prereq_id       -- ссылка на внешнюю p
          AND s2.starts_on  < s.starts_on       -- ссылка на внешнюю s
          AND e2.score >= 50)
ORDER BY st.full_name, course, missing_prereq;

-- Переписано через NOT IN:
SELECT st.full_name, c.code AS course, pc.code AS missing_prereq
FROM enrollments e
JOIN sections s      ON s.section_id  = e.section_id
JOIN students st     ON st.student_id = e.student_id
JOIN courses c       ON c.course_id   = s.course_id
JOIN prerequisites p ON p.course_id   = s.course_id
JOIN courses pc      ON pc.course_id  = p.prereq_id
WHERE s.semester = '2026-FALL'
  AND p.prereq_id NOT IN (
        SELECT s2.course_id
        FROM enrollments e2
        JOIN sections s2 ON s2.section_id = e2.section_id
        WHERE e2.student_id = e.student_id
          AND s2.starts_on  < s.starts_on
          AND e2.score >= 50)
ORDER BY st.full_name, course, missing_prereq;
-- Почему NOT IN опасен: x NOT IN (a, b, NULL) = x<>a AND x<>b AND x<>NULL.
-- Последнее даёт NULL, всё выражение — NULL или FALSE, но никогда не TRUE,
-- поэтому ОДИН NULL в подзапросе превращает результат в пустой.
-- Здесь это не срабатывает только потому, что sections.course_id объявлен NOT NULL.
-- Стоит выбрать в подзапросе nullable-столбец (например s2.instr_id в похожей
-- задаче) — и запрос молча вернёт 0 строк. Плюс NOT IN хуже оптимизируется:
-- планировщик не превращает его в Hash Anti Join, в отличие от NOT EXISTS.


-- ---------------------------------------------------------------------
-- A4. Реляционное деление
-- ---------------------------------------------------------------------
-- Версия 1: подсчёт
SELECT st.student_id, st.full_name
FROM students st
JOIN enrollments e ON e.student_id = st.student_id AND e.score >= 50
JOIN sections s    ON s.section_id = e.section_id
JOIN courses c     ON c.course_id  = s.course_id
JOIN departments d ON d.dept_id    = c.dept_id
WHERE d.name = 'Computer Science'
GROUP BY st.student_id, st.full_name
HAVING COUNT(DISTINCT c.course_id) = (
    SELECT COUNT(*) FROM courses c2
    JOIN departments d2 USING (dept_id)
    WHERE d2.name = 'Computer Science');

-- Версия 2: двойной NOT EXISTS («нет такого курса CS, который студент не сдал»)
SELECT st.student_id, st.full_name
FROM students st
WHERE NOT EXISTS (
    SELECT 1 FROM courses c JOIN departments d USING (dept_id)
    WHERE d.name = 'Computer Science'
      AND NOT EXISTS (
          SELECT 1 FROM enrollments e JOIN sections s USING (section_id)
          WHERE e.student_id = st.student_id
            AND s.course_id  = c.course_id
            AND e.score >= 50));
-- Если на кафедре 0 курсов: версия 2 вернёт ВСЕХ студентов («для всех элементов
-- пустого множества» — истина), версия 1 — НИКОГО (JOIN с курсами CS не даст строк).
-- COUNT(DISTINCT) в версии 1 обязателен: пересдача курса дала бы две строки.


-- ---------------------------------------------------------------------
-- A5. Рекурсивное соединение
-- ---------------------------------------------------------------------
-- Ручная защита от циклов через массив пути:
WITH RECURSIVE chain AS (
    SELECT p.prereq_id, 1 AS depth, ARRAY[p.course_id, p.prereq_id] AS path
    FROM prerequisites p
    JOIN courses c ON c.course_id = p.course_id
    WHERE c.code = 'CSE4101'
  UNION ALL
    SELECT p.prereq_id, ch.depth + 1, ch.path || p.prereq_id
    FROM chain ch
    JOIN prerequisites p ON p.course_id = ch.prereq_id
    WHERE p.prereq_id <> ALL (ch.path)
)
SELECT c.code, c.title, MIN(ch.depth) AS depth
FROM chain ch
JOIN courses c ON c.course_id = ch.prereq_id
GROUP BY c.code, c.title
ORDER BY depth, c.code;

-- Альтернатива PostgreSQL 14+: предложение CYCLE.
-- Оно само ведёт путь, ставит флаг is_cycle и прекращает рекурсию на повторе.
WITH RECURSIVE chain(course_id, prereq_id, depth) AS (
    SELECT p.course_id, p.prereq_id, 1
    FROM prerequisites p
    JOIN courses c ON c.course_id = p.course_id
    WHERE c.code = 'CSE4101'
  UNION ALL
    SELECT p.course_id, p.prereq_id, ch.depth + 1
    FROM chain ch
    JOIN prerequisites p ON p.course_id = ch.prereq_id
) CYCLE prereq_id SET is_cycle USING path
SELECT c.code, c.title, MIN(ch.depth) AS depth
FROM chain ch
JOIN courses c ON c.course_id = ch.prereq_id
WHERE NOT ch.is_cycle
GROUP BY c.code, c.title
ORDER BY depth, c.code;
-- Отличие: CYCLE выпускает одну «циклическую» строку (is_cycle = true) и на ней
-- останавливается, поэтому её отфильтровываем. Ручной вариант вообще не пускает
-- такую строку, и в пути у него есть стартовый курс CSE4101 (цикл обратно в него
-- тоже ловится), а CYCLE отслеживает только prereq_id.


-- ---------------------------------------------------------------------
-- A6. Максимум в группе с учётом ничьих
-- ---------------------------------------------------------------------
-- Соединение с агрегатом — ничьи сохраняются:
SELECT d.name, i.full_name, i.salary
FROM instructors i
JOIN departments d ON d.dept_id = i.dept_id
JOIN (SELECT dept_id, MAX(salary) AS max_sal
      FROM instructors GROUP BY dept_id) m
  ON m.dept_id = i.dept_id AND m.max_sal = i.salary
ORDER BY d.name, i.full_name;

-- DISTINCT ON — ровно одна строка на кафедру, при ничьей выбор произвольный.
-- Чтобы результат был детерминирован, добавьте tie-breaker (например, i.full_name).
SELECT DISTINCT ON (i.dept_id) d.name, i.full_name, i.salary
FROM instructors i JOIN departments d USING (dept_id)
ORDER BY i.dept_id, i.salary DESC, i.full_name;

-- Третья версия — RANK(): ничьи сохраняются, как в версии 1, и один проход по таблице.
SELECT name, full_name, salary
FROM (SELECT d.name, i.full_name, i.salary,
             RANK() OVER (PARTITION BY i.dept_id ORDER BY i.salary DESC) AS rnk
      FROM instructors i
      JOIN departments d USING (dept_id)) t
WHERE rnk = 1
ORDER BY name, full_name;
-- На тестовых данных у Mathematics ничья (400000): версии 1 и 3 возвращают обоих,
-- DISTINCT ON — только одного. Преподаватели без кафедры выпадают во всех версиях
-- (INNER JOIN с departments).


-- ---------------------------------------------------------------------
-- A7. Соединения в DML  (в транзакции с ROLLBACK, чтобы не портить данные)
-- ---------------------------------------------------------------------
BEGIN;

UPDATE instructors i
SET salary = salary * 1.05
FROM (SELECT s.instr_id
      FROM sections s
      JOIN enrollments e ON e.section_id = s.section_id
      WHERE s.semester = '2026-SPRING' AND e.score IS NOT NULL
      GROUP BY s.instr_id
      HAVING AVG(e.score) >= 85) top
WHERE top.instr_id = i.instr_id
RETURNING i.full_name, i.salary;

DELETE FROM enrollments e
USING sections s
WHERE s.section_id = e.section_id
  AND s.semester   = '2026-FALL'
  AND s.instr_id IS NULL
  AND e.score IS NULL
RETURNING e.student_id, e.section_id;

ROLLBACK;
-- Почему источник агрегируется заранее: если бы мы соединили instructors напрямую
-- с enrollments, каждая строка-преподаватель совпала бы с N записями. UPDATE ... FROM
-- обновит строку только ОДИН раз, взяв произвольное совпадение, — при SET через
-- значение из источника результат был бы непредсказуемым. Подзапрос с GROUP BY
-- гарантирует ровно одну строку на instr_id.
-- Средний балл здесь считается по всем оценкам весеннего семестра (взвешен числом
-- студентов), а не как среднее средних по секциям — это стоит оговорить.


-- ---------------------------------------------------------------------
-- A8. Стратегии соединения и индексы — см. 02_A8_explain.sql и ответ в чате.
-- ---------------------------------------------------------------------