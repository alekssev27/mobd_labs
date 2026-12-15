-- Автоматические проверки, не оставляющие тестовых изменений.
BEGIN;
DO $$
DECLARE
 u bigint; p1 bigint; p2 bigint; s_before integer; n_before bigint;
 ord1 bigint; ord2 bigint; price1 numeric; v numeric; audit_before bigint;
BEGIN
 SELECT id INTO u FROM users WHERE email = 'lab2.buyer.1@example.com';
 SELECT id INTO p1 FROM products WHERE is_active AND stock_quantity >= 2 ORDER BY id LIMIT 1;
 SELECT id INTO p2 FROM products WHERE id > p1 AND is_active ORDER BY id LIMIT 1;
 IF u IS NULL OR p1 IS NULL OR p2 IS NULL THEN RAISE EXCEPTION 'Нет тестовых данных'; END IF;
 SELECT stock_quantity, price INTO s_before, price1 FROM products WHERE id = p1;
 SELECT count(*) INTO n_before FROM orders;
 -- Сначала доступный товар, затем гарантированно недостаточный остаток.
 BEGIN
   PERFORM place_order(u, jsonb_build_array(jsonb_build_object('product_id',p1,'quantity',1),
              jsonb_build_object('product_id',p2,'quantity',2147483647)));
   RAISE EXCEPTION 'Ожидалась ошибка недостатка остатка';
 EXCEPTION WHEN raise_exception THEN
   IF SQLERRM = 'Ожидалась ошибка недостатка остатка' THEN RAISE; END IF;
 END;
 IF (SELECT count(*) FROM orders) <> n_before OR
    (SELECT stock_quantity FROM products WHERE id = p1) <> s_before THEN
   RAISE EXCEPTION 'Частичные изменения не отменены';
 END IF;
 ord1 := place_order(u, jsonb_build_array(jsonb_build_object('product_id',p1,'quantity',2)));
 IF (SELECT stock_quantity FROM products WHERE id = p1) <> s_before - 2 OR
    (SELECT total_amount FROM orders WHERE id = ord1) <> 2 * price1 THEN
   RAISE EXCEPTION 'Ошибка оформления заказа или суммы';
 END IF;
 INSERT INTO orders(user_id) VALUES (u) RETURNING id INTO ord2;
 UPDATE order_items SET quantity = 1 WHERE order_id = ord1 AND product_id = p1;
 IF (SELECT total_amount FROM orders WHERE id = ord1) <> price1 THEN RAISE EXCEPTION 'Ошибка UPDATE'; END IF;
 UPDATE order_items SET order_id = ord2 WHERE order_id = ord1 AND product_id = p1;
 IF (SELECT total_amount FROM orders WHERE id = ord1) <> 0 OR
    (SELECT total_amount FROM orders WHERE id = ord2) <> price1 THEN RAISE EXCEPTION 'Ошибка переноса'; END IF;
 DELETE FROM order_items WHERE order_id = ord2 AND product_id = p1;
 IF (SELECT total_amount FROM orders WHERE id = ord2) <> 0 THEN RAISE EXCEPTION 'Ошибка DELETE'; END IF;
 SELECT count(*) INTO audit_before FROM product_price_audit;
 UPDATE products SET price = price WHERE id = p1;
 IF (SELECT count(*) FROM product_price_audit) <> audit_before THEN RAISE EXCEPTION 'Лишняя запись аудита'; END IF;
 UPDATE products SET price = price + 1 WHERE id = p1;
 IF NOT EXISTS (SELECT 1 FROM product_price_audit WHERE product_id = p1 AND old_price = price1 AND new_price = price1 + 1) THEN
    RAISE EXCEPTION 'Ошибка аудита'; END IF;
 SELECT seller_revenue((SELECT min(id) FROM sellers), '2026-01-01+00', '2026-01-02+00') INTO v;
 IF v IS NULL OR v < 0 THEN RAISE EXCEPTION 'Ошибка расчёта выручки'; END IF;
 RAISE NOTICE 'Все проверки пройдены';
END $$;
ROLLBACK;
