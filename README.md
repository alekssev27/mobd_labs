# МОБД — лабораторные работы по базам данных

Репозиторий содержит материалы лабораторных работ по дисциплине «Модели и основы баз данных». Сквозной учебный пример — база данных маркетплейса на PostgreSQL.

## Структура

- lab01-design/ — структура БД, SQL-схема и ER-диаграмма.
- lab02-select/ — тестовые данные, запросы, README и отчёт по базовым SELECT.
- lab03-joins/ — многотабличные запросы и аналитические представления.
- lab04-window-functions/ — оконные функции и аналитика данных.
- lab05-transactions/ — транзакции, серверные функции и триггеры.
- lab06-jsonb-indexes/ — JSONB, планы запросов и сравнение индексов.

## Итоговая схема лабораторных №1–2

Используется 11 таблиц: users, sellers, categories, products, carts, cart_items, orders, order_items, payments, addresses, deliveries. Остаток товара хранится в products.stock_quantity; отдельных таблиц stock и reviews в актуальной модели нет.

## Требования
- PostgreSQL;
- DBeaver или другой SQL-клиент;
- для командной строки — psql.

## Порядок запуска

Создайте отдельную учебную базу и выполните:

    createdb mobd_lab1
    psql -d mobd_lab1 -v ON_ERROR_STOP=1 -f lab01-design/schema.sql
    psql -d mobd_lab1 -v ON_ERROR_STOP=1 -f lab02-select/seed_data.sql

Запросы лабораторной №2 находятся в lab02-select/queries.sql.

**Внимание:** schema.sql пересоздаёт схему public. seed_data.sql предназначен для первоначального наполнения и не должен запускаться повторно поверх уже загруженных данных без очистки и подготовки базы.

Подробное описание лабораторной №2, SQL-примеры и ответы на контрольные вопросы: [lab02-select/README.md](lab02-select/README.md).
