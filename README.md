# Asia Retail Return Data Warehouse

Proyek Data Warehouse end-to-end untuk menganalisis performa penjualan, tingkat pengembalian barang (return), serta memprediksi risiko retur produk di pasar Asia (`China`, `Japan`, `South Korea`). Pipeline dibangun mulai dari simulasi Change Data Capture (CDC) di PostgreSQL, pengolahan data berjenjang menggunakan arsitektur Medallion (`Bronze`, `Silver`, `Gold`) di Google BigQuery, optimasi query, pengamanan data PII, analisis OLAP, pemodelan machine learning menggunakan BigQuery ML (BQML), hingga visualisasi dashboard interaktif di Looker Studio.

---

## Tautan Dashboard

- **Looker Studio Dashboard:** https://datastudio.google.com/reporting/d9ec405d-4fcf-4130-90b8-2c7c85160408
- **Repository GitHub:** https://github.com/salsabilafirzah/asia-retail-return-dwh

---

## Arsitektur Pipeline

```text
[BigQuery Public Data: thelook_ecommerce]     [PostgreSQL: CDC Simulation]
   - users, orders, order_items                 - products_target
   - products (ekspor awal)                     - products_update (MERGE / CDC)
                    \                                  /
                     v                                v
                  +--------------------------------------+
                  |      BigQuery - Bronze Layer         |
                  |  Raw data: users, orders,            |
                  |  order_items, products               |
                  +--------------------------------------+
                                     |
                                     v
                  +--------------------------------------+
                  |      BigQuery - Silver Layer         |
                  |  - Pembersihan & filter null         |
                  |  - Filter pasar Asia (CN, JP, KR)    |
                  |  - Deduplikasi produk (ROW_NUMBER)   |
                  |  - Optimasi Partition & Cluster      |
                  +--------------------------------------+
                                     |
             +-----------------------+-----------------------+
             |                       |                       |
             v                       v                       v
  +--------------------+  +--------------------+  +--------------------+
  |  Gold Layer        |  |  Keamanan (View)   |  |  BigQuery ML       |
  |  - dim_produk      |  |  - akses_terbatas  |  |  - fitur_return    |
  |  - dim_pelanggan   |  |    .v_pelanggan_   |  |  - model_return    |
  |  - dim_waktu       |  |    masked          |  |    (LOGISTIC_REG)  |
  |  - fakta_penjualan |  +--------------------+  |  - evaluasi_model  |
  |  - penjualan_harian|                          |  - hasil_prediksi  |
  |  - Query OLAP      |                          +--------------------+
  +--------------------+                                     |
             \                                              /
              +----------------------+---------------------+
                                     |
                                     v
                  +--------------------------------------+
                  |      Looker Studio Dashboard         |
                  |  1. Ringkasan Return                 |
                  |  2. Prediksi Risiko Return           |
                  +--------------------------------------+
```

---

## Struktur Direktori

```text
asia-retail-return-dwh/
├── README.md
├── data/
│   ├── products_awal.csv              # Data awal produk dari BigQuery public dataset
│   └── products_merged.csv            # Data produk setelah proses CDC MERGE di PostgreSQL
├── postgres/
│   ├── 01_setup_postgres.sql          # Pembuatan tabel products_target dan products_update
│   └── 02_cdc_merge.sql               # Simulasi perubahan data (update & insert) dan MERGE
└── bigquery/
    ├── 00_ambil_data_produk.sql       # Ekstraksi tabel produk awal dari thelook_ecommerce
    ├── 01_bronze.sql                  # Ingest raw tables ke dataset bronze & validasi produk
    ├── 02_silver.sql                  # Cleaning, filtering pasar Asia, dan deduplikasi
    ├── 03_optimasi.sql                # Uji banding tabel biasa vs partitioned + clustered
    ├── 04_gold.sql                    # Pembuatan Star Schema dan tabel mart penjualan_harian
    ├── 05_keamanan.sql                # View masking data sensitif pelanggan (PII)
    ├── 06_olap.sql                    # Query analitik OLAP (ROLLUP, RANK, running total)
    └── 07_bqml.sql                    # Feature engineering, training, evaluasi, dan prediksi BQML
```

---

## Sumber Data

Proyek ini menggunakan dataset publik Google BigQuery `bigquery-public-data.thelook_ecommerce` yang terdiri dari entitas:
- `users` (data pelanggan)
- `orders` (header pesanan)
- `order_items` (detail item pesanan beserta status transaksi)
- `products` (katalog produk awal yang diekspor ke `data/products_awal.csv`, kemudian diproses di PostgreSQL dan dimuat kembali sebagai `dwh-uas.bronze.products` dari `data/products_merged.csv`)

