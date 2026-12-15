-- psql -v ON_ERROR_STOP=1 -f lab05-transactions/demo.sql
-- Требуются начальные данные. Демонстрация COMMIT создаёт один реальный заказ.
\set ON_ERROR_STOP on
BEGIN;
SELECT place_order((SELECT id FROM users WHERE email = 'lab2.buyer.1@example.com'),
    jsonb_build_array(jsonb_build_object('product_id', p.id, 'quantity', 1))) AS committed_order
FROM products p WHERE p.is_active AND p.stock_quantity > 0 ORDER BY p.id LIMIT 1;
COMMIT;

-- Создаём снимок до ошибочной транзакции. Строка в order_items будет
-- добавлена до ошибки; ROLLBACK должен отменить обе вставки.
CREATE TEMP TABLE lab5_snapshot AS
SELECT (SELECT count(*) FROM orders) AS orders_count,
       (SELECT count(*) FROM order_items) AS items_count,
       (SELECT sum(stock_quantity) FROM products) AS stock_sum;
BEGIN;
INSERT INTO orders(user_id) SELECT id FROM users WHERE email = 'lab2.buyer.1@example.com'
RETURNING id AS failed_order_id \gset
INSERT INTO order_items(order_id, product_id, quantity, unit_price)
SELECT :failed_order_id, id, 1, price FROM products ORDER BY id LIMIT 1;
-- Проверка CHECK намеренно нарушается. Ожидается сообщение ERROR.
\set ON_ERROR_STOP off
UPDATE products SET stock_quantity = -1 WHERE id = (SELECT min(id) FROM products);
\set ON_ERROR_STOP on
ROLLBACK;
SELECT s.orders_count = (SELECT count(*) FROM orders) AS orders_unchanged,
       s.items_count = (SELECT count(*) FROM order_items) AS items_unchanged,
       s.stock_sum = (SELECT sum(stock_quantity) FROM products) AS stock_unchanged
FROM lab5_snapshot s;

-- Остальные проверки оставляют данные без изменений.
BEGIN;
UPDATE products SET price = price + 1 WHERE id = (SELECT min(id) FROM products);
SELECT product_id, old_price, new_price FROM product_price_audit ORDER BY id DESC LIMIT 1;
SELECT seller_revenue((SELECT min(id) FROM sellers), '2026-01-01+00', '2026-01-02+00') AS seller_revenue;
ROLLBACK;
