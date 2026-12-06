-- BAGIAN 1
SELECT COUNT(*) AS total_sebelum FROM products_target;

-- BAGIAN 2
TRUNCATE products_update;

INSERT INTO products_update
SELECT product_id, product_name, category, brand, department, cost,
       ROUND(retail_price * 1.10, 2), now() AT TIME ZONE 'UTC'
FROM products_target ORDER BY product_id LIMIT 5;

INSERT INTO products_update
SELECT product_id, product_name, category, brand, department, cost,
       ROUND(retail_price * 0.80, 2), now() AT TIME ZONE 'UTC'
FROM products_target ORDER BY product_id OFFSET 5 LIMIT 1;

INSERT INTO products_update
  (product_id, product_name, category, brand, department, cost, retail_price, updated_at)
VALUES
  (900000001, 'Kemeja Batik Tulis Pria', 'Tops & Tees', 'Batik Nusantara', 'Men',
   150.00, 320.00, now() AT TIME ZONE 'UTC'),
  (900000002, 'Kebaya Modern Wanita', 'Dresses', 'Kebaya Indah', 'Women',
   200.00, 450.00, now() AT TIME ZONE 'UTC');

SELECT s.product_id, s.product_name,
       t.retail_price AS harga_lama, s.retail_price AS harga_baru
FROM products_update s
LEFT JOIN products_target t ON t.product_id = s.product_id
ORDER BY s.product_id;

-- BAGIAN 3
MERGE INTO products_target AS t
USING products_update AS s
   ON t.product_id = s.product_id
WHEN MATCHED AND (
       t.retail_price IS DISTINCT FROM s.retail_price
    OR t.cost         IS DISTINCT FROM s.cost
    OR t.product_name IS DISTINCT FROM s.product_name
    OR t.category     IS DISTINCT FROM s.category
) THEN
  UPDATE SET retail_price = s.retail_price,
             cost         = s.cost,
             product_name = s.product_name,
             category     = s.category,
             updated_at   = now() AT TIME ZONE 'UTC'
WHEN NOT MATCHED THEN
  INSERT (product_id, product_name, category, brand, department,
          cost, retail_price, updated_at)
  VALUES (s.product_id, s.product_name, s.category, s.brand, s.department,
          s.cost, s.retail_price, now() AT TIME ZONE 'UTC');

-- BAGIAN 4
SELECT COUNT(*) AS total_baris, COUNT(DISTINCT product_id) AS produk_unik
FROM products_target;

SELECT t.product_id, t.product_name, t.retail_price, t.updated_at
FROM products_target t
JOIN products_update s ON s.product_id = t.product_id
ORDER BY t.product_id;