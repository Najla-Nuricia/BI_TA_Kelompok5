# Nusantara Air - Business Intelligence

Proyek ini merupakan tugas akhir mata kuliah Business Intelligence yang bertujuan untuk mengolah data penerbangan menjadi informasi yang dapat digunakan untuk memantau kinerja operasional maskapai. Data dari database OLTP diproses melalui ETL, disimpan dalam data warehouse, kemudian ditampilkan dalam dashboard Power BI.

## Nama Kelompok

Achmad Daud Roichan (244107020005)   
Helmi Rizqi Ramadhan (244107020107)    
Joni Yoga Kusuma (254107023003)    
Najla Nuricia Laudy (244107020091)   
Rani Miftahus Sa'adah (244107020057)    

## Teknologi yang digunakan

- PostgreSQL untuk database OLTP dan data warehouse
- Pentaho Data Integration 10 untuk proses ETL
- Microsoft Power BI untuk visualisasi dan analisis data

## Struktur OLTP

![OLTP](screenshot/oltp.png)

## Struktur data warehouse

| Tabel | Keterangan |
|---|---|
| dim_date | Informasi tanggal, hari, minggu, bulan, kuartal, dan tahun |
| dim_country | Informasi negara dan benua |
| dim_pilot | Informasi pilot |
| dim_passenger | Informasi penumpang dan kelompok umur |
| dim_flight_status | Status dan indikator operasional penerbangan |
| dim_airport | Informasi bandara beserta riwayat perubahannya |
| fact_flight | Data penerbangan dan indikator kinerja |
| fact_daily_country_snapshot | Ringkasan penerbangan harian berdasarkan negara |

![OLTP](screenshot/warehouse.png)

## Proses ETL

ETL terdiri dari tiga tahap, yaitu Extract, Transform, dan Load. Pada tahap Extract, data diambil dari database sumber. Pada tahap Transform, data dibersihkan, diperiksa, diolah, dan disaring agar tidak terjadi duplikasi. Pada tahap Load, data dimasukkan ke tabel data warehouse.

Beberapa step Pentaho yang digunakan adalah Table Input untuk membaca data, String Operations untuk merapikan teks, Modified Java Script Value untuk validasi dan perhitungan atribut, Sort Rows untuk mengurutkan data berdasarkan key, Unique Rows untuk membuang duplikat dalam aliran data, serta Insert/Update untuk memasukkan atau memperbarui record. Tidak semua transformation memerlukan step yang sama.

### 00 - Validate Source Data

Transformation ini memeriksa kualitas data sebelum proses loading dimulai. Table Input mencari masalah seperti key kosong, data dengan key yang sama tetapi memiliki isi berbeda, referensi yang tidak valid, serta periode versi bandara yang bertumpuk. Jika ditemukan masalah, step Abort menghentikan proses agar data bermasalah tidak ikut dimuat ke warehouse.

![validate](screenshot/valid.png)

### 01 - Load Dim Date

Data kalender dibuat berdasarkan rentang tanggal penerbangan. String Operations merapikan nama hari dan bulan. Modified Java Script Value memeriksa date key dan menentukan apakah suatu tanggal termasuk akhir pekan. Sort Rows dan Unique Rows mengurutkan serta memastikan setiap date key hanya muncul satu kali. Hasilnya dimuat ke dim_date menggunakan Insert/Update.

![Load Dim Date](screenshot/dim_date.png)

### 02 - Load Dim Country

Data negara dan benua diambil dari tabel countries. Nama negara dan benua dibersihkan menggunakan String Operations. Country code diperiksa, diurutkan, dan digunakan sebagai key untuk menyaring duplikat. Insert/Update memasukkan negara baru atau memperbarui informasi negara yang sudah ada.

![Load Dim Country](screenshot/dim_country.png)

### 03 - Load Dim Pilot

Data pilot diambil dari tabel pilots. Nama pilot dibersihkan dari spasi di awal dan akhir teks. Pilot ID diperiksa, diurutkan, dan digunakan untuk menyaring duplikat. Data kemudian dimuat ke dim_pilot menggunakan Insert/Update.

![Load Dim Pilot](screenshot/dim_pilot.png)

### 04 - Load Dim Passenger

Data penumpang diambil dari tabel passengers. Nama depan, nama belakang, gender, dan kewarganegaraan dibersihkan. Modified Java Script Value memeriksa umur penumpang dan mengelompokkannya ke dalam age band seperti 0-17, 18-25, 26-35, hingga 66+. Data diurutkan dan disaring berdasarkan passenger ID sebelum dimuat menggunakan Insert/Update.

![Load Dim Passenger](screenshot/dim_passenger.png)

### 05 - Load Dim Flight Status

Data status penerbangan diambil dari tabel flight_statuses. Nama status dibersihkan dan kode status diperiksa. Modified Java Script Value menghasilkan indikator is_on_time dan is_delayed berdasarkan kode status. Data disaring berdasarkan status code dan dimuat ke dim_flight_status menggunakan Insert/Update.

