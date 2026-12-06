SELECT IFNULL(negara, '== TOTAL ASIA ==') AS negara,
       IFNULL(kategori, '-- subtotal --') AS kategori,
       ROUND(SUM(pendapatan), 2) AS total_pendapatan
FROM `dwh-uas.gold.penjualan_harian`
GROUP BY ROLLUP(negara, kategori)
ORDER BY negara, kategori;

SELECT * FROM (
  SELECT negara, kategori,
         SUM(jumlah_item) AS total_item,
         SUM(jumlah_return) AS total_return,
         ROUND(SUM(jumlah_return) / SUM(jumlah_item) * 100, 2) AS persen_return,
         RANK() OVER (PARTITION BY negara
                      ORDER BY SUM(jumlah_return) / SUM(jumlah_item) DESC) AS peringkat
  FROM `dwh-uas.gold.penjualan_harian`
  GROUP BY negara, kategori
  HAVING SUM(jumlah_item) >= 30)
WHERE peringkat <= 3
ORDER BY negara, peringkat;

SELECT tahun_bulan,
       ROUND(SUM(pendapatan), 2) AS pendapatan_bulan,
       ROUND(SUM(SUM(pendapatan)) OVER (ORDER BY tahun_bulan), 2) AS kumulatif
FROM `dwh-uas.gold.penjualan_harian`
GROUP BY tahun_bulan
ORDER BY tahun_bulan;