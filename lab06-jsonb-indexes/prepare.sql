-- PostgreSQL, после lab01-design/schema.sql и lab02-select/seed_data.sql.
-- Обновление characteristics перезаписывает характеристики всех товаров.
BEGIN;
ALTER TABLE products ADD COLUMN IF NOT EXISTS attributes jsonb NOT NULL DEFAULT '{}'::jsonb;
UPDATE products p SET attributes = CASE
    WHEN c.name IN ('Электроника', 'Смартфоны', 'Компьютеры') THEN
        jsonb_build_object('kind', 'electronics', 'color', CASE WHEN p.id % 100 = 1 THEN 'limited_black' ELSE 'silver' END,
                           'warranty_months', 12)
    WHEN c.name IN ('Одежда', 'Обувь', 'Верхняя одежда') THEN
        jsonb_build_object('kind', 'clothing', 'size', CASE WHEN p.id % 2 = 0 THEN 'M' ELSE 'L' END)
    WHEN c.name = 'Книги' THEN jsonb_build_object('kind', 'book', 'pages', 200 + (p.id % 300))
    ELSE jsonb_build_object('kind', 'household_or_sport', 'material', 'textile')
END FROM categories c WHERE c.id = p.category_id;
COMMIT;
ANALYZE products;
