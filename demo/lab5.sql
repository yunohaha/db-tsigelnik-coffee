
-- 1. Проверка количества заказов
SELECT COUNT(*) FROM orders;

-- 2. Новые заказы кофейни: до индекса
-- expect: plan seq
BEGIN;

DROP INDEX idx_orders_shop_status_created;
DROP INDEX idx_orders_new_created;

EXPLAIN ANALYZE
SELECT *
FROM orders
WHERE coffee_shop_id = 1
  AND status = 'new'
ORDER BY created_at DESC
LIMIT 20;

ROLLBACK;

-- 3. Новые заказы кофейни: после индекса
-- expect: plan index
EXPLAIN ANALYZE
SELECT *
FROM orders
WHERE coffee_shop_id = 1
  AND status = 'new'
ORDER BY created_at DESC
LIMIT 20;


-- 4. Позиции заказа: до индекса
-- expect: plan seq
BEGIN;

DROP INDEX idx_order_items_order_cover;

ALTER TABLE order_items
DROP CONSTRAINT order_items_order_id_menu_item_id_key;

EXPLAIN ANALYZE
SELECT quantity, price_at_order
FROM order_items
WHERE order_id = 50000;

ROLLBACK;

-- 5. Позиции заказа: после индекса
-- expect: plan only
EXPLAIN ANALYZE
SELECT quantity, price_at_order
FROM order_items
WHERE order_id = 50000;


-- 6. Заказы бариста за период: до индекса
-- expect: plan seq
BEGIN;

DROP INDEX idx_orders_barista_created;
DROP INDEX idx_orders_shop_status_created;

EXPLAIN ANALYZE
SELECT *
FROM orders
WHERE barista_id = 1
  AND created_at >= now() - interval '30 days'
  AND created_at < now() - interval '29 days';

ROLLBACK;

-- 7. Заказы бариста за период: после индекса
-- expect: plan index
EXPLAIN ANALYZE
SELECT *
FROM orders
WHERE barista_id = 1
  AND created_at >= now() - interval '30 days'
  AND created_at < now() - interval '29 days';


-- 8. Случай, когда индекс не помогает
-- expect: plan seq
EXPLAIN ANALYZE
SELECT *
FROM orders
WHERE EXTRACT(MONTH FROM created_at) = 6;


-- 9. Использование частичного индекса
-- expect: plan idx_orders_new_created
EXPLAIN ANALYZE
SELECT *
FROM orders
WHERE status = 'new'
ORDER BY created_at DESC
LIMIT 20;


-- 10. Размеры таблиц и индексов
SELECT
    relname AS table_name,
    pg_size_pretty(pg_table_size(relid)) AS table_size,
    pg_size_pretty(pg_indexes_size(relid)) AS indexes_size,
    pg_size_pretty(pg_total_relation_size(relid)) AS total_size
FROM pg_stat_user_tables
ORDER BY pg_total_relation_size(relid) DESC;


-- 11. Размеры отдельных индексов
SELECT
    tablename,
    indexname,
    pg_size_pretty(
        pg_relation_size(indexname::regclass)
    ) AS index_size
FROM pg_indexes
WHERE schemaname = 'public'
ORDER BY tablename, indexname;

-- 12. Полнотекстовый поиск напитков
-- expect: plan idx_menu_items_search
EXPLAIN ANALYZE
SELECT *
FROM menu_items
WHERE to_tsvector('russian', name)
      @@ plainto_tsquery('russian', 'капучино');

-- 13. Поиск напитков через LIKE
-- expect: plan seq
EXPLAIN ANALYZE
SELECT *
FROM menu_items
WHERE name LIKE '%Капучино%';