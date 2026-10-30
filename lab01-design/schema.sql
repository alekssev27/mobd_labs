-- Лабораторная работа №1. Итоговая структура БД маркетплейса
-- PostgreSQL. Схема соответствует фактически использованной базе mobd_lab1.
-- ВНИМАНИЕ: скрипт пересоздаёт схему public. Только для пустой учебной БД.
BEGIN;
DROP SCHEMA public CASCADE;
CREATE SCHEMA public;
GRANT ALL ON SCHEMA public TO CURRENT_USER;
SET search_path TO public;

CREATE TABLE users (
 id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
 full_name TEXT NOT NULL,
 email TEXT NOT NULL UNIQUE,
 phone TEXT UNIQUE,
 role TEXT NOT NULL DEFAULT 'buyer' CHECK (role IN ('buyer','seller','admin')),
 created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE TABLE sellers (
 id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
 user_id BIGINT NOT NULL UNIQUE REFERENCES users(id),
 store_name TEXT NOT NULL UNIQUE,
 description TEXT,
 created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE TABLE categories (
 id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
 parent_id BIGINT REFERENCES categories(id),
 name TEXT NOT NULL UNIQUE,
 description TEXT,
 CHECK (parent_id IS NULL OR parent_id <> id)
);
CREATE TABLE products (
 id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
 seller_id BIGINT NOT NULL REFERENCES sellers(id),
 category_id BIGINT NOT NULL REFERENCES categories(id),
 title TEXT NOT NULL,
 description TEXT,
 price NUMERIC NOT NULL CHECK (price > 0),
 stock_quantity INTEGER NOT NULL DEFAULT 0 CHECK (stock_quantity >= 0),
 is_active BOOLEAN NOT NULL DEFAULT TRUE,
 created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE TABLE carts (
 id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
 user_id BIGINT NOT NULL UNIQUE REFERENCES users(id),
 created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE TABLE cart_items (
 cart_id BIGINT NOT NULL REFERENCES carts(id),
 product_id BIGINT NOT NULL REFERENCES products(id),
 quantity INTEGER NOT NULL CHECK (quantity > 0),
 PRIMARY KEY (cart_id, product_id)
);
CREATE TABLE orders (
 id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
 user_id BIGINT NOT NULL REFERENCES users(id),
 status TEXT NOT NULL DEFAULT 'new'
  CHECK (status IN ('new','paid','processing','shipped','delivered')),
 total_amount NUMERIC NOT NULL DEFAULT 0 CHECK (total_amount >= 0),
 created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE TABLE order_items (
 order_id BIGINT NOT NULL REFERENCES orders(id),
 product_id BIGINT NOT NULL REFERENCES products(id),
 quantity INTEGER NOT NULL CHECK (quantity > 0),
 unit_price NUMERIC NOT NULL CHECK (unit_price > 0),
 PRIMARY KEY (order_id, product_id)
);
CREATE TABLE payments (
 id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
 order_id BIGINT NOT NULL UNIQUE REFERENCES orders(id),
 amount NUMERIC NOT NULL CHECK (amount >= 0),
 status TEXT NOT NULL DEFAULT 'pending'
  CHECK (status IN ('pending','paid','failed','refunded')),
 paid_at TIMESTAMPTZ,
 created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
 CHECK (status <> 'paid' OR paid_at IS NOT NULL)
);
CREATE TABLE addresses (
 id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
 user_id BIGINT NOT NULL REFERENCES users(id),
 city TEXT NOT NULL,
 street TEXT NOT NULL,
 house TEXT NOT NULL,
 apartment TEXT,
 postal_code TEXT,
 created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE TABLE deliveries (
 id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
 order_id BIGINT NOT NULL UNIQUE REFERENCES orders(id),
 address_id BIGINT NOT NULL REFERENCES addresses(id),
 delivery_status TEXT NOT NULL DEFAULT 'created'
  CHECK (delivery_status IN ('created','in_transit','delivered','returned')),
 delivery_date TIMESTAMPTZ,
 created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX idx_products_category ON products(category_id);
CREATE INDEX idx_products_seller ON products(seller_id);
CREATE INDEX idx_products_active_price ON products(price) WHERE is_active;
CREATE INDEX idx_orders_user_created ON orders(user_id, created_at DESC);
CREATE INDEX idx_order_items_product ON order_items(product_id);
CREATE INDEX idx_categories_parent ON categories(parent_id);
COMMIT;
