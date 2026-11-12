-- Лабораторная работа №3. Многотабличные запросы и представления
-- PostgreSQL; схема lab01-design/schema.sql и данные lab02-select/seed_data.sql.

-- 1. INNER JOIN: товары вместе с категорией и магазином продавца.
SELECT p.id,
       p.title,
       c.name AS category_name,
       s.store_name AS seller_name,
       p.price
FROM products AS p
JOIN categories AS c ON c.id = p.category_id
JOIN sellers AS s ON s.id = p.seller_id
ORDER BY p.id
LIMIT 30;

-- 2. LEFT JOIN: все товары, в том числе товары без заказов.
SELECT p.id,
       p.title,
       COUNT(oi.order_id) AS order_lines_count,
       COALESCE(SUM(oi.quantity), 0) AS units_sold,
       COALESCE(SUM(oi.quantity * oi.unit_price), 0)::numeric(14, 2) AS revenue
FROM products AS p
LEFT JOIN order_items AS oi ON oi.product_id = p.id
GROUP BY p.id, p.title
ORDER BY units_sold, p.id
LIMIT 30;

-- 3. Агрегация: число товаров и диапазон цен в каждой категории.
SELECT c.id,
       c.name,
       COUNT(p.id) AS products_count,
       ROUND(AVG(p.price), 2) AS average_price,
       MIN(p.price) AS min_price,
       MAX(p.price) AS max_price
FROM categories AS c
LEFT JOIN products AS p ON p.category_id = c.id
GROUP BY c.id, c.name
ORDER BY products_count DESC, c.name;

-- 4. HAVING: продавцы с выручкой по оплаченным и выполненным заказам > 100 000.
SELECT s.id,
       s.store_name,
       SUM(oi.quantity * oi.unit_price)::numeric(14, 2) AS revenue
FROM sellers AS s
JOIN products AS p ON p.seller_id = s.id
JOIN order_items AS oi ON oi.product_id = p.id
JOIN orders AS o ON o.id = oi.order_id
WHERE o.status IN ('paid', 'processing', 'shipped', 'delivered')
GROUP BY s.id, s.store_name
HAVING SUM(oi.quantity * oi.unit_price) > 100000
ORDER BY revenue DESC;

-- 5a. Скалярный подзапрос: товары дороже средней цены каталога.
SELECT id, title, price
FROM products
WHERE price > (SELECT AVG(price) FROM products)
ORDER BY price DESC
LIMIT 30;

-- 5b. IN: товары из категорий, где есть активные товары дороже 20 000.
SELECT id, title, category_id, price
FROM products
WHERE category_id IN (
    SELECT DISTINCT category_id
    FROM products
    WHERE is_active AND price > 20000
)
ORDER BY category_id, price DESC
LIMIT 30;

-- 5c. EXISTS: покупатели, у которых есть хотя бы один заказ.
SELECT u.id, u.full_name, u.email
FROM users AS u
WHERE u.role = 'buyer'
  AND EXISTS (
      SELECT 1
      FROM orders AS o
      WHERE o.user_id = u.id
  )
ORDER BY u.id
LIMIT 30;

-- 6a. CTE: выручка и доля выручки каждого магазина.
WITH seller_revenue AS (
    SELECT p.seller_id,
           SUM(oi.quantity * oi.unit_price)::numeric(14, 2) AS revenue
    FROM products AS p
    JOIN order_items AS oi ON oi.product_id = p.id
    JOIN orders AS o ON o.id = oi.order_id
    WHERE o.status IN ('paid', 'processing', 'shipped', 'delivered')
    GROUP BY p.seller_id
)
SELECT s.store_name,
       sr.revenue,
       ROUND(100.0 * sr.revenue / NULLIF(SUM(sr.revenue) OVER (), 0), 2)
           AS revenue_share_percent
FROM seller_revenue AS sr
JOIN sellers AS s ON s.id = sr.seller_id
ORDER BY sr.revenue DESC;

-- 6b. Рекурсивный CTE: путь от корневых категорий до подкатегорий.
WITH RECURSIVE category_tree AS (
    SELECT id, parent_id, name, 0 AS depth, name::text AS path
    FROM categories
    WHERE parent_id IS NULL
    UNION ALL
    SELECT c.id,
           c.parent_id,
           c.name,
           ct.depth + 1,
           (ct.path || ' / ' || c.name)::text
    FROM categories AS c
    JOIN category_tree AS ct ON c.parent_id = ct.id
)
SELECT id, parent_id, name, depth, path
FROM category_tree
ORDER BY path;

-- 7a. VIEW: выручка и число заказов продавца, включая продавцов без продаж.
CREATE OR REPLACE VIEW seller_revenue AS
SELECT s.id AS seller_id,
       s.store_name,
       COALESCE(
           SUM(oi.quantity * oi.unit_price)
               FILTER (WHERE o.status IN ('paid', 'processing', 'shipped', 'delivered')),
           0
       )::numeric(14, 2) AS revenue,
       COUNT(DISTINCT o.id)
           FILTER (WHERE o.status IN ('paid', 'processing', 'shipped', 'delivered'))
           AS orders_count
FROM sellers AS s
LEFT JOIN products AS p ON p.seller_id = s.id
LEFT JOIN order_items AS oi ON oi.product_id = p.id
LEFT JOIN orders AS o ON o.id = oi.order_id
GROUP BY s.id, s.store_name;

-- 7b. VIEW: продажи по каждому товару, включая товары без заказов.
CREATE OR REPLACE VIEW product_sales_summary AS
SELECT p.id AS product_id,
       p.title,
       p.price,
       COUNT(oi.order_id) AS order_lines_count,
       COALESCE(SUM(oi.quantity), 0) AS units_sold,
       COALESCE(SUM(oi.quantity * oi.unit_price), 0)::numeric(14, 2) AS revenue
FROM products AS p
LEFT JOIN order_items AS oi ON oi.product_id = p.id
GROUP BY p.id, p.title, p.price;

-- Демонстрация созданных представлений.
SELECT seller_id, store_name, revenue, orders_count
FROM seller_revenue
ORDER BY revenue DESC
LIMIT 20;

SELECT product_id, title, order_lines_count, units_sold, revenue
FROM product_sales_summary
ORDER BY units_sold DESC, product_id
LIMIT 20;
