CREATE OR REPLACE TABLE `dwh-uas.gold.fitur_return` AS
SELECT oi.order_item_id,
       oi.status,
       p.category, p.department, p.brand, p.retail_price,
       u.age, u.gender, u.country, u.traffic_source,
       CAST(EXTRACT(MONTH FROM oi.created_at) AS STRING) AS bulan_beli,
       IF(oi.status = 'Returned', 1, 0) AS label_return
FROM `dwh-uas.silver.order_items` oi
JOIN `dwh-uas.silver.products` p ON p.product_id = oi.product_id
JOIN `dwh-uas.silver.users`    u ON u.user_id    = oi.user_id
WHERE oi.status != 'Cancelled';

SELECT label_return, COUNT(*) AS jumlah
FROM `dwh-uas.gold.fitur_return`
WHERE status IN ('Complete', 'Returned')
GROUP BY label_return;

CREATE OR REPLACE MODEL `dwh-uas.gold.model_return`
OPTIONS (model_type = 'LOGISTIC_REG',
         input_label_cols = ['label_return'],
         auto_class_weights = TRUE) AS
SELECT category, department, brand, retail_price,
       age, gender, country, traffic_source, bulan_beli,
       label_return
FROM `dwh-uas.gold.fitur_return`
WHERE status IN ('Complete', 'Returned');

CREATE OR REPLACE TABLE `dwh-uas.gold.evaluasi_model` AS
SELECT ROUND(precision, 4) AS precision_,
       ROUND(recall, 4)    AS recall_,
       ROUND(accuracy, 4)  AS accuracy_,
       ROUND(f1_score, 4)  AS f1_score_,
       ROUND(roc_auc, 4)   AS roc_auc_
FROM ML.EVALUATE(MODEL `dwh-uas.gold.model_return`);

SELECT * FROM `dwh-uas.gold.evaluasi_model`;

CREATE OR REPLACE TABLE `dwh-uas.gold.hasil_prediksi` AS
SELECT *,
       CASE NTILE(3) OVER (ORDER BY probabilitas_return DESC)
         WHEN 1 THEN 'Tinggi'
         WHEN 2 THEN 'Sedang'
         ELSE 'Rendah'
       END AS risiko_return
FROM (
  SELECT order_item_id, status, category AS kategori, department, brand,
         retail_price, country AS negara,
         predicted_label_return AS prediksi_return,
         ROUND((SELECT p.prob FROM UNNEST(predicted_label_return_probs) p
                WHERE p.label = 1), 4) AS probabilitas_return
  FROM ML.PREDICT(
    MODEL `dwh-uas.gold.model_return`,
    (SELECT * FROM `dwh-uas.gold.fitur_return`
     WHERE status IN ('Processing', 'Shipped')))
);

SELECT kategori, COUNT(*) AS jumlah_item,
       ROUND(AVG(probabilitas_return), 3) AS rata2_risiko
FROM `dwh-uas.gold.hasil_prediksi`
GROUP BY kategori
ORDER BY rata2_risiko DESC
LIMIT 10;