-- Извлечение JSON-значения, текста и проверка вхождения.
SELECT id, title, attributes -> 'warranty_months' AS warranty_json,
       attributes ->> 'color' AS color_text
FROM products WHERE attributes ? 'color' ORDER BY id LIMIT 20;
SELECT id, title, attributes FROM products
WHERE attributes @> '{"color":"limited_black"}'::jsonb ORDER BY id;