---

## Rincian Tahapan dan Skrip

### 1. Simulasi CDC di PostgreSQL (`postgres/`)

- **`01_setup_postgres.sql`**
  Membuat dua tabel: `products_target` sebagai tabel master produk di gudang data dan `products_update` sebagai tabel staging untuk menampung perubahan data masuk.
- **`02_cdc_merge.sql`**
  Mensimulasikan perubahan data produk dan menyinkronkannya ke `products_target`:
  - Mengubah harga (`retail_price`) 5 produk pertama naik 10% dan produk ke-6 turun 20%.
  - Menambahkan 2 produk baru (`product_id` `900000001` - `Kemeja Batik Tulis Pria` dan `900000002` - `Kebaya Modern Wanita`).
  - Menjalankan `MERGE INTO products_target` dengan kondisi `IS DISTINCT FROM` untuk melakukan `UPDATE` pada baris yang berubah dan `INSERT` pada produk baru.

### 2. Ekstraksi dan Bronze Layer (`bigquery/00_ambil_data_produk.sql`, `01_bronze.sql`)

- **`00_ambil_data_produk.sql`**: Mengambil daftar produk awal dari `bigquery-public-data.thelook_ecommerce.products`.
- **`01_bronze.sql`**: Menyalin tabel mentah `users`, `orders`, dan `order_items` ke dataset `dwh-uas.bronze`, lalu membandingkan `dwh-uas.bronze.products` terhadap data sumber untuk memastikan data produk baru dan perubahan harga dari PostgreSQL sudah masuk.

### 3. Silver Layer (`bigquery/02_silver.sql`)

Melakukan standardisasi dan penyaringan data ke dataset `dwh-uas.silver`:
- **`silver.users`**: Merapikan spasi dan huruf email (`TRIM`, `LOWER`), menghapus baris tanpa `id`/`email`, serta memfilter pelanggan hanya untuk pasar Asia (`country IN ('China', 'Japan', 'South Korea')`).
- **`silver.products`**: Menghapus `product_id` kosong dan melakukan deduplikasi menggunakan `QUALIFY ROW_NUMBER() OVER (PARTITION BY product_id ORDER BY updated_at DESC) = 1`.
- **`silver.orders`** dan **`silver.order_items`**: Melakukan join dengan `silver.users` agar hanya mencakup transaksi pelanggan di wilayah Asia, serta menyaring `sale_price IS NOT NULL` pada `order_items`.

### 4. Optimasi Tabel (`bigquery/03_optimasi.sql`)

Membandingkan performa dan jumlah bytes yang dipindai antara:
- `silver.order_items_biasa` (tanpa partisi dan clustering)
- `silver.order_items_optimasi` dengan konfigurasi `PARTITION BY DATE(created_at)` dan `CLUSTER BY status, product_id` untuk query filter 30 hari terakhir pada status `'Returned'`.

### 5. Gold Layer - Star Schema (`bigquery/04_gold.sql`)

Membentuk model dimensional di dataset `dwh-uas.gold`:
- **Tabel Dimensi:**
  - `gold.dim_produk`: `product_id`, `product_name`, `category`, `brand`, `department`, `retail_price`
  - `gold.dim_pelanggan`: `user_id`, `age`, `gender`, `country`, `city`, `traffic_source`
  - `gold.dim_waktu`: deret tanggal dari tanggal transaksi paling awal hingga terbaru beserta atribut `bulan`, `tahun_bulan`, `kuartal`, dan `tahun`
- **Tabel Fakta:**
  - `gold.fakta_penjualan`: detail item transaksi yang mengecualikan status `'Cancelled'`, dilengkapi flag `is_return` (`1` jika `status = 'Returned'`, `0` jika tidak)
- **Data Mart Agregasi:**
  - `gold.penjualan_harian`: agregasi harian per `tanggal`, `tahun_bulan`, `kuartal`, `tahun`, `kategori`, `department`, dan `negara` yang menghitung `jumlah_order`, `jumlah_item`, `jumlah_return`, dan `pendapatan` (total `sale_price` untuk item yang tidak di-return).

### 6. Keamanan Data dan Masking PII (`bigquery/05_keamanan.sql`)

