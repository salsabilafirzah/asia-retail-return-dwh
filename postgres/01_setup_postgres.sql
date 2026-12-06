DROP TABLE IF EXISTS products_update;
DROP TABLE IF EXISTS products_target;

-- tabel utama: data produk yang tersimpan di gudang data
CREATE TABLE products_target (
  product_id    BIGINT PRIMARY KEY,
  product_name  TEXT,
  category      TEXT,
  brand         TEXT,
  department    TEXT,
  cost          NUMERIC(12,2),
  retail_price  NUMERIC(12,2),
  updated_at    TIMESTAMP DEFAULT (now() AT TIME ZONE 'UTC')
);

-- tabel staging: menampung data perubahan yang baru datang
CREATE TABLE products_update (LIKE products_target INCLUDING DEFAULTS);