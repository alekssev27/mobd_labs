-- Лабораторная работа №2. Базовые SQL-запросы
-- PostgreSQL / база mobd_lab1

-- 1. DISTINCT и псевдонимы
SELECT DISTINCT
    category_id AS "ID категории",
    title AS "Название товара"
FROM products
ORDER BY category_id, title;

-- 2. Фильтрация AND, OR и скобки
SELECT id, title, price, stock_quantity, is_active
FROM products
WHERE (price BETWEEN 1000 AND 15000)
  AND (is_active = TRUE OR stock_quantity > 50)
ORDER BY price ASC;

-- 3. IN
SELECT id, title, category_id
FROM products
WHERE category_id IN (1, 2, 3)
ORDER BY category_id;

-- 4. ILIKE
SELECT id, title
FROM products
WHERE title ILIKE '%10%'
ORDER BY title;

-- 5. IS NULL
SELECT id, full_name, email
FROM users
WHERE phone IS NULL;

-- 6. Сортировка по двум столбцам в разных направлениях
SELECT id, title, category_id, price
FROM products
ORDER BY category_id ASC, price DESC;

-- 7. Пагинация: первая страница
SELECT id, title, price
FROM products
ORDER BY id
LIMIT 10 OFFSET 0;

-- 8. Пагинация: вторая страница
SELECT id, title, price
FROM products
ORDER BY id
LIMIT 10 OFFSET 10;