Membuat view `dwh-uas.akses_terbatas.v_pelanggan_masked` dari `silver.users` untuk membatasi akses informasi pribadi (PII):
- Nama depan dan nama belakang disamarkan menjadi huruf pertama diikuti tanda bintang (`CONCAT(LEFT(..., 1), '****')`).
- Alamat email disamarkan menggunakan `REGEXP_REPLACE(email, r'^[^@]+', '*****')`.
- Usia dikonversi menjadi kategori rentang (`<20`, `20-34`, `35-49`, `50+`).

### 7. Analisis OLAP (`bigquery/06_olap.sql`)

Berisi tiga query analisis multidimensional pada `dwh-uas.gold.penjualan_harian`:
1. **`ROLLUP(negara, kategori)`**: Menampilkan subtotal pendapatan per kategori, per negara, hingga total keseluruhan Asia.
2. **`RANK() OVER (PARTITION BY negara ...)`**: Mengambil 3 kategori dengan persentase return tertinggi di masing-masing negara (dengan ambang minimal `SUM(jumlah_item) >= 30`).
3. **Window Function Kumulatif (`SUM(...) OVER (ORDER BY tahun_bulan)`)**: Menghitung pendapatan bulanan sekaligus akumulasi pendapatan dari waktu ke waktu.

### 8. Prediksi Risiko Return dengan BigQuery ML (`bigquery/07_bqml.sql`)

- **`gold.fitur_return`**: Menggabungkan data item pesanan, produk, dan pelanggan untuk menyiapkan fitur (`category`, `department`, `brand`, `retail_price`, `age`, `gender`, `country`, `traffic_source`, `bulan_beli`) dan target `label_return` (mengecualikan status `'Cancelled'`).
- **`gold.model_return`**: Model klasifikasi biner menggunakan `LOGISTIC_REG` (`auto_class_weights = TRUE`) yang dilatih pada transaksi berstatus `'Complete'` dan `'Returned'`.
- **`gold.evaluasi_model`**: Menyimpan hasil evaluasi model dari `ML.EVALUATE` (`precision_`, `recall_`, `accuracy_`, `f1_score_`, `roc_auc_`).
- **`gold.hasil_prediksi`**: Menjalankan `ML.PREDICT` pada pesanan aktif (`status IN ('Processing', 'Shipped')`), mengekstrak `probabilitas_return`, dan mengelompokkan tingkat risiko (`Tinggi`, `Sedang`, `Rendah`) menggunakan `NTILE(3) OVER (ORDER BY probabilitas_return DESC)`.

---

## Ringkasan Dashboard Looker Studio

Dashboard dibagi menjadi dua halaman utama:

1. **Ringkasan Return** (sumber data: `dwh-uas.gold.penjualan_harian`)
   - Kartu KPI utama: total pendapatan, jumlah order, dan jumlah return.
   - Filter interaktif berdasarkan negara (`China`, `Japan`, `South Korea`).
   - Grafik tren pendapatan harian dan grafik jumlah return per kategori.
   - Tabel rincian penjualan dan return per negara dan kategori.

2. **Prediksi Risiko Return** (sumber data: `dwh-uas.gold.evaluasi_model` dan `dwh-uas.gold.hasil_prediksi`)
   - Kartu KPI performa model (`accuracy_`, `roc_auc_`) dan total barang yang diprediksi.
   - Grafik jumlah barang yang diprediksi per negara dan rata-rata risiko return per kategori.
   - Tabel daftar barang berisiko return lengkap dengan kategori, brand, tingkat risiko (`Tinggi`, `Sedang`, `Rendah`), dan probabilitas return.

---

## Cara Menjalankan Ulang Pipeline

1. **PostgreSQL:**
   - Impor `data/products_awal.csv` ke tabel `products_target` setelah menjalankan `postgres/01_setup_postgres.sql`.
   - Jalankan `postgres/02_cdc_merge.sql` untuk mensimulasikan perubahan data dan ekspor hasilnya ke CSV (`data/products_merged.csv`).
2. **Google BigQuery:**
   - Buat project `dwh-uas` beserta dataset `bronze`, `silver`, `gold`, dan `akses_terbatas` (region `US`).
   - Unggah `data/products_merged.csv` ke tabel `dwh-uas.bronze.products`.
   - Jalankan skrip pada folder `bigquery/` secara berurutan dari `01_bronze.sql` hingga `07_bqml.sql`.
3. **Looker Studio:**
   - Hubungkan sumber data BigQuery ke tabel `dwh-uas.gold.penjualan_harian`, `dwh-uas.gold.evaluasi_model`, dan `dwh-uas.gold.hasil_prediksi`.
