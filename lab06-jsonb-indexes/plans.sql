-- psql -v ON_ERROR_STOP=1 -f lab06-jsonb-indexes/plans.sql
-- Сравнение на одной и той же базе. Удаляются только индексы этой лабораторной.
DROP INDEX IF EXISTS idx_lab6_products_category_price;
DROP INDEX IF EXISTS idx_lab6_products_attributes_gin;
ANALYZE products;
\echo 'BASELINE: сортировка товаров по категории и цене (запрос 6 лабораторной 2, LIMIT)'
EXPLAIN (ANALYZE, BUFFERS) SELECT id, title, category_id, price FROM products
ORDER BY category_id, price DESC LIMIT 20;
\echo 'BASELINE: выборка по категории и цене (фильтрация и сортировка лабораторной 2)'
EXPLAIN (ANALYZE, BUFFERS) SELECT id, title, price FROM products
WHERE category_id = 1 AND price BETWEEN 1000 AND 5000 ORDER BY price DESC;
\echo 'BASELINE: JSONB @>'
EXPLAIN (ANALYZE, BUFFERS) SELECT id, title FROM products
WHERE attributes @> '{"color":"limited_black"}'::jsonb;
CREATE INDEX idx_lab6_products_category_price ON products(category_id, price DESC);
CREATE INDEX idx_lab6_products_attributes_gin ON products USING gin(attributes);
ANALYZE products;
\echo 'WITH INDEX: сортировка товаров по категории и цене'
EXPLAIN (ANALYZE, BUFFERS) SELECT id, title, category_id, price FROM products
ORDER BY category_id, price DESC LIMIT 20;
\echo 'WITH INDEX: выборка по категории и цене'
EXPLAIN (ANALYZE, BUFFERS) SELECT id, title, price FROM products
WHERE category_id = 1 AND price BETWEEN 1000 AND 5000 ORDER BY price DESC;
\echo 'WITH GIN: JSONB @>'
EXPLAIN (ANALYZE, BUFFERS) SELECT id, title FROM products
WHERE attributes @> '{"color":"limited_black"}'::jsonb;
