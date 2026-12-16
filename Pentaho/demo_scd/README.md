# Demo perubahan nama bandara

Demo ini memakai dua transformasi mandiri dari [panduan Airline BI](https://github.com/SyahrulBhudiF/airline-bi/blob/47a4b1539f8d16cf3bb22bece32134ed6c533a48/airline-bi/README.md). Job kelompok tetap memakai [transformasi bersama](../transformations/) yang mencakup pembersihan dan validasi tambahan.

## Persiapan

Gunakan **salinan database** hasil pemuatan awal per 1 Januari 2022. Skrip demo mengubah data sumber pada skema `oltp`. Pastikan koneksi `OLTP` dan `DW` di Spoon mengarah ke salinan yang sama.

Isi `AIRLINE_PG_HOST`, `AIRLINE_PG_PORT`, `AIRLINE_PG_DATABASE`, `AIRLINE_PG_USER`, dan `AIRLINE_PG_PASSWORD` di `kettle.properties` lokal. Buka ulang Spoon untuk membaca konfigurasi. Simpan kredensial di komputer masing-masing.

## Langkah demo

1. Jalankan kueri 1 di [Cek histori bandara.sql](Cek%20histori%20bandara.sql) untuk mencatat kondisi awal.
2. Jalankan [scd_demo.sql](scd_demo.sql) pada salinan database. Skrip mengubah nama empat bandara Indonesia dan nama negara berkode TR.
3. Di Spoon, jalankan [06_close_airport_versions.ktr](06_close_airport_versions.ktr) dengan `SCD_AS_OF_DATE=2022-07-01`. Versi lama CGK, DPS, JOG, dan SUB berakhir pada 30 Juni 2022.
4. Setelah 06 selesai, jalankan [07_insert_airport_versions.ktr](07_insert_airport_versions.ktr) dengan tanggal yang sama. Periksa delapan baris riwayat dengan kueri 2. Kueri 3 harus mengembalikan nol baris karena setiap bandara memiliki tepat satu versi aktif.
5. Ulangi 06 dan 07 dengan tanggal dan sumber yang sama. Bandingkan hasil kueri 1 dengan tabel di bawah.
6. Setelah tim memuat ulang `fact_flight` melalui 08, jalankan kueri 4. Hasil yang diharapkan adalah nol transaksi di luar masa berlaku versi bandara. Kueri 5 memeriksa SCD Tipe 1 setelah 02 memperbarui nama negara TR menjadi Türkiye dengan kunci yang sama.

| Tahap | Total versi | Aktif | Ditutup |
|---|---:|---:|---:|
| Awal | 9.107 | 9.107 | 0 |
| Setelah 06 | 9.107 | 9.103 | 4 |
| Setelah 07 | 9.111 | 9.107 | 4 |
| Setelah 06 dan 07 diulang | 9.111 | 9.107 | 4 |

Dalam uji pada salinan database PostgreSQL 18, 19 transaksi masih mengacu ke versi lama setelah langkah 07. Setelah transformasi 08 dari panduan memuat ulang tabel fakta, seluruh 98.619 transaksi cocok dengan masa berlaku versi bandaranya.

Contohnya, Juanda (SUB) tetap memiliki `airport_id` 3678. Transaksi sampai 30 Juni memakai nama *Juanda International Airport*. Mulai 1 Juli, transaksi memakai *Juanda International Airport Surabaya*. Kedua versi memiliki `airport_key` berbeda, tetapi [dashboard](../../PowerBI/Orang%203_Joni.pbix) menghitung keduanya sebagai satu bandara.
