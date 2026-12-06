CREATE OR REPLACE TABLE `dwh-uas.silver.order_items_biasa` AS
SELECT * FROM `bigquery-public-data.thelook_ecommerce.order_items`;

CREATE OR REPLACE TABLE `dwh-uas.silver.order_items_optimasi`
PARTITION BY DATE(created_at)
CLUSTER BY status, product_id
AS SELECT * FROM `bigquery-public-data.thelook_ecommerce.order_items`;

SELECT status, COUNT(*) AS jumlah_item
FROM `dwh-uas.silver.order_items_biasa`
WHERE DATE(created_at) >= DATE_SUB(CURRENT_DATE(), INTERVAL 30 DAY)
  AND status = 'Returned'
GROUP BY status;

SELECT status, COUNT(*) AS jumlah_item
FROM `dwh-uas.silver.order_items_optimasi`
WHERE DATE(created_at) >= DATE_SUB(CURRENT_DATE(), INTERVAL 30 DAY)
  AND status = 'Returned'
GROUP BY status;