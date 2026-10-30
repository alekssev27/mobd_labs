-- Лабораторная работа №2. Наполнение базы маркетплейса
-- PostgreSQL / mobd_lab1
-- Скрипт предназначен для первоначального наполнения пустых таблиц
-- (кроме уже существующего пользователя Test User). Повторный запуск
-- добавит дополнительные товары, заказы и адреса.

BEGIN;

-- 1. Покупатели
INSERT INTO users (full_name, email, phone, role)
SELECT 'Покупатель ' || g,
       'lab2.buyer.' || g || '@example.com',
       '+7999000' || LPAD(g::text, 4, '0'),
       'buyer'
FROM generate_series(1, 30) AS g
ON CONFLICT (email) DO NOTHING;

-- 2. Продавцы и учётные записи продавцов
INSERT INTO users (full_name, email, phone, role)
SELECT 'Продавец ' || g,
       'lab2.seller.' || g || '@example.com',
       '+7888000' || LPAD(g::text, 4, '0'),
       'seller'
FROM generate_series(1, 10) AS g
ON CONFLICT (email) DO NOTHING;

INSERT INTO sellers (user_id, store_name, description)
SELECT u.id, 'Магазин ' || g,
       'Тестовый магазин для лабораторной работы'
FROM generate_series(1, 10) AS g
JOIN users u ON u.email = 'lab2.seller.' || g || '@example.com'
ON CONFLICT (user_id) DO NOTHING;

-- 3. Категории и подкатегории
INSERT INTO categories (name, description)
VALUES
 ('Электроника', 'Электронные устройства'),
 ('Одежда', 'Одежда и аксессуары'),
 ('Книги', 'Книги разных жанров'),
 ('Дом', 'Товары для дома'),
 ('Спорт', 'Спортивные товары')
ON CONFLICT (name) DO NOTHING;

INSERT INTO categories (parent_id, name, description)
SELECT c.id, v.child_name, 'Подкатегория товаров'
FROM (VALUES
 ('Электроника', 'Смартфоны'),
 ('Электроника', 'Компьютеры'),
 ('Одежда', 'Обувь'),
 ('Одежда', 'Верхняя одежда'),
 ('Дом', 'Мебель')
) AS v(parent_name, child_name)
JOIN categories c ON c.name = v.parent_name
ON CONFLICT (name) DO NOTHING;

-- 4. Адреса покупателей
INSERT INTO addresses (user_id, city, street, house, apartment, postal_code)
SELECT u.id, 'Москва', 'Тестовая улица', g::text,
       (g + 10)::text, '101000'
FROM generate_series(1, 30) AS g
JOIN users u ON u.email = 'lab2.buyer.' || g || '@example.com';

-- 5. Корзины
INSERT INTO carts (user_id)
SELECT u.id
FROM users u
WHERE u.email LIKE 'lab2.buyer.%@example.com'
ON CONFLICT (user_id) DO NOTHING;

-- 6. 1 000 товаров
INSERT INTO products
 (seller_id, category_id, title, description, price, stock_quantity, is_active)
SELECT s.id, c.id,
       'Тестовый товар №' || g,
       'Описание тестового товара №' || g,
       (1000 + random() * 49000)::numeric(12,2),
       (random() * 100)::integer,
       (random() > 0.1)
FROM generate_series(1, 1000) AS g
CROSS JOIN LATERAL (
 SELECT id FROM sellers ORDER BY id
 LIMIT 1 OFFSET ((g - 1) % 10)
) s
CROSS JOIN LATERAL (
 SELECT id FROM categories ORDER BY id
 LIMIT 1 OFFSET ((g - 1) % 10)
) c;

-- 7. Позиции корзин
INSERT INTO cart_items (cart_id, product_id, quantity)
SELECT ca.id, p.id, ((ca.id + p.id) % 5 + 1)::integer
FROM carts ca
CROSS JOIN LATERAL (
 SELECT id FROM products ORDER BY id
 LIMIT 2 OFFSET ((ca.id - 1) % 999)
) p
ON CONFLICT (cart_id, product_id) DO NOTHING;

-- 8. 1 000 заказов
INSERT INTO orders (user_id, status, total_amount, created_at)
SELECT u.id,
       CASE
        WHEN g % 5 = 0 THEN 'new'
        WHEN g % 5 = 1 THEN 'paid'
        WHEN g % 5 = 2 THEN 'processing'
        WHEN g % 5 = 3 THEN 'shipped'
        ELSE 'delivered'
       END,
       0,
       TIMESTAMPTZ '2026-01-01 00:00:00+00' + g * INTERVAL '1 second'
FROM generate_series(1, 1000) AS g
JOIN users u
 ON u.email = 'lab2.buyer.' || (((g - 1) % 30) + 1) || '@example.com';

-- 9. Две позиции на каждый заказ
INSERT INTO order_items (order_id, product_id, quantity, unit_price)
SELECT o.id, p.id, ((o.id + j) % 4 + 1)::integer, p.price
FROM orders o
CROSS JOIN generate_series(1, 2) AS j
JOIN products p
 ON p.id = ((o.id * 7 + j * 13 - 1) % 1000) + 1
WHERE o.created_at >= TIMESTAMPTZ '2026-01-01 00:00:00+00'
  AND o.created_at < TIMESTAMPTZ '2026-01-02 00:00:00+00';

-- 10. Пересчёт суммы заказа
UPDATE orders o
SET total_amount = (
 SELECT SUM(oi.quantity * oi.unit_price)
 FROM order_items oi
 WHERE oi.order_id = o.id
)
WHERE o.created_at >= TIMESTAMPTZ '2026-01-01 00:00:00+00'
  AND o.created_at < TIMESTAMPTZ '2026-01-02 00:00:00+00';

-- 11. Платежи
INSERT INTO payments (order_id, amount, status, paid_at)
SELECT o.id, o.total_amount,
       CASE
        WHEN o.status IN ('paid', 'processing', 'shipped', 'delivered') THEN 'paid'
        WHEN o.id % 7 = 0 THEN 'failed'
        ELSE 'pending'
       END,
       CASE
        WHEN o.status IN ('paid', 'processing', 'shipped', 'delivered')
          THEN o.created_at + INTERVAL '1 minute'
        ELSE NULL
       END
FROM orders o
WHERE o.created_at >= TIMESTAMPTZ '2026-01-01 00:00:00+00'
  AND o.created_at < TIMESTAMPTZ '2026-01-02 00:00:00+00';

-- 12. Доставки
INSERT INTO deliveries (order_id, address_id, delivery_status, delivery_date)
SELECT o.id, a.id,
       CASE
        WHEN o.status = 'delivered' THEN 'delivered'
        WHEN o.status = 'shipped' THEN 'in_transit'
        ELSE 'created'
       END,
       CASE
        WHEN o.status IN ('shipped', 'delivered')
          THEN o.created_at + INTERVAL '2 days'
        ELSE NULL
       END
FROM orders o
JOIN users u ON u.id = o.user_id
JOIN addresses a ON a.user_id = u.id
WHERE o.created_at >= TIMESTAMPTZ '2026-01-01 00:00:00+00'
  AND o.created_at < TIMESTAMPTZ '2026-01-02 00:00:00+00';

COMMIT;
