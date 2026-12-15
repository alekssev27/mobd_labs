-- Сравнение вставки одинаковых 100 000 строк в изолированные временные таблицы.
-- Это модель стоимости индексов, а не время вставки в основную таблицу products.
CREATE TEMP TABLE bench_no_index (category_id bigint, price numeric, attributes jsonb);
CREATE TEMP TABLE bench_with_index (LIKE bench_no_index);
CREATE INDEX ON bench_with_index(category_id, price DESC);
CREATE INDEX ON bench_with_index USING gin(attributes);
\echo 'INSERT WITHOUT INDEXES'
EXPLAIN (ANALYZE, BUFFERS) INSERT INTO bench_no_index
SELECT g % 10, (1000 + g % 49000)::numeric,
       jsonb_build_object('color', CASE WHEN g % 100 = 0 THEN 'limited_black' ELSE 'silver' END)
FROM generate_series(1, 100000) AS g;
\echo 'INSERT WITH B-TREE AND GIN'
EXPLAIN (ANALYZE, BUFFERS) INSERT INTO bench_with_index
SELECT g % 10, (1000 + g % 49000)::numeric,
       jsonb_build_object('color', CASE WHEN g % 100 = 0 THEN 'limited_black' ELSE 'silver' END)
FROM generate_series(1, 100000) AS g;
SELECT (SELECT count(*) FROM bench_no_index) AS without_indexes,
       (SELECT count(*) FROM bench_with_index) AS with_indexes;
