-- Лабораторная №5. PostgreSQL. Выполнять после schema.sql и seed_data.sql.
BEGIN;

CREATE TABLE IF NOT EXISTS product_price_audit (
    id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    product_id bigint NOT NULL REFERENCES products(id),
    old_price numeric NOT NULL,
    new_price numeric NOT NULL,
    changed_at timestamptz NOT NULL DEFAULT clock_timestamp(),
    changed_by name NOT NULL DEFAULT current_user
);

CREATE OR REPLACE FUNCTION audit_product_price() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
    INSERT INTO product_price_audit(product_id, old_price, new_price)
    VALUES (NEW.id, OLD.price, NEW.price);
    RETURN NEW;
END;
$$;
DROP TRIGGER IF EXISTS trg_product_price_audit ON products;
CREATE TRIGGER trg_product_price_audit AFTER UPDATE OF price ON products
FOR EACH ROW WHEN (OLD.price IS DISTINCT FROM NEW.price)
EXECUTE FUNCTION audit_product_price();

-- Сумма заказа поддерживается по изменению суммы позиции, в том числе при
-- переносе позиции в другой заказ. Атомарный UPDATE не теряет параллельные изменения.
CREATE OR REPLACE FUNCTION maintain_order_total() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
    IF TG_OP = 'INSERT' THEN
        UPDATE orders SET total_amount = total_amount + NEW.quantity * NEW.unit_price
        WHERE id = NEW.order_id;
        RETURN NEW;
    ELSIF TG_OP = 'DELETE' THEN
        UPDATE orders SET total_amount = total_amount - OLD.quantity * OLD.unit_price
        WHERE id = OLD.order_id;
        RETURN OLD;
    ELSIF OLD.order_id = NEW.order_id THEN
        UPDATE orders SET total_amount = total_amount - OLD.quantity * OLD.unit_price
            + NEW.quantity * NEW.unit_price WHERE id = NEW.order_id;
    ELSE
        -- Единый порядок блокировок снижает риск взаимных блокировок при переносе.
        PERFORM id FROM orders WHERE id IN (OLD.order_id, NEW.order_id) ORDER BY id FOR UPDATE;
        UPDATE orders SET total_amount = total_amount - OLD.quantity * OLD.unit_price WHERE id = OLD.order_id;
        UPDATE orders SET total_amount = total_amount + NEW.quantity * NEW.unit_price WHERE id = NEW.order_id;
    END IF;
    RETURN NEW;
END;
$$;
DROP TRIGGER IF EXISTS trg_order_items_total ON order_items;
CREATE TRIGGER trg_order_items_total AFTER INSERT OR UPDATE OR DELETE ON order_items
FOR EACH ROW EXECUTE FUNCTION maintain_order_total();

-- p_items: JSON-массив объектов {"product_id": 1, "quantity": 2}.
-- Товары обновляются в порядке id; UPDATE одновременно проверяет и блокирует остаток.
CREATE OR REPLACE FUNCTION place_order(p_user bigint, p_items jsonb) RETURNS bigint
LANGUAGE plpgsql AS $$
DECLARE
    v_order_id bigint;
    v_item record;
    v_price numeric;
BEGIN
    IF p_items IS NULL OR jsonb_typeof(p_items) <> 'array' THEN
        RAISE EXCEPTION 'Позиции должны быть непустым массивом';
    END IF;
    IF jsonb_array_length(p_items) = 0 THEN
        RAISE EXCEPTION 'Позиции должны быть непустым массивом';
    END IF;
    IF EXISTS (SELECT 1 FROM jsonb_to_recordset(p_items) AS x(product_id bigint, quantity integer)
               WHERE product_id IS NULL OR quantity IS NULL OR quantity <= 0) THEN
        RAISE EXCEPTION 'Для каждой позиции нужны product_id и положительное количество';
    END IF;
    IF EXISTS (SELECT 1 FROM jsonb_to_recordset(p_items) AS x(product_id bigint, quantity integer)
               GROUP BY product_id HAVING count(*) > 1) THEN
        RAISE EXCEPTION 'Товар не должен повторяться в одном заказе';
    END IF;
    INSERT INTO orders(user_id) VALUES (p_user) RETURNING id INTO v_order_id;
    FOR v_item IN SELECT * FROM jsonb_to_recordset(p_items) AS x(product_id bigint, quantity integer)
                  ORDER BY product_id LOOP
        UPDATE products SET stock_quantity = stock_quantity - v_item.quantity
        WHERE id = v_item.product_id AND is_active AND stock_quantity >= v_item.quantity
        RETURNING price INTO v_price;
        IF NOT FOUND THEN
            RAISE EXCEPTION 'Товар % отсутствует, неактивен или его недостаточно', v_item.product_id;
        END IF;
        INSERT INTO order_items(order_id, product_id, quantity, unit_price)
        VALUES (v_order_id, v_item.product_id, v_item.quantity, v_price);
    END LOOP;
    RETURN v_order_id;
END;
$$;

-- Выручка по позициям всех заказов, независимо от статуса; полуоткрытый период.
CREATE OR REPLACE FUNCTION seller_revenue(p_seller bigint, p_from timestamptz, p_to timestamptz)
RETURNS numeric LANGUAGE plpgsql STABLE AS $$
DECLARE v_revenue numeric;
BEGIN
    IF p_from IS NULL OR p_to IS NULL OR p_from >= p_to THEN
        RAISE EXCEPTION 'Некорректный период';
    END IF;
    SELECT COALESCE(SUM(oi.quantity * oi.unit_price), 0) INTO v_revenue
    FROM order_items oi JOIN orders o ON o.id = oi.order_id
    JOIN products p ON p.id = oi.product_id
    WHERE p.seller_id = p_seller AND o.created_at >= p_from AND o.created_at < p_to;
    RETURN v_revenue;
END;
$$;
COMMIT;
