SELECT
  id AS product_id,
  name AS product_name,
  category,
  brand,
  department,
  ROUND(cost, 2) AS cost,
  ROUND(retail_price, 2) AS retail_price
FROM `bigquery-public-data.thelook_ecommerce.products`
ORDER BY id;