CREATE OR REPLACE TABLE `dwh-uas.gold.dim_produk` AS
SELECT product_id, product_name, category, brand, department, retail_price
FROM `dwh-uas.silver.products`;

CREATE OR REPLACE TABLE `dwh-uas.gold.dim_pelanggan` AS
SELECT user_id, age, gender, country, city, traffic_source
FROM `dwh-uas.silver.users`;

CREATE OR REPLACE TABLE `dwh-uas.gold.dim_waktu` AS
SELECT tanggal,
       EXTRACT(MONTH FROM tanggal) AS bulan,
       FORMAT_DATE('%Y-%m', tanggal) AS tahun_bulan,
       EXTRACT(QUARTER FROM tanggal) AS kuartal,
       EXTRACT(YEAR FROM tanggal) AS tahun
FROM UNNEST(GENERATE_DATE_ARRAY(
  (SELECT MIN(DATE(created_at)) FROM `dwh-uas.silver.order_items`),
  (SELECT MAX(DATE(created_at)) FROM `dwh-uas.silver.order_items`)
)) AS tanggal;

CREATE OR REPLACE TABLE `dwh-uas.gold.fakta_penjualan` AS
SELECT order_item_id, order_id, DATE(created_at) AS tanggal, user_id,
       product_id, status, sale_price AS pendapatan,
       IF(status = 'Returned', 1, 0) AS is_return
FROM `dwh-uas.silver.order_items`
WHERE status != 'Cancelled';

CREATE OR REPLACE TABLE `dwh-uas.gold.penjualan_harian` AS
SELECT f.tanggal, w.tahun_bulan, w.kuartal, w.tahun,
       p.category AS kategori, p.department, c.country AS negara,
       COUNT(DISTINCT f.order_id) AS jumlah_order,
       COUNT(*) AS jumlah_item,
       SUM(f.is_return) AS jumlah_return,
       ROUND(SUM(IF(f.is_return = 0, f.pendapatan, 0)), 2) AS pendapatan
FROM `dwh-uas.gold.fakta_penjualan` f
JOIN `dwh-uas.gold.dim_produk`    p ON p.product_id = f.product_id
JOIN `dwh-uas.gold.dim_pelanggan` c ON c.user_id    = f.user_id
JOIN `dwh-uas.gold.dim_waktu`     w ON w.tanggal    = f.tanggal
GROUP BY 1,2,3,4,5,6,7;