![Load Dim Flight Status](screenshot/dim_flight_status.png)

### 06 - Close Airport Versions

Transformation ini merupakan tahap pertama SCD Type 2. Data bandara pada OLTP dibandingkan dengan versi aktif pada dim_airport untuk mendeteksi perubahan nama. Jika ditemukan perubahan, tanggal akhir versi lama ditetapkan menjadi satu hari sebelum tanggal efektif perubahan dan is_current diubah menjadi false. Step Update memperbarui versi lama tanpa menghapus riwayatnya.

![Close Airport Versions](screenshot/old_airport.png)

### 07 - Insert Airport Versions

Transformation ini merupakan tahap kedua SCD Type 2. Data bandara baru atau bandara yang versi lamanya sudah ditutup akan disiapkan sebagai versi aktif. Nama bandara dibersihkan, key dan rentang tanggal diperiksa, lalu data diurutkan dan disaring berdasarkan airport ID dan version. Insert/Update digunakan untuk memuat versi bandara tanpa membuat record dengan kombinasi key yang sama.

![Insert Airport Versions](screenshot/dim_airport.png)

### 08 - Load Fact Flight

Data penerbangan diambil dan dihubungkan dengan tabel dimensi tanggal, bandara, negara, penumpang, pilot, dan status penerbangan. Modified Java Script Value memeriksa key dimensi serta menghasilkan flight_count dan passenger_count. Data diurutkan dan disaring berdasarkan flight ID. Insert/Update memasukkan penerbangan baru atau memperbarui data penerbangan yang sudah ada.

![Load Fact Flight](screenshot/fact_flight.png)

### 09 - Load Fact Daily Country Snapshot

Data penerbangan dikelompokkan berdasarkan tanggal dan negara untuk menghasilkan jumlah penerbangan, penumpang, penerbangan terlaksana, tepat waktu, terlambat, dan dibatalkan. Kombinasi tanggal dan negara tanpa penerbangan tetap dimasukkan dengan jumlah nol. Modified Java Script Value menghitung on-time rate dan cancellation rate serta menangani pembagian dengan nol. Sort Rows dan Unique Rows memastikan kombinasi snapshot date key dan country key tidak berulang sebelum dimuat menggunakan Insert/Update.

![Load Fact Daily Country Snapshot](screenshot/fact_snapshot.png)

### 10 - Load job

![load job](screenshot/job.png)

## Slowly Changing Dimension

### SCD Type 1

SCD Type 1 digunakan ketika perubahan data tidak membutuhkan riwayat. Contohnya adalah koreksi nama negara dari Turki menjadi Türkiye. Nama sebelumnya diganti dengan nama yang baru tanpa membuat versi tambahan pada dim_country.

![SCD](screenshot/scd1.png)

### SCD Type 2

SCD Type 2 digunakan untuk menyimpan riwayat perubahan nama bandara. Versi lama tetap disimpan dengan tanggal akhir berlakunya, sedangkan versi baru dibuat dengan tanggal mulai berlaku dan status aktif. Dengan cara ini, data penerbangan historis tetap dapat dihubungkan dengan versi bandara yang berlaku pada tanggal penerbangan.

![SCD](screenshot/scd2.png)

Pada [demo SCD bandara](Pentaho/demo_scd/README.md), nama CGK, DPS, JOG, dan SUB berubah mulai 1 Juli 2022. Transformasi 06 menutup empat versi lama per 30 Juni. Transformasi 07 menambah empat versi baru. Jumlah bandara tetap 9.107, sedangkan jumlah baris di `dim_airport` naik menjadi 9.111.

## Key Performance Indicator (KPI)

| KPI | Target | Periode |
|---|---|---|
| Total Operated Flights | Minimal 1.000 penerbangan terlaksana | Triwulanan |
| On-Time Performance | Minimal 95% | Bulanan |
| Delay Rate | Di bawah 5% | Bulanan |
| Cancellation Rate | Di bawah 2% | Bulanan |
| Flight Completion Rate | Minimal 98% | Bulanan |
| Passenger Growth | Meningkat 10% dibanding triwulan sebelumnya | Triwulanan |

Dashboard Power BI digunakan untuk memantau KPI tersebut, melihat tren penerbangan, dan membandingkan kinerja berdasarkan waktu serta wilayah. Angka pada tabel merupakan target bisnis, bukan hasil pengujian.

## Pembagian Tugas

| Anggota | ETL | Tugas tambahan |
|---|---|---|
| Nala | `08_load_fact_flight` | Membuat panduan setup yang seragam, menjalankan job secara keseluruhan|
| Daud | `09_load_fact_daily_country_snapshot`, `01_load_dim_date` | - |
| Joni | `06_close_airport_versions`, `07_insert_airport_versions` | Demo SCD dan halaman 2 Power BI (Performa Bandara & Negara) |
| Rani | `02_load_dim_country`, `04_load_dim_passenger` | - |
| Helmi | `03_load_dim_pilot`, `05_load_dim_flight_status` | - |

