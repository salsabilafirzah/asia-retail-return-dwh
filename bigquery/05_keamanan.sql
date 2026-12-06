CREATE SCHEMA IF NOT EXISTS `dwh-uas.akses_terbatas` OPTIONS (location = 'US');

CREATE OR REPLACE VIEW `dwh-uas.akses_terbatas.v_pelanggan_masked` AS
SELECT user_id,
       CONCAT(LEFT(first_name, 1), '****') AS nama_depan,
       CONCAT(LEFT(last_name, 1), '****')  AS nama_belakang,
       REGEXP_REPLACE(email, r'^[^@]+', '*****') AS email_masked,
       CASE WHEN age < 20 THEN '<20' WHEN age < 35 THEN '20-34'
            WHEN age < 50 THEN '35-49' ELSE '50+' END AS kelompok_umur,
       gender, country, traffic_source
FROM `dwh-uas.silver.users`;

SELECT user_id, first_name, last_name, email, age
FROM `dwh-uas.silver.users` ORDER BY user_id LIMIT 5;

SELECT * FROM `dwh-uas.akses_terbatas.v_pelanggan_masked`
ORDER BY user_id LIMIT 5;