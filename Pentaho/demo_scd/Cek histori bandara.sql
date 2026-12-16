-- Jalankan di Query Tool database demo setelah setiap tahap Pentaho.
-- 1. Berapa bandara fisik, baris versi, dan versi aktif?
SELECT COUNT(DISTINCT airport_id) AS jumlah_bandara,
       COUNT(*) AS jumlah_versi,
       COUNT(*) FILTER (WHERE is_current) AS versi_aktif
FROM dw.dim_airport;

-- 2. Riwayat bandara yang namanya berubah dalam demo.
SELECT airport_id, airport_key, iata_code, airport_name,
       version, valid_from, valid_to, is_current
FROM dw.dim_airport
WHERE airport_id IN (
    SELECT airport_id FROM dw.dim_airport
    WHERE country_code = 'ID' AND version > 1
)
ORDER BY airport_id, version;

-- 3. Setelah 07 selesai, setiap bandara sumber harus punya tepat satu versi aktif.
SELECT s.airport_id, COUNT(d.airport_key) FILTER (WHERE d.is_current) AS versi_aktif
FROM oltp.airports s
LEFT JOIN dw.dim_airport d USING (airport_id)
GROUP BY s.airport_id
HAVING COUNT(d.airport_key) FILTER (WHERE d.is_current) <> 1;

-- 4. Setelah fakta dimuat kembali, tanggal transaksi harus cocok dengan versi bandara.
SELECT COUNT(*) AS transaksi_di_luar_masa_versi
FROM dw.fact_flight f
JOIN dw.dim_airport a ON a.airport_key = f.airport_key
JOIN dw.dim_date d ON d.date_key = f.flight_date_key
WHERE d.full_date NOT BETWEEN a.valid_from AND a.valid_to;

-- 5. SCD tipe 1. Sesudah transformasi 02, kode TR tetap satu baris.
SELECT country_key, country_code, country_name
FROM dw.dim_country
WHERE country_code = 'TR';