## Struktur folder ETL

```text
jobs/
  load_warehouse.kjb
transformations/
  00_validate_source_data.ktr
  01_load_dim_date.ktr
  02_load_dim_country.ktr
  03_load_dim_pilot.ktr
  04_load_dim_passenger.ktr
  05_load_dim_flight_status.ktr
  06_close_airport_versions.ktr
  07_insert_airport_versions.ktr
  08_load_fact_flight.ktr
  09_load_fact_daily_country_snapshot.ktr
```

## Visualisasi power BI
### KPI Passenger Growth & Total Operated Flights
![KPI](screenshot/powerBi.png)
Dashboard Nusantara Air digunakan untuk memantau KPI pertumbuhan penumpang (Passenger Growth) dan jumlah penerbangan selama tahun 2022. Jumlah penerbangan relatif stabil dengan total sekitar 66.000 penerbangan, 66.000 penumpang yang diangkut, dan 9.000 bandara aktif. Pertumbuhan penumpang mengalami fluktuasi, dengan penurunan pada kuartal kedua dan keempat serta peningkatan sekitar 3,5% pada kuartal ketiga. Namun, pertumbuhan tersebut masih belum mencapai target KPI sebesar 10%. Dashboard ini juga menyediakan filter kuartal, jenis kelamin, dan benua untuk mendukung analisis yang lebih spesifik.

### Halaman 2 — Performa Bandara & Negara

Buka tab **Performa Bandara & Negara** di [laporan Power BI Orang 3](PowerBI/Orang%203_Joni.pbix). Halaman ini memuat dua grafik, matriks geografi, dan tabel rincian bandara. Filter benua, status, dan tahun berlaku untuk keempat visual.

![Dashboard Performa Bandara dan Negara tahun 2022](screenshot/performa_bandara_negara.png)

Setiap baris mewakili satu catatan penerbangan penumpang. Dari 98.619 catatan tahun 2022, Böblingen Flugfeld di Jerman memiliki jumlah terbanyak di antara bandara asal, yaitu 36. Kolom `airport_label` mengelompokkan riwayat nama berdasarkan `airport_id` agar satu bandara hanya muncul sekali dalam peringkat.

Grafik negara memilih 15 negara dengan catatan terbanyak, lalu mengurutkannya berdasarkan persentase tepat waktu. Kolombia berada di urutan pertama (52,4%). Di Indonesia, 810 dari 1.558 catatan penerbangan yang terlaksana berstatus tepat waktu (52,0%). Tingkat pembatalan memakai seluruh catatan sebagai penyebut, termasuk yang batal.

Untuk menelusuri data, buka **Asia → Afghanistan → Bagram Air Base** pada matriks. Jumlah catatannya berturut-turut 20.028, 372, dan 14.

![Matriks geografi dari benua hingga bandara](screenshot/matriks_geografi.png)

### Halaman 4 — Executive Overview (Ringkasan Operasional Penerbangan)

Pada pengerjaan saya di **Laporan PowerBI 5** di [Link Power BI Orang 5](PowerBI/Orang%205_Helmi.pbix), halaman ini memuat empat kartu indikator utama serta empat visual grafik: grafik garis tren bulanan, grafik donat distribusi status, grafik batang sepuluh negara teratas, dan peta sebaran penerbangan. Filter triwulan (Quarter), jenis kelamin penumpang (gender), dan benua (continent_name) berlaku interaktif untuk seluruh kartu maupun grafik di halaman ini.

Setiap baris data pada tabel fakta merepresentasikan satu catatan penerbangan penumpang sepanjang tahun 2022. Dari total 98.619 catatan yang tercatat, sebanyak 65.677 penerbangan berstatus beroperasi (On Time dan Delayed), sementara sisanya berstatus dibatalkan (Cancelled). Volume operasional bulanan menunjukkan pola fluktuatif dengan puncak tertinggi pada bulan Maret (5.724 penerbangan) dan titik terendah pada bulan Februari (5.069 penerbangan).

Grafik donat merangkum proporsi ketiga status penerbangan dari keseluruhan catatan. Distribusi status terbagi hampir merata antara penerbangan yang dibatalkan (33,40% atau 32.942 catatan), tepat waktu (33,31% atau 32.852 catatan), dan terlambat (33,29% atau 32.825 catatan).

Grafik batang menyaring sepuluh negara dengan volume penerbangan beroperasi terbanyak sekaligus memvisualisasikan sebarannya pada peta global. Amerika Serikat menempati peringkat pertama dengan selisih volume yang sangat dominan (~14.800 penerbangan beroperasi), diikuti oleh Australia (~4.100), Kanada (~3.500), Brasil (~3.000), dan Papua Nugini (~2.800), sementara Indonesia berada pada urutan ketujuh.

![Dashboard Ringkasan Operasional Penerbangan](screenshot/dashboard_ringkasan_operasional_penerbangan.png)