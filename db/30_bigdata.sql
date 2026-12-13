SELECT setseed(0.5);   -- одинаковые «случайные» данные при каждом пересоздании

-- На время загрузки отключаем тяжёлые триггеры (иначе будет очень долго)
ALTER TABLE orders DISABLE TRIGGER trg_orders_log;
ALTER TABLE order_items DISABLE TRIGGER trg_check_stock;

-- 100 000 заказов
INSERT INTO orders (coffee_shop_id, barista_id, status, created_at)
SELECT 1 + (random() * 9)::int,
       (ARRAY[1,3,4,5,7,8,10])[1 + (random() * 6)::int],
       (ARRAY['new','preparing','completed','cancelled'])[1 + (random() * 3)::int]::order_status,
       now() - interval '2 days' - random() * interval '360 days'
FROM generate_series(1, 100000);

-- По 2 позиции в каждый новый заказ
INSERT INTO order_items (order_id, menu_item_id, quantity, price_at_order)
SELECT o.id, mi.id, 1 + (random() * 2)::int, mi.price
FROM orders o
CROSS JOIN LATERAL (SELECT id, price FROM menu_items ORDER BY random() LIMIT 2) mi
WHERE o.created_at < now() - interval '1 day';

ALTER TABLE orders ENABLE TRIGGER trg_orders_log;
ALTER TABLE order_items ENABLE TRIGGER trg_check_stock;

-- Тестовые данные для полнотекстового поиска
INSERT INTO menu_items (
    name,
    price,
    milk_required_ml,
    coffee_required_g,
    sugar_required_g
)
SELECT
    CASE
        WHEN g % 1000 = 0 THEN 'Капучино №' || g
        WHEN g % 3 = 0 THEN 'Латте №' || g
        WHEN g % 3 = 1 THEN 'Американо №' || g
        ELSE 'Эспрессо №' || g
    END,
    200 + g % 300,
    100,
    18,
    5
FROM generate_series(1, 10000) AS g;

ANALYZE menu_items;