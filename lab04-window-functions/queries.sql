-- Лабораторная работа №4. Оконные функции и аналитика данных
-- База: mobd_lab1 (PostgreSQL)

-- 1. Рейтинг товаров по цене внутри каждой категории
SELECT
    p.id,
    p.title,
    c.name AS category_name,
    p.price,
    ROW_NUMBER() OVER (
        PARTITION BY p.category_id
        ORDER BY p.price DESC
    ) AS row_num,
    RANK() OVER (
        PARTITION BY p.category_id
        ORDER BY p.price DESC
    ) AS price_rank,
    DENSE_RANK() OVER (
        PARTITION BY p.category_id
        ORDER BY p.price DESC
    ) AS dense_rank
FROM products p
INNER JOIN categories c ON c.id = p.category_id
ORDER BY c.name, p.price DESC;


-- 2. Три самых дорогих товара в каждой категории
WITH ranked_products AS (
    SELECT
        p.id,
        p.title,
        c.name AS category_name,
        p.price,
        ROW_NUMBER() OVER (
            PARTITION BY p.category_id
            ORDER BY p.price DESC
        ) AS row_num
    FROM products p
    INNER JOIN categories c ON c.id = p.category_id
)
SELECT
    id,
    title,
    category_name,
    price,
    row_num
FROM ranked_products
WHERE row_num <= 3
ORDER BY category_name, row_num;


-- 3. Дневная выручка и нарастающий итог
SELECT
    o.created_at::date AS order_day,
    SUM(oi.quantity * oi.unit_price) AS daily_revenue,
    SUM(SUM(oi.quantity * oi.unit_price)) OVER (
        ORDER BY o.created_at::date
    ) AS running_total
FROM orders o
INNER JOIN order_items oi ON oi.order_id = o.id
GROUP BY o.created_at::date
ORDER BY order_day;


-- 4. Доля выручки продавца в выручке категории
SELECT
    c.name AS category_name,
    s.store_name AS seller_name,
    SUM(oi.quantity * oi.unit_price) AS seller_revenue,
    ROUND(
        SUM(oi.quantity * oi.unit_price) * 100.0
        /
        SUM(SUM(oi.quantity * oi.unit_price)) OVER (
            PARTITION BY c.id
        ),
        2
    ) AS revenue_share_percent
FROM orders o
INNER JOIN order_items oi ON oi.order_id = o.id
INNER JOIN products p ON p.id = oi.product_id
INNER JOIN categories c ON c.id = p.category_id
INNER JOIN sellers s ON s.id = p.seller_id
GROUP BY c.id, c.name, s.id, s.store_name
ORDER BY c.name, revenue_share_percent DESC;


-- 5. Сравнение выручки с предыдущим и следующим днём
WITH daily_revenue AS (
    SELECT
        o.created_at::date AS order_day,
        SUM(oi.quantity * oi.unit_price) AS revenue
    FROM orders o
    INNER JOIN order_items oi ON oi.order_id = o.id
    GROUP BY o.created_at::date
)
SELECT
    order_day,
    revenue,
    LAG(revenue) OVER (
        ORDER BY order_day
    ) AS previous_day_revenue,
    LEAD(revenue) OVER (
        ORDER BY order_day
    ) AS next_day_revenue,
    revenue - LAG(revenue) OVER (
        ORDER BY order_day
    ) AS revenue_change
FROM daily_revenue
ORDER BY order_day;


-- 6a. Средняя цена товаров по категориям с GROUP BY
SELECT
    c.name AS category_name,
    AVG(p.price) AS average_price
FROM products p
INNER JOIN categories c ON c.id = p.category_id
GROUP BY c.id, c.name
ORDER BY c.name;


-- 6b. Средняя цена категории для каждой строки товара с оконной функцией
SELECT
    p.id,
    p.title,
    c.name AS category_name,
    p.price,
    ROUND(
        AVG(p.price) OVER (
            PARTITION BY p.category_id
        ),
        2
    ) AS average_category_price
FROM products p
INNER JOIN categories c ON c.id = p.category_id
ORDER BY c.name, p.price DESC;
