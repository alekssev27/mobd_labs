-- Лабораторная работа №3. Многотабличные запросы и представления
-- Предусловия: выполнены lab01-design/schema.sql и lab02-select/seed_and_queries.sql.

-- 1. INNER JOIN: товар — категория — продавец (не менее трёх таблиц).
SELECT p.id, p.title, c.name AS category_name, s.store_name AS seller_name, p.price
FROM products p
INNER JOIN categories c ON c.id = p.category_id
INNER JOIN sellers s ON s.id = p.seller_id
ORDER BY p.id
LIMIT 30;

-- 2. LEFT JOIN: все товары, включая товары без отзывов.
SELECT p.id, p.title, COUNT(r.id) AS reviews_count,
       ROUND(AVG(r.score)::numeric, 2) AS average_score
FROM products p
LEFT JOIN reviews r ON r.product_id = p.id
GROUP BY p.id, p.title
ORDER BY reviews_count, p.id
LIMIT 30;

-- 3. Агрегация по категориям.
SELECT c.id, c.name, COUNT(p.id) AS products_count,
       ROUND(AVG(p.price), 2) AS average_price,
       MIN(p.price) AS min_price,
       MAX(p.price) AS max_price
FROM categories c
LEFT JOIN products p ON p.category_id = c.id
GROUP BY c.id, c.name
ORDER BY products_count DESC, c.name;

-- 4. HAVING: продавцы с выручкой более 100 000.
SELECT s.id, s.store_name,
       SUM(oi.quantity * oi.unit_price)::numeric(14,2) AS revenue
FROM sellers s
JOIN products p ON p.seller_id = s.id
JOIN order_items oi ON oi.product_id = p.id
JOIN orders o ON o.id = oi.order_id
WHERE o.status <> 'cancelled'
GROUP BY s.id, s.store_name
HAVING SUM(oi.quantity * oi.unit_price) > 100000
ORDER BY revenue DESC;

-- 5a. Скалярный подзапрос: товары дороже средней цены.
SELECT id, title, price
FROM products
WHERE price > (SELECT AVG(price) FROM products)
ORDER BY price DESC
LIMIT 30;

-- 5b. Подзапрос IN: товары категорий, где есть активные товары дороже 50 000.
SELECT id, title, category_id, price
FROM products
WHERE category_id IN (
    SELECT DISTINCT category_id
    FROM products
    WHERE is_active AND price > 50000
)
ORDER BY category_id, price DESC
LIMIT 30;

-- 5c. EXISTS: покупатели, у которых есть хотя бы один заказ.
SELECT u.id, u.full_name, u.email
FROM users u
WHERE u.role = 'buyer'
  AND EXISTS (SELECT 1 FROM orders o WHERE o.user_id = u.id)
ORDER BY u.id
LIMIT 30;

-- 6a. CTE разбивает вычисление выручки на понятные шаги.
WITH seller_revenue AS (
    SELECT p.seller_id, SUM(oi.quantity * oi.unit_price)::numeric(14,2) AS revenue
    FROM products p
    JOIN order_items oi ON oi.product_id = p.id
    JOIN orders o ON o.id = oi.order_id
    WHERE o.status <> 'cancelled'
    GROUP BY p.seller_id
)
SELECT s.store_name, sr.revenue,
       ROUND(100.0 * sr.revenue / NULLIF(SUM(sr.revenue) OVER (), 0), 2) AS revenue_share_percent
FROM seller_revenue sr
JOIN sellers s ON s.id = sr.seller_id
ORDER BY sr.revenue DESC;

-- 6b. Рекурсивный CTE: обход дерева категорий от корневых категорий.
WITH RECURSIVE category_tree AS (
    SELECT id, parent_id, name, 0 AS depth, name::text AS path
    FROM categories
    WHERE parent_id IS NULL
    UNION ALL
    SELECT c.id, c.parent_id, c.name, ct.depth + 1,
           (ct.path || ' / ' || c.name)::text
    FROM categories c
    JOIN category_tree ct ON c.parent_id = ct.id
)
SELECT id, parent_id, name, depth, path
FROM category_tree
ORDER BY path;

-- 7a. Представление: выручка продавцов по позициям заказов.
CREATE OR REPLACE VIEW seller_revenue AS
SELECT s.id AS seller_id, s.store_name,
       COALESCE(SUM(oi.quantity * oi.unit_price)
           FILTER (WHERE o.status <> 'cancelled'), 0)::numeric(14,2) AS revenue,
       COUNT(DISTINCT o.id) FILTER (WHERE o.status <> 'cancelled') AS orders_count
FROM sellers s
LEFT JOIN products p ON p.seller_id = s.id
LEFT JOIN order_items oi ON oi.product_id = p.id
LEFT JOIN orders o ON o.id = oi.order_id
GROUP BY s.id, s.store_name;

-- 7b. Представление: агрегаты отзывов по каждому товару, включая товары без отзывов.
CREATE OR REPLACE VIEW product_review_summary AS
SELECT p.id AS product_id, p.title, p.price,
       COUNT(r.id) AS reviews_count,
       ROUND(AVG(r.score)::numeric, 2) AS average_score
FROM products p
LEFT JOIN reviews r ON r.product_id = p.id
GROUP BY p.id, p.title, p.price;

-- Демонстрация обращения к представлениям.
SELECT seller_id, store_name, revenue, orders_count
FROM seller_revenue
ORDER BY revenue DESC
LIMIT 20;

SELECT product_id, title, reviews_count, average_score
FROM product_review_summary
ORDER BY reviews_count DESC, product_id
LIMIT 20;
