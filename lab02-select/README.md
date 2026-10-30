# Лабораторная работа № 2. Базовые SQL-запросы и фильтрация данных

## Цель работы
Наполнить базу маркетплейса тестовыми данными и освоить базовые средства SQL в PostgreSQL: выборку, фильтрацию, сортировку и постраничный вывод.

## Среда и структура базы
PostgreSQL, DBeaver, учебная база mobd_lab1. Используется 11 таблиц: users, sellers, categories, products, carts, cart_items, orders, order_items, payments, addresses, deliveries. Идентификаторы id генерируются identity-столбцами. cart_items и order_items имеют составные первичные ключи.

## Наполнение тестовыми данными
Для массового создания записей применена функция generate_series() в конструкциях INSERT ... SELECT. Порядок вставки учитывает внешние ключи: пользователи и продавцы, категории, адреса и корзины, товары, позиции корзин, заказы, позиции заказов, платежи и доставки.

Скрипт выполнил 16 SQL-команд и затронул 7 174 строки. По результатам проверки: 41 пользователь (включая ранее созданного Test User), 10 продавцов, 10 категорий, 1 000 товаров, 30 корзин и 60 позиций корзин. Скрипт также создаёт 1 000 заказов, 1 994 строки заказов, платежи и доставки. seed_data.sql предназначен для первоначального наполнения и не должен запускаться повторно без подготовки данных.

## Выполненные запросы

### 1. DISTINCT и псевдонимы
    SELECT DISTINCT
        category_id AS "ID категории",
        title AS "Название товара"
    FROM products
    ORDER BY category_id, title;

DISTINCT устраняет повторяющиеся комбинации значений выбранных столбцов; AS задаёт понятные заголовки.

### 2. Фильтрация AND, OR и скобки
    SELECT id, title, price, stock_quantity, is_active
    FROM products
    WHERE (price BETWEEN 1000 AND 15000)
      AND (is_active = TRUE OR stock_quantity > 50)
    ORDER BY price ASC;

Выбираются товары в заданном диапазоне цены, если они активны или их остаток больше 50.

### 3. IN
    SELECT id, title, category_id
    FROM products
    WHERE category_id IN (1, 2, 3)
    ORDER BY category_id;

### 4. ILIKE
    SELECT id, title
    FROM products
    WHERE title ILIKE '%10%'
    ORDER BY title;

% обозначает любую последовательность символов; ILIKE не учитывает регистр.

### 5. IS NULL
    SELECT id, full_name, email
    FROM users
    WHERE phone IS NULL;

Запрос находит пользователей без указанного номера телефона.

### 6. Сортировка по двум полям
    SELECT id, title, category_id, price
    FROM products
    ORDER BY category_id ASC, price DESC;

### 7. Пагинация
    -- Страница 1
    SELECT id, title, price FROM products ORDER BY id LIMIT 10 OFFSET 0;

    -- Страница 2
    SELECT id, title, price FROM products ORDER BY id LIMIT 10 OFFSET 10;

## Контрольные вопросы

1. **Секции SELECT и логический порядок.** Основные секции: SELECT, FROM, WHERE, GROUP BY, HAVING, ORDER BY, LIMIT, OFFSET. Логический порядок: FROM/JOIN → WHERE → GROUP BY → HAVING → SELECT → DISTINCT → ORDER BY → LIMIT/OFFSET.
2. **Почему не SELECT *?** Возвращает ненужные столбцы, увеличивает объём данных и связывает запрос с текущей структурой таблицы. Явный список столбцов понятнее и устойчивее.
3. **WHERE.** Фильтрует строки до группировки. AND требует истинности обоих условий, OR — хотя бы одного; скобки задают группировку.
4. **BETWEEN и IN.** x BETWEEN a AND b эквивалентно x >= a AND x <= b (границы включены); x IN (a,b,c) эквивалентно x=a OR x=b OR x=c.
5. **LIKE.** % — ноль или более символов, _ — ровно один символ. ILIKE в PostgreSQL не учитывает регистр.
6. **Трёхзначная логика и NULL.** SQL использует TRUE, FALSE и UNKNOWN. Сравнение = NULL даёт UNKNOWN; нужны IS NULL и IS NOT NULL.
7. **ORDER BY.** Сортирует результат. ASC — возрастание, DESC — убывание; положение NULL задают NULLS FIRST или NULLS LAST.
8. **LIMIT/OFFSET.** LIMIT ограничивает число строк, OFFSET пропускает строки. Для страницы P размера N: LIMIT N OFFSET (P-1)*N. Нужен ORDER BY.
9. **DISTINCT.** Удаляет дубликаты строк результата; при нескольких столбцах проверяется уникальность всей комбинации.
10. **Массовая генерация.** generate_series() создаёт последовательность, которую можно использовать в INSERT ... SELECT, вместе с выражениями для формирования тестовых значений.

## Вывод
В ходе работы база маркетплейса была наполнена тестовыми данными. Освоены DISTINCT, псевдонимы, фильтрация AND/OR, BETWEEN, IN, ILIKE, IS NULL, сортировка по нескольким полям и пагинация с LIMIT/OFFSET. Результаты запросов подтверждены снимками DBeaver в итоговом отчёте.
