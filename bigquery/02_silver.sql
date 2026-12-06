CREATE OR REPLACE TABLE `dwh-uas.silver.users` AS
SELECT id AS user_id,
       TRIM(first_name) AS first_name,
       TRIM(last_name)  AS last_name,
       LOWER(TRIM(email)) AS email,
       age, gender, country, city, traffic_source, created_at
FROM `dwh-uas.bronze.users`
WHERE id IS NOT NULL
  AND email IS NOT NULL
  AND country IN ('China', 'Japan', 'South Korea');

CREATE OR REPLACE TABLE `dwh-uas.silver.products` AS
SELECT product_id, TRIM(product_name) AS product_name, category, brand,
       department, cost, retail_price, updated_at
FROM `dwh-uas.bronze.products`
WHERE product_id IS NOT NULL
QUALIFY ROW_NUMBER() OVER (PARTITION BY product_id ORDER BY updated_at DESC) = 1;

CREATE OR REPLACE TABLE `dwh-uas.silver.orders` AS
SELECT o.order_id, o.user_id, o.status, o.created_at, o.num_of_item
FROM `dwh-uas.bronze.orders` o
JOIN `dwh-uas.silver.users` u ON u.user_id = o.user_id;

CREATE OR REPLACE TABLE `dwh-uas.silver.order_items` AS
SELECT oi.id AS order_item_id, oi.order_id, oi.user_id, oi.product_id,
       oi.status, oi.created_at, oi.sale_price
FROM `dwh-uas.bronze.order_items` oi
JOIN `dwh-uas.silver.users` u ON u.user_id = oi.user_id
WHERE oi.sale_price IS NOT NULL;

SELECT 'users' AS tabel, COUNT(*) AS jumlah FROM `dwh-uas.silver.users`
UNION ALL SELECT 'products', COUNT(*) FROM `dwh-uas.silver.products`
UNION ALL SELECT 'orders', COUNT(*) FROM `dwh-uas.silver.orders`
UNION ALL SELECT 'order_items', COUNT(*) FROM `dwh-uas.silver.order_items`;