-- Новые заказы кофейни, свежие сверху
CREATE INDEX idx_orders_shop_status_created
ON orders (coffee_shop_id, status, created_at DESC);

-- Заказы бариста за период
CREATE INDEX idx_orders_barista_created
ON orders (barista_id, created_at);

-- Позиции заказа, покрывающий индекс
CREATE INDEX idx_order_items_order_cover
ON order_items (order_id)
INCLUDE (quantity, price_at_order);

-- Индекс на внешнем ключе menu_item_id
CREATE INDEX idx_order_items_menu_item
ON order_items (menu_item_id);

-- Частичный индекс для новых заказов
CREATE INDEX idx_orders_new_created
ON orders (created_at)
WHERE status = 'new';

VACUUM ANALYZE orders;
VACUUM ANALYZE order_items;

-- Полнотекстовый поиск напитков
CREATE INDEX idx_menu_items_search
ON menu_items
USING GIN (to_tsvector('russian', name));

ANALYZE menu_items;