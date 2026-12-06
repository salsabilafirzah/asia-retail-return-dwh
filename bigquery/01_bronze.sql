CREATE OR REPLACE TABLE `dwh-uas.bronze.users` AS
SELECT * FROM `bigquery-public-data.thelook_ecommerce.users`;

CREATE OR REPLACE TABLE `dwh-uas.bronze.orders` AS
SELECT * FROM `bigquery-public-data.thelook_ecommerce.orders`;

CREATE OR REPLACE TABLE `dwh-uas.bronze.order_items` AS
SELECT * FROM `bigquery-public-data.thelook_ecommerce.order_items`;

SELECT b.product_id, b.product_name,
       ROUND(p.retail_price, 2) AS harga_lama,
       b.retail_price AS harga_baru
FROM `dwh-uas.bronze.products` b
LEFT JOIN `bigquery-public-data.thelook_ecommerce.products` p ON p.id = b.product_id
WHERE p.id IS NULL
   OR ABS(b.retail_price - ROUND(p.retail_price, 2)) > 0.001
ORDER BY b.product_id;