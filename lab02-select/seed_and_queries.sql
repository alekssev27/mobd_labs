-- Лабораторная работа №2. Тестовые данные и базовые SQL-запросы
-- Предусловие: выполнен lab01-design/schema.sql.
-- Скрипт очищает данные таблиц и заново создаёт согласованный набор.
BEGIN;
TRUNCATE TABLE deliveries, payments, reviews, order_items, orders, addresses,
    cart_items, carts, stock, products, categories, sellers, users
RESTART IDENTITY CASCADE;

-- Пользователи: 100 покупателей и 20 владельцев магазинов.
INSERT INTO users (full_name, email, phone, role)
SELECT
    CASE WHEN g <= 100 THEN 'Покупатель ' || g ELSE 'Продавец ' || (g - 100) END,
    'user' || g || '@example.test',
    '+7999' || lpad(g::text, 7, '0'),
    CASE WHEN g <= 100 THEN 'buyer' ELSE 'seller' END
FROM generate_series(1, 120) AS g;

INSERT INTO sellers (user_id, store_name, description)
SELECT id, 'Магазин ' || row_number() OVER (ORDER BY id), 'Учебный магазин маркетплейса'
FROM users
WHERE role = 'seller';

INSERT INTO categories (name, description) VALUES
    ('Электроника', 'Электронные устройства'),
    ('Книги', 'Печатные и электронные книги'),
    ('Одежда', 'Одежда и аксессуары');

INSERT INTO categories (parent_id, name, description)
SELECT c.id, x.name, x.description
FROM (VALUES
    ('Электроника', 'Смартфоны', 'Мобильные телефоны'),
    ('Электроника', 'Компьютеры', 'Компьютеры и периферия'),
    ('Книги', 'Программирование', 'Книги о разработке'),
    ('Одежда', 'Обувь', 'Обувь')
) AS x(parent_name, name, description)
JOIN categories c ON c.name = x.parent_name;

INSERT INTO products (seller_id, category_id, title, description, price, is_active, attributes)
SELECT
    ((g - 1) % 20) + 1,
    ((g - 1) % 7) + 1,
    CASE WHEN g % 10 = 0 THEN 'Смартфон модель ' || g ELSE 'Товар ' || g END,
    CASE WHEN g % 4 = 0 THEN NULL ELSE 'Описание товара номер ' || g END,
    (500 + (g * 137 % 250000))::numeric(12,2),
    g % 17 <> 0,
    jsonb_build_object('sku', 'SKU-' || lpad(g::text, 5, '0'), 'batch', g % 12)
FROM generate_series(1, 1000) AS g;

INSERT INTO stock (product_id, quantity)
SELECT id, (id * 7) % 80
FROM products;

INSERT INTO carts (user_id)
SELECT id FROM users WHERE role = 'buyer' ORDER BY id LIMIT 50;

INSERT INTO cart_items (cart_id, product_id, quantity)
SELECT c.id, ((c.id * 13) % 1000) + 1, (c.id % 4) + 1
FROM carts c;

INSERT INTO addresses (user_id, city, street, house, apartment, postal_code)
SELECT id, 'Москва', 'Учебная улица', (id % 100 + 1)::text,
       CASE WHEN id % 3 = 0 THEN NULL ELSE (id % 200 + 1)::text END,
       '101' || lpad(id::text, 3, '0')
FROM users WHERE role = 'buyer';

INSERT INTO orders (user_id, status, total_amount, created_at)
SELECT
    ((g - 1) % 100) + 1,
    CASE WHEN g % 12 = 0 THEN 'cancelled'
         WHEN g % 3 = 0 THEN 'delivered'
         WHEN g % 3 = 1 THEN 'paid'
         ELSE 'processing' END,
    0,
    now() - (g || ' hours')::interval
FROM generate_series(1, 1000) AS g;

INSERT INTO order_items (order_id, product_id, quantity, unit_price)
SELECT o.id, p.id, (o.id % 5) + 1, p.price
FROM orders o
JOIN products p ON p.id = o.id;

UPDATE orders o
SET total_amount = oi.total
FROM (
    SELECT order_id, SUM(quantity * unit_price)::numeric(14,2) AS total
    FROM order_items GROUP BY order_id
) oi
WHERE oi.order_id = o.id;

INSERT INTO payments (order_id, amount, status, paid_at)
SELECT id, total_amount,
       CASE WHEN status = 'cancelled' THEN 'failed' ELSE 'paid' END,
       CASE WHEN status = 'cancelled' THEN NULL ELSE created_at + interval '5 minutes' END
FROM orders;

INSERT INTO deliveries (order_id, address_id, delivery_status, delivery_date)
SELECT o.id, a.id,
       CASE WHEN o.status = 'delivered' THEN 'delivered'
            WHEN o.status = 'cancelled' THEN 'returned'
            ELSE 'in_transit' END,
       CASE WHEN o.status = 'delivered' THEN o.created_at + interval '2 days' ELSE NULL END
FROM orders o
JOIN addresses a ON a.user_id = o.user_id;

INSERT INTO reviews (user_id, product_id, score, comment)
SELECT ((g - 1) % 100) + 1, g, (g % 5) + 1,
       CASE WHEN g % 3 = 0 THEN NULL ELSE 'Отзыв покупателя №' || g END
FROM generate_series(1, 200) AS g;

COMMIT;

-- Проверка объёмов данных (ожидается 1 000 товаров и 1 000 заказов).
SELECT 'users' AS table_name, COUNT(*) AS rows_count FROM users
UNION ALL SELECT 'sellers', COUNT(*) FROM sellers
UNION ALL SELECT 'products', COUNT(*) FROM products
UNION ALL SELECT 'orders', COUNT(*) FROM orders
UNION ALL SELECT 'order_items', COUNT(*) FROM order_items
ORDER BY table_name;

-- 1. DISTINCT и псевдонимы: список уникальных категорий и цен товаров.
SELECT DISTINCT c.name AS category_name, p.price AS product_price
FROM products p
JOIN categories c ON c.id = p.category_id
ORDER BY category_name, product_price
LIMIT 20;

-- 2. Составная фильтрация AND/OR со скобками.
SELECT id, title, price, is_active
FROM products
WHERE is_active = TRUE
  AND (price BETWEEN 1000 AND 10000 OR title ILIKE '%смартфон%')
ORDER BY price DESC
LIMIT 20;

-- 3. BETWEEN и IN.
SELECT id, title, price
FROM products
WHERE price BETWEEN 5000 AND 25000
  AND category_id IN (1, 2, 4)
ORDER BY price;

-- 4. LIKE / ILIKE (без учёта регистра).
SELECT id, title FROM products WHERE title ILIKE '%смартфон%' ORDER BY id LIMIT 20;

-- 5. IS NULL: товары без описания.
SELECT id, title, COALESCE(description, 'нет описания') AS product_description
FROM products
WHERE description IS NULL
ORDER BY id
LIMIT 20;

-- 6. Сортировка по двум полям в разных направлениях.
SELECT id, title, price, created_at
FROM products
ORDER BY price DESC, title ASC
LIMIT 20;

-- 7. Постраничный вывод: страница 2 при размере страницы 20.
SELECT id, title, price
FROM products
ORDER BY id
LIMIT 20 OFFSET 20;

-- Дополнительно: заказы дороже 10 000.
SELECT id, user_id, status, total_amount
FROM orders
WHERE total_amount > 10000
ORDER BY total_amount DESC
LIMIT 20;
