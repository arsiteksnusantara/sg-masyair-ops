# Panduan Pengguna: Masyair Ops — Simulasi Operator Armuzna

*Edisi Operasional Desktop · Panduan Bertahap bagi Operator & Pemain*

---

## Pengantar

**Masyair Ops: Simulasi Operator Armuzna** adalah simulasi strategi dan manajemen krisis yang menempatkan Anda di balik meja posko komando operasi haji kawasan **Arafah, Muzdalifah, dan Mina (Armuzna)**. Di sini, Anda bertugas mengawal pergerakan rombongan jemaah lintas empat simpul utama (**Hotel Makkah**, **Arafah**, **Muzdalifah**, dan **Mina**) melalui empat koridor transportasi serta satu jalur pintas khusus, sambil menjaga kelancaran ibadah, kesehatan jemaah, dan keseimbangan sumber daya di tengah perubahan waktu, cuaca gurun, serta gangguan lapangan.

### Tujuan Utama Simulasi

Keberhasilan Anda sebagai operator tidak diukur dari kecepatan semata, melainkan dari kemampuan menjaga keseimbangan tiga indeks kualitas operasional hingga fase evaluasi akhir:

* **Ketepatan Ibadah (bobot 45%):** memastikan pelaksanaan rukun dan wajib haji—seperti Wukuf di Arafah, Mabit di Muzdalifah, serta kepulangan tepat waktu—berjalan sah tanpa rombongan yang tertinggal.
* **Keselamatan (bobot 35%):** melindungi kenyamanan dan kesehatan seluruh rombongan, dengan perhatian khusus pada jemaah **Risti (Risiko Tinggi)** agar terhindar dari antrean padat, paparan panas ekstrem, dan keterlambatan penanganan medis.
* **Efisiensi (bobot 20%):** mengelola armada bus, stok **Air**, cadangan **PKO (Pusat Kendali Operasi)**, serta unit pendukung lapangan secara proporsional tanpa pemborosan.

Pada akhir sesi, gabungan ketiga indeks tersebut menghasilkan predikat kinerja **Optimal**, **Sebagian (*Partial*)**, atau **Kritis (*Critical Failure*)**.

### Fitur Utama yang Tersedia

Dalam versi aplikasi saat ini, sejumlah fitur operasional telah terintegrasi untuk menghadirkan suasana posko komando yang utuh:

* **Peta Topologis Interaktif & Atmosfer Dinamis:** menampilkan relief lanskap gurun Tanah Suci, ikon landmark (Ka'bah, masjid, dan Jabal Rahmah), siklus cahaya siang–fajar–senja hingga *dark mode* otomatis pada kanvas peta saat malam Mabit sementara kartu simpul dan armada tetap terang, lengkap dengan indikator suhu serta animasi partikel pasir.
* **Manajemen Tiga Maktab & Prioritas Risti:** pemantauan kondisi **Maktab A**, **Maktab B**, dan **Maktab C** beserta jumlah bus, progres rombongan, stamina, serta fitur sorot/filter khusus jemaah **Risti**.
* **Tiga Skenario Tantangan:** pilihan tingkat kesulitan **Operasi Standar Armuzna**, **Cuaca Ekstrem (Gelombang Panas)**, dan **Krisis Armada & Kepadatan** yang mengubah tekanan kenyamanan operasional.
* **Alat Pantau & Evaluasi *Real-Time*:** **Grafik Tren Kualitas** di bilah kiri, **Popup Info Objek** (Inspektor), **Tumpukan Notifikasi**, serta **Radio Lapangan & Log Kronologi** dengan fitur filter peringatan, lompat cepat ke lokasi, dan ekspor ke berkas `.txt`.
* **Buku Catatan Operasi & Dukungan Dwibahasa:** pencatatan otomatis riwayat sesi, rekor terbaik per skenario, dan lencana pencapaian operator, dilengkapi peralihan bahasa **Indonesia (`ID`) / Inggris (`EN`)**, kontrol audio, dan glosarium.

### Siapa yang Cocok Menggunakan Panduan Ini?

Panduan ini disusun untuk pemain baru yang pertama kali menjalankan **Masyair Ops**, fasilitator atau peserta pelatihan logistik dan manajemen krisis haji, maupun pemain berpengalaman yang ingin menguasai skenario tingkat lanjut beserta strategi pengejaran skor optimal.

### Cara Membaca Panduan Ini

Panduan ini disusun secara bertahap agar Anda bisa langsung mempraktikkan setiap konsep sambil menjalankan simulasi. Jika Anda baru memulai, ikuti **Bab 1** hingga **Bab 3** secara berurutan untuk mengenal tata letak layar dan kendali dasar. **Bab 4** hingga **Bab 6** membahas manajemen gangguan, pilihan skenario, pencatatan rekor, dan strategi menghadapi fase puncak. Bagian **Lampiran** di akhir panduan dapat dijadikan rujukan cepat kapan saja—baik untuk daftar pintasan *keyboard*, istilah ibadah dan operasional, maupun arti warna dan simbol pada peta.

---

## Daftar Isi

* **Pengantar** — Gambaran umum, tujuan simulasi, fitur utama, sasaran pembaca, dan cara menggunakan panduan.
* **Bab 1: Memulai & Mengenal Antarmuka** — Pengenalan lima zona layar utama (Bilah Atas, Panel Kiri Maktab & Grafik Tren Kualitas, Kanvas Peta & Linimasa Fase, Bilah Aksi Bawah, serta Menu Aplikasi).
* **Bab 2: Mekanisme Inti Simulasi Armuzna** — Alur 4 simpul dan 4 koridor, urutan 8 fase operasi, perbedaan rombongan Reguler dan Risti, pengelolaan stok Air dan PKO, serta dinamika waktu dan cuaca.
* **Bab 3: Mengelola Operasi & Sumber Daya Lapangan** — Panduan praktis menggunakan `+1 Bus`, `Murur Risti`, `Pengarah Alur`, `Tim Medis`, `Ambulan`, `Unit Hidrasi`, dan `PKO Darurat`.
* **Bab 4: Pemantauan, Gangguan Lapangan, & Evaluasi Akhir** — Membaca notifikasi dan popup Inspektor, memakai Radio Lapangan & Log Kronologi (termasuk ekspor `.txt`), mengambil keputusan pada dialog insiden, serta memahami layar *Debrief* dan *Rewind* titik krisis.
* **Bab 5: Skenario Tantangan & Buku Catatan Operasi** — Memilih skenario *Standar*, *Cuaca Ekstrem*, atau *Krisis Armada*, memantau rekor terbaik, riwayat sesi, serta membuka lencana pencapaian operator.
* **Bab 6: Tips & Strategi Bermain Efektif** — Taktik mengelola kepadatan puncak Muzdalifah–Mina, gelombang panas, dan keterbatasan armada serta PKO.
* **Lampiran A: Daftar Pintasan Keyboard** — Rangkuman tombol cepat untuk kendali waktu, tampilan panel, skenario, rekor, audio, dan bantuan.
* **Lampiran B: Glosarium Istilah Ibadah & Operasional** — Penjelasan ringkas istilah kunci Armuzna yang digunakan di dalam simulasi.
* **Lampiran C: Referensi Warna, Simbol Peta, & Berkas Data** — Arti 4 tingkat warna status, bentuk token pada peta, dan penjelasan ringkas penyimpanan rekor lokal.

---

## Bab 1: Memulai & Mengenal Antarmuka

Saat aplikasi dijalankan, jendela **Masyair Ops: Simulasi Operator Armuzna** terbuka dalam mode layar penuh (*maximized*) dengan ukuran minimum yang disarankan sebesar **1024 × 640 piksel** agar seluruh panel tetap terbaca lega. Pada tampilan awal sesi standar, simulasi biasanya dimulai dalam kondisi dijeda pada pukul **9 Zulhijjah 19:00** (fase **Muzdalifah - Mina**) sehingga Anda punya waktu untuk membaca situasi lapangan terlebih dahulu sebelum waktu berjalan.

### 1.1 Memulai Sesi Pertama

Ikuti langkah singkat berikut untuk mulai menjalankan simulasi:

1. Periksa kondisi awal di **Bilah Atas** (jam operasi, suhu udara, stok **Air**, dan cadangan **PKO**) serta warna status keempat simpul di peta.
2. Klik kartu **Maktab** di panel kiri atau salah satu simpul di peta (misalnya **Muzdalifah** yang berstatus padat) untuk melihat detailnya dan mengaktifkan daftar tindakan di bilah bawah.
3. Klik tombol **`> Lanjut`** di Bilah Atas—atau tekan tombol **`Space`** pada keyboard—untuk mulai menjalankan waktu simulasi.
4. Pilih kecepatan simulasi **`1x`**, **`2x`**, atau **`4x`** sesuai kebutuhan pemantauan Anda.

### 1.2 Menu Aplikasi (`Application` & `Help`)

Di tepi paling atas jendela terdapat baris menu utama yang menjadi pintu akses untuk mengganti skenario, menyimpan catatan operasi, dan membuka rekor Anda:

| Menu | Item | Fungsi Utama | Pintasan |
| :--- | :--- | :--- | :---: |
| **Application** | **Pilih Skenario...** | Membuka jendela pemilihan tantangan (*Operasi Standar*, *Cuaca Ekstrem*, atau *Krisis Armada*). | `S` |
| **Application** | **Radio & Log Kronologi** | Menampilkan atau menyembunyikan panel log kejadian di bawah peta. | `L` |
| **Application** | **Ekspor Log Kronologi...** | Menyimpan seluruh riwayat kronologi sesi saat ini ke berkas `.txt`. | — |
| **Application** | **Buku Catatan & Rekor...** | Membuka rekor terbaik per skenario, riwayat sesi selesai, dan lencana pencapaian operator. | `B` |
| **Application** | **Exit** | Menutup aplikasi. | — |
| **Help** | **Tutorial ID** | Membuka panduan singkat di dalam aplikasi. | — |
| **Help** | **About Me** | Menampilkan informasi singkat mengenai aplikasi dan pembuatnya. | — |

Judul jendela utama juga akan menampilkan nama skenario aktif di dalam tanda kurung siku apabila Anda memainkan skenario non-standar (selain *Operasi Standar*).

### 1.3 Bilah Atas (Kendali Waktu, Indeks, & Sumber Daya)

Bilah horizontal tepat di bawah menu utama merangkum kondisi paling penting dalam satu pandangan, terbagi menjadi tiga kelompok dari kiri ke kanan:

* **Kelompok Kiri — Waktu & Kontrol Simulasi:** menampilkan tanggal dan jam simulasi (contoh: **`9 Zulhijjah 19:00`**), lencana fase aktif (**`Muzdalifah - Mina`**), tombol **`> Lanjut`** untuk menjeda atau melanjutkan jalannya waktu, serta tiga tombol pengatur kecepatan **`1x`**, **`2x`**, dan **`4x`** (tombol yang aktif disorot biru).
* **Kelompok Tengah — Tiga Indeks Kualitas:** menampilkan nilai numerik beserta bilah warna untuk **Ketepatan Ibadah** (contoh: **`100`**), **Keselamatan** (contoh: **`78`**), dan **Efisiensi** (contoh: **`100`**). Warna bilah berubah mengikuti kesehatan metrik—hijau saat aman, menguning saat perlu diwaspadai, hingga oranye atau merah bila menurun drastis.
* **Kelompok Kanan — Lingkungan, Sumber Daya, & Utilitas:** menampilkan suhu udara lapangan (contoh: **`37°C`**), sisa stok **`Air: 96`**, cadangan **`PKO: 100`**, tombol kontrol audio **`A`** (untuk mengaktifkan atau membisukan suara, pintasan `M`), pengalih bahasa **`ID`** (berganti antara Bahasa Indonesia dan Inggris), serta tombol **`?`** untuk membuka glosarium istilah (pintasan `F1`).

### 1.4 Panel Kiri (Maktab Sektor & Grafik Tren Kualitas)

Panel vertikal di sisi kiri difokuskan untuk memantau pergerakan tiap sektor rombongan sekaligus membaca grafik performa sepanjang sesi:

* **Header `MAKTAB SEKTOR` dan Empat Tombol Cepat:** di sebelah judul terdapat empat tombol kotak berukuran ringkas yang memudahkan pengaturan antarmuka tanpa membuka menu:
  * **`L`** — Menampilkan atau menyembunyikan panel **Radio Lapangan & Log Kronologi** di bawah peta.
  * **`I`** — Mengaktifkan atau menonaktifkan **Popup Info Objek (Inspektor)** saat Anda mengklik simpul, koridor, atau maktab.
  * **`R`** — Mengulang (*reset*) sesi saat ini dari awal dengan skenario yang sama.
  * **`F`** — Mengaktifkan filter **Risti** agar token jemaah Risiko Tinggi lebih menonjol dibandingkan jemaah reguler.
* **Tiga Kartu Maktab (`Maktab A`, `Maktab B`, `Maktab C`):** setiap kartu memiliki garis aksen warna khas maktab (biru untuk A, toska untuk B, perunggu/oker untuk C) serta memuat jumlah armada (**`Bus`**), progres jumlah rombongan (contoh: **`34/68`**), persentase **`Stamina`** lengkap dengan bilah warnanya, dan tombol **`Sorot Risti`** untuk menyorot jemaah Risti khusus dari maktab tersebut. Mengklik badan kartu akan menyeleksi maktab yang bersangkutan.
* **Kartu `TREN KUALITAS`:** terletak di ruang bawah panel kiri untuk memvisualisasikan pergerakan tiga indeks secara *real-time*. Angka di pojok kanan atas (contoh: **`92`**) menunjukkan skor gabungan saat ini, sedangkan area grafik memuat tiga garis putus-putus horizontal sebagai penanda skala (**25%**, **75%**, dan garis kuning pada ambang **50%**) beserta legenda warna di bagian bawah (**`Ibadah`** biru, **`Aman`** hijau, dan **`Efisien`** kuning emas).

### 1.5 Kanvas Peta Topologis & Linimasa Fase

Bagian tengah layar yang paling luas adalah kanvas peta kawasan Armuzna tempat seluruh pergerakan jemaah, bus, dan perubahan waktu ditampilkan secara langsung:

* **Linimasa Fase (Pojok Kiri Atas Peta):** bilah bersegmen yang memperlihatkan posisi waktu Anda melintasi seluruh rangkaian fase (**`Tarwiyah`**, **`Arafah`**, **`Muzdalifah - Mina`**, **`Nahar`**, **`Tasyrik 1–3`**, hingga **`Evaluasi Akh.`**), dilengkapi lencana periode waktu seperti **`Senja`**, **`Siang`**, atau **`Malam Mabit`**. Pada layar berukuran sedang, beberapa label fase yang panjang dapat tampil disingkat atau agak berdekatan.
* **Tumpukan Notifikasi (Pojok Kanan Atas Peta):** kartu peringatan ringkas yang muncul otomatis saat terjadi hambatan, misalnya **`Maktab B: Risti Antre`** dengan garis tepi warna sesuai tingkat keparahan. Mengklik kartu notifikasi akan langsung memilih lokasi atau maktab terkait dan memunculkan Popup Info Objek (jika tombol `I` aktif).
* **Peta Lanskap, Empat Simpul, & Empat Koridor:** menampilkan kontur gurun, bukit batu, serta ikon *landmark* (Ka'bah di dekat Hotel Makkah, masjid di sekitar Mina, Muzdalifah, dan Arafah, serta tugu Jabal Rahmah). Empat simpul utama (**`Hotel Makkah`**, **`Mina`**, **`Muzdalifah`**, dan **`Arafah`**) terhubung oleh jalur koridor **`H-A`**, **`A-Z`**, **`Z-M`**, dan **`M-H`**, ditambah garis lengkung putus-putus di bawah Muzdalifah yang menandakan **Jalur Murur**. Pada simpul Arafah dan Mina, Anda dapat melihat blok tenda **`A`**, **`B`**, dan **`C`**, sedangkan Muzdalifah menampilkan hamparan token antrean rombongan.
* **Atmosfer Siang–Malam Otomatis:** latar gurun dan langit secara bertahap berubah mengikuti jam simulasi—terang hangat pada siang hari, jingga lembut saat senja (seperti kemunculan bulan sabit tipis di kanan atas langit pada pukul **19:00**), hingga mendekati *dark mode* saat malam Mabit, sementara kartu simpul, armada, dan legenda tetap dirender terang agar nyaman dibaca.
* **Kotak Legenda (Pojok Kiri Bawah Peta):** panduan simbol ringkas untuk membedakan token **`Reguler`** (bentuk pil biru), **`Risti`** (bentuk berlian hijau-toska), **`Bus`** (bentuk persegi panjang membulat oker), dan **`Murur`** (garis toska).
* **Popup Info Objek (Inspektor):** panel melayang yang muncul di samping simpul, koridor, atau kartu maktab yang Anda klik apabila tombol **`I`** di panel kiri sedang aktif, berisi rincian angka operasional lokasi tersebut.

### 1.6 Bilah Aksi Bawah & Panel Radio Lapangan

Bagian bawah area peta menaungi dua panel yang berkaitan langsung dengan eksekusi perintah dan pemantauan kejadian:

* **Panel Radio Lapangan & Log Kronologi (Dapat Dibuka/Tutup):** muncul tepat di atas Bilah Aksi saat tombol **`L`** aktif, memuat daftar kronologis perubahan fase, aksi operator, serta eskalasi kepadatan lengkap dengan stempel waktu (contoh: **`[9Z 19:00] Sesi dimulai — Skenario: Operasi Standar Armuzna`**). Di sisi kanan tajuk panel terdapat tombol **`Peringatan Saja`** untuk menyaring pesan penting, **`Ekspor .TXT`** untuk menyimpan laporan ke berkas teks, dan **`X`** untuk menutup panel log. *(Catatan kecil: pada tampilan Windows tertentu, tanda `&` di judul panel dapat terbaca sebagai garis bawah seperti `_LOG`, namun fungsinya tetap sama sebagai Radio Lapangan & Log Kronologi.)*
* **Bilah Aksi Kontekstual (Paling Bawah):** menampilkan nama target yang sedang dipilih (contoh: **`Muzdalifah`**) bersama deretan tombol intervensi lapangan: **`+1 Bus`**, sakelar **`Murur Risti`**, **`Pengarah Alur (9)`**, **`Tim Medis (6)`**, **`Ambulan (4)`**, **`Unit Hidrasi (-12)`**, dan **`PKO Darurat`**. Angka dalam tanda kurung menunjukkan sisa unit tersedia atau biaya stok **Air** yang diperlukan.

---

## Bab 2: Mekanisme Inti Simulasi Armuzna

Agar keputusan yang Anda ambil di posko komando terasa efektif dan terarah, penting untuk memahami cara kerja arus jemaah, tahapan waktu, karakteristik rombongan, sumber daya, serta dinamika cuaca di balik peta **Masyair Ops**. Bab ini menguraikan mekanisme inti tersebut sebagai bekal sebelum mempraktikkan tindakan lapangan di bab berikutnya.

### 2.1 Alur 4 Simpul Utama dan 4 Koridor Transportasi

Seluruh operasi melibatkan total **200 rombongan** yang terbagi ke dalam tiga sektor (**Maktab A**: 68 rombongan, **Maktab B**: 64 rombongan, dan **Maktab C**: 68 rombongan) pada sesi standar. Rombongan bergerak melewati empat simpul utama secara berurutan dengan fungsi ibadah dan karakteristik kapasitas yang berbeda:

| Simpul | Jenis Area | Peran Utama dalam Simulasi | Tampilan Internal & Kapasitas Awal (Standar) |
| :--- | :--- | :--- | :--- |
| **Hotel Makkah** | Area terlindung | Titik keberangkatan awal sekaligus titik kepulangan akhir (*Hotel / Selesai*). | Kartu ringkasan jumlah rombongan selesai (`0 / 200` pada awal sesi). |
| **Arafah** | Area tenda | Lokasi pelaksanaan **Wukuf** dan pembagian persiapan pergerakan menuju Muzdalifah. | 3 blok tenda **A**, **B**, **C** (`100 / 200` pada awal sesi: A `34`, B `32`, C `34`). |
| **Muzdalifah** | Area terbuka | Lokasi **Mabit** sementara sebelum bergeser ke Mina; titik paling rawan antrean dan paparan panas. | Hamparan grid antrean (`10 × 4`, maks. 40 token; 1 token ≈ 3 rombongan). Awal sesi `88 / 90` (hampir penuh). |
| **Mina** | Area tenda | Lokasi bermalam dan aktivitas lanjutan selama Hari Nahar serta Tasyrik, dengan kapasitas nyaman per maktab. | 3 blok tenda **A**, **B**, **C** (`12 / 180` pada awal sesi: masing-masing `4`). Risiko gangguan AC tenda dapat terjadi di sini. |

Setiap simpul memiliki batas kapasitas nyaman; apabila jumlah rombongan melampauinya, status simpul meningkat dari aman ke waspada, kritis, hingga darurat, disertai perlambatan proses naik bus dan penurunan stamina.

Keempat simpul dihubungkan oleh **4 koridor transportasi satu arah putar (*taraddudi*)** serta satu jalur pintas khusus:

* **`H-A` (Hotel Makkah → Arafah):** membawa rombongan menuju padang Arafah untuk persiapan Wukuf.
* **`A-Z` (Arafah → Muzdalifah):** mengangkut rombongan lepas waktu Maghrib menuju hamparan terbuka Muzdalifah.
* **`Z-M` (Muzdalifah → Mina):** koridor tersibuk saat fase puncak; menjadi jalur utama pergerakan ambulans dan sangat sensitif terhadap kepadatan maupun bus mogok.
* **`M-H` (Mina → Hotel Makkah):** jalur pemulangan rombongan yang telah menyelesaikan rangkaian ibadah menuju hotel di Makkah.
* **Jalur Murur (Arafah → Mina):** busur pintas khusus di sisi selatan Muzdalifah yang melewati hamparan terbuka tanpa menurunkan rombongan. Saat nonaktif jalur ini tampil sebagai garis putus-putus berwarna toska; ketika diaktifkan, garis menjadi solid dengan panah arah dari Arafah menuju Mina dan berlabel **Jalur Murur (Risti)**.

Pada setiap koridor, armada bus berjalan membawa muatan ke simpul tujuan dan kembali kosong ke arah berlawanan untuk menjemput rombongan berikutnya. Kinerja sebuah koridor dipengaruhi oleh **kapasitas efektif** (bisa menyempit sementara akibat gangguan atau penutupan lajur), **faktor kecepatan**, tingkat kepadatan, durasi kemacetan total (*gridlock*), serta kemungkinan adanya bus mogok di tengah jalan. Mengaktifkan **Jalur Prioritas** pada suatu koridor akan menandai jalur tersebut dengan warna biru dan membantu menjaga kelancaran arus armada.

### 2.2 Urutan 8 Fase Operasi

Simulasi berjalan melintasi rangkaian **8 fase berurutan** yang ditampilkan pada bilah linimasa di pojok kiri atas peta:

1. **Tarwiyah (`8 Zulhijjah`)** — tahap persiapan dan pergerakan awal jemaah dari Makkah menuju Arafah.
2. **Arafah** — pelaksanaan puncak ibadah **Wukuf** di Arafah, mengacu pada batas waktu masuk Zuhur (*zawal*) hingga menjelang Maghrib.
3. **Muzdalifah - Mina** — pergeseran massal selepas Maghrib, pelaksanaan **Mabit** di Muzdalifah (dengan acuan tengah malam dan batas fajar), lalu perpindahan bertahap ke tenda Mina. Sesi standar dimulai pada fase ini pukul **9 Zulhijjah 19:00**.
4. **Nahar** — Hari Nahar (10 Zulhijjah), masa puncak kedatangan di Mina dan transisi menuju siang hari yang lebih terik.
5. **Tasyrik 1** — Hari Tasyrik pertama; fokus utama bergeser ke pemeliharaan stamina, hidrasi, dan kenyamanan tenda Mina.
6. **Tasyrik 2** — Hari Tasyrik kedua; terdapat batas waktu pemulangan gelombang **Nafar Awal** bagi rombongan yang memilih pulang lebih dulu.
7. **Tasyrik 3** — Hari Tasyrik ketiga; pemulangan sisa rombongan (**Nafar Tsani**) dari Mina menuju Hotel Makkah.
8. **Evaluasi Akhir / Selesai** — simulasi berhenti dan membuka layar evaluasi kinerja (*Debrief*) beserta perhitungan skor akhir serta penyimpanan otomatis ke **Buku Catatan Operasi**.

Pada transisi fase penting tertentu, mesin simulasi dapat menyimpan *snapshot* otomatis sebagai **titik krisis**, sehingga pada akhir sesi Anda memiliki opsi untuk memutar ulang (*rewind*) tepat dari titik tersebut guna memperbaiki strategi.

### 2.3 Perbedaan Rombongan Reguler dan Risti

Setiap rombongan di **Masyair Ops** dikelompokkan sebagai **Reguler** atau **Risti (Risiko Tinggi)** dengan perlakuan operasional dan dampak penilaian yang berbeda:

| Aspek | Rombongan Reguler | Rombongan Risti (Risiko Tinggi) |
| :--- | :--- | :--- |
| **Simbol di Peta** | Bentuk **pil** membulat berwarna maktab (A biru, B toska, C oker). | Bentuk **berlian** berwarna toska dengan tepi tegas; berdenyut berbingkai emas saat disorot/difilter. |
| **Penanda di Bus** | Bus tampil polos sesuai warna maktab pengangkut. | Bus bermuatan yang sedang berjalan membawa Risti ditandai **berlian emas kecil** di tengah badan bus. |
| **Filter / Sorot** | Diredupkan transparansinya saat tombol **`F`** atau **`Sorot Risti`** aktif. | Tetap terang dan menonjol agar mudah dilacak di tengah antrean Muzdalifah. |
| **Kenaikan & Penurunan** | Mengikuti durasi *boarding*/*alighting* standar (dapat dipercepat dengan **Pengarah Alur**). | Profil durasi dan kebutuhan dukungan lebih sensitif; penempatan **Pengarah Alur** membantu memangkas waktu tunggu. |
| **Daya Tahan & Risiko Medis** | Mengalami penurunan stamina dan hidrasi di area terbuka, dapat pulih di tenda yang nyaman. | Menjadi prioritas utama perlindungan; penurunan stamina di bawah ambang batas memicu insiden medis (ringan, sedang, atau berat). |
| **Jalur Murur & Tanazul** | Tidak diperuntukkan bagi **Jalur Murur** khusus Risti; pelanggaran tercatat dalam evaluasi. | Dapat memenuhi syarat **Murur Risti** (melewati Muzdalifah langsung ke Mina) dan prioritas **Tanazul** (pemulangan awal). |

Selain perbedaan tipe rombongan, setiap rombongan memiliki tiga status kunci yang menentukan skor **Ketepatan Ibadah (bobot 45%)** dan **Keselamatan (bobot 35%)**:

* **Status Rukun/Wajib (Wukuf & Mabit):** dicatat sebagai belum dimulai, sedang berlangsung, **sah**, **sah via Murur** (khusus Risti melalui Jalur Murur), atau **terlewat**.
* **Rencana Pemulangan:** belum ditetapkan, **Nafar Awal**, **Nafar Tsani**, atau **Tanazul**; keterlambatan keluar melewati batas waktu Nafar Awal memengaruhi evaluasi akhir.
* **Status Pergerakan:** berada di simpul, sedang naik bus, dalam perjalanan, turun bus, aktivitas luar ruang, **menunggu verifikasi** (bila terpisah saat gangguan), hingga selesai di Hotel Makkah.

### 2.4 Pengelolaan Stok Air dan PKO

Dua sumber daya utama di sisi kanan Bilah Atas membatasi seberapa agresif Anda dapat melakukan intervensi lapangan selama satu sesi:

* **Stok Air (contoh awal: `96`)**
  * Digunakan setiap kali Anda mengaktifkan **Unit Hidrasi** pada sebuah simpul (memerlukan **`12`** stok Air per aktivasi pada sesi standar) untuk membantu menahan dehidrasi dan kelelahan jemaah, ditandai lencana **`H2O`** di atas kartu simpul terkait.
  * Sejumlah pilihan keputusan pada dialog gangguan lapangan juga dapat memerlukan biaya stok Air.
  * Persediaan Air dapat bertambah melalui pasokan ulang terjadwal maupun penggunaan cadangan air darurat dari **PKO**.
* **Cadangan PKO — Pusat Kendali Operasi (contoh awal: `100`)**
  * Merupakan sumber daya strategis terbatas untuk mengeksekusi enam jenis aksi **PKO Darurat**:
    1. **Bus Cadangan** — mengerahkan armada tambahan saat antrean memuncak.
    2. **Lajur Prioritas** — membuka prioritas pergerakan sementara pada koridor yang tersendat.
    3. **Air Darurat** — menambah stok Air lapangan saat persediaan menipis.
    4. **Tim Medis Ekstra** — menurunkan unit medis tambahan bersifat sementara.
    5. **Gelombang Tanazul** — mempercepat kepulangan gelombang prioritas guna mengurai kepadatan tenda Mina.
    6. **Derek Cepat (*Quick Tow*)** — mengevakuasi bus mogok agar tidak memicu kemacetan berkepanjangan.
  * Beberapa opsi solusi pada dialog gangguan lapangan juga memakai biaya **PKO**.

Menggunakan Air dan PKO secara tepat waktu mencegah krisis keselamatan, namun pemakaian yang terlalu boros atau tanpa perencanaan akan menekan indeks **Efisiensi (bobot 20%)**. Sisa Air dan PKO pada akhir sesi turut dicatat di **Buku Catatan Operasi** sebagai pembanding kinerja antarpercobaan.

### 2.5 Dinamika Waktu, Siklus Siang–Malam, dan Cuaca

Simulasi memperbarui kondisi lapangan dalam langkah internal tetap (**0,5 menit** waktu simulasi per langkah), lalu menyesuaikannya dengan laju adaptif masing-masing fase serta pengali kecepatan **`1x`**, **`2x`**, atau **`4x`**. Waktu berhenti secara otomatis ketika Anda menekan jeda, saat dialog gangguan lapangan terbuka, atau ketika simulasi memasuki tahap selesai.

Perubahan jam di dalam permainan memicu **siklus pencahayaan otomatis** khusus pada kanvas peta (sementara panel antarmuka di sekeliling peta tetap terang agar nyaman dibaca):

| Rentang Jam Simulasi | Lencana Periode | Efek Visual pada Kanvas Peta |
| :--- | :--- | :--- |
| **00:00 – 04:30** | **Malam Mabit** | Mode gelap (*dark mode*) penuh pada latar gurun, langit utara lebih pekat, bintang berkelip, bulan sabit, serta pendar cahaya hangat di simpul dan lampu bus. |
| **04:30 – 07:00** | **Fajar** | Lapisan malam memudar bertahap menuju rona fajar hangat lalu kembali cerah menjelang pagi. |
| **07:00 – 16:30** | **Siang** / **Siang Terik** | Peta gurun tampil terang dan bersih. Bila suhu mencapai **`≥ 40°C`**, lencana berubah menjadi **Siang Terik**. |
| **16:30 – 19:30** | **Senja** | Semburat jingga menyapu cakrawala; menjelang pukul **19:00**, bulan sabit tipis mulai tampak dan latar berangsur masuk ke mode gelap penuh mulai pukul **19:45**. |
| **19:30 – 24:00** | **Malam Mabit** | Peta kembali berada pada suasana malam mabit; seluruh kartu simpul, armada, koridor dinamis, label, dan kotak legenda tetap dirender terang dan tajam. |

Selain cahaya, **cuaca dan suhu gurun** ikut berubah mengikuti kurva harian dan dapat mengalami lonjakan akibat gangguan lapangan. Pada sesi standar pukul **19:00**, suhu tercatat sekitar **`37°C`**. Saat siang hari bersuhu di atas **`36,5°C`**, peta menampilkan efek **bias panas (*heat haze*)** yang makin pekat hingga mencapai intensitas penuh di sekitar **`46°C`**. Di saat bersamaan, partikel pasir halus selalu berhembus ringan di latar gurun, menguat ketika suhu melampaui **`32°C`**, dan dapat membentuk sapuan debu angin ketika panas makin terik di atas **`38°C`**.

Tingkat tantangan skenario yang Anda pilih turut mengubah ketat-longgarnya kapasitas kenyamanan terhadap tekanan ini:

* **Cuaca Ekstrem:** kapasitas nyaman di ketiga simpul Armuzna (Arafah, Muzdalifah, dan Mina) diperketat menjadi **90%** dari kapasitas standar.
* **Krisis Armada:** kapasitas nyaman di titik rawan **Muzdalifah** diperketat menjadi **80%**, **Mina** menjadi **82%**, dan kapasitas nyaman tenda tiap maktab di Mina menjadi **85%** dari kondisi standar.

---

## Bab 3: Mengelola Operasi & Sumber Daya Lapangan

Setelah memahami alur simpul, fase waktu, dan sumber daya di bab sebelumnya, kini saatnya mengeksekusi perintah langsung dari **Bilah Aksi Bawah**. Setiap perintah yang berhasil dijalankan akan memutar bunyi konfirmasi, menampilkan umpan balik teks singkat, serta otomatis tercatat pada **Radio Lapangan & Log Kronologi**. Sebaliknya, apabila unit sedang tidak tersedia atau stok tidak mencukupi, tombol akan memutar nada peringatan beserta pesan penolakan di bilah yang sama.

### 3.1 Memahami Target Tindakan Sebelum Menekan Tombol

Bilah Aksi Bawah bersifat kontekstual—judul di sisi kiri bilah (contoh: **`Muzdalifah`**) menunjukkan lokasi yang sedang Anda kendalikan. Aturan penentuan target untuk aksi berbasis simpul (`Pengarah Alur`, `Tim Medis`, `Ambulan`, dan `Unit Hidrasi`) mengikuti seleksi aktif Anda:

* **Jika Anda memilih sebuah simpul di peta** (**`Hotel Makkah`**, **`Arafah`**, **`Muzdalifah`**, atau **`Mina`**), unit atau hidrasi akan diarahkan ke simpul tersebut.
* **Jika Anda memilih koridor, memilih kartu Maktab, atau tidak memilih apa pun** (misalnya setelah menekan `Esc` atau mengklik area kosong peta), target simpul otomatis diarahkan ke **`Muzdalifah`** sebagai titik simpul paling rawan antrean.
* **Khusus `+1 Bus`**, mesin simulasi memindahkan satu armada dari maktab donor ke maktab tujuan berdasarkan konteks seleksi maktab aktif serta kondisi armada yang tersedia.
* **Khusus `Murur Risti` dan `PKO Darurat`**, keduanya bekerja pada kebijakan jalur atau intervensi strategis tanpa terbatas pada satu pilihan simpul dasar saja.

Alur kerja praktis saat ingin melakukan intervensi:

1. Identifikasi masalah melalui kartu notifikasi di pojok kanan atas peta, bilah **Maktab Sektor**, atau perubahan warna simpul dan koridor.
2. Klik target yang dituju—simpul di peta untuk pengerahan unit/hidrasi, atau kartu **`Maktab A`**, **`Maktab B`**, maupun **`Maktab C`** bila fokus Anda adalah realokasi bus atau sorot Risti.
3. Bila tombol **`I`** aktif, periksa angka detail pada **Popup Info Objek (Inspektor)** sebelum memutuskan tindakan.
4. Tekan tombol perintah yang diinginkan, lalu pastikan lencana status muncul di atas simpul atau pesan konfirmasi tercatat di panel **Radio Lapangan**.

### 3.2 Ringkasan 7 Perintah di Bilah Aksi Bawah

Tabel berikut merangkum seluruh perintah lapangan pada kondisi awal sesi standar (`Air: 96`, `PKO: 100`):

| Tombol | Sasaran | Biaya / Stok Awal (Standar) | Penanda Visual di Peta | Fungsi Utama |
| :--- | :--- | :--- | :--- | :--- |
| **`+1 Bus`** | Maktab terpilih / otomatis | Memindahkan 1 bus dari maktab lain | Perubahan angka **`Bus`** pada kartu Maktab | Menambah armada pada sektor yang antreannya mulai tertinggal |
| **`Murur Risti`** | Kebijakan lintas Arafah–Mina | Sakelar aktif/nonaktif | Busur **`Jalur Murur (Risti)`** berubah dari putus-putus menjadi garis solid toska | Mengalihkan pergerakan rombongan Risti melewati Muzdalifah langsung ke Mina |
| **`Pengarah Alur (9)`** | Simpul target | `9` unit tersedia | Lencana pil biru **`P<jumlah>`** di kanan atas simpul | Mempercepat proses naik/turun bus di simpul padat dan memenuhi syarat opsi tertentu pada gangguan lapangan |
| **`Tim Medis (6)`** | Simpul target | `6` unit tersedia | Lencana pil hijau **`M<jumlah>`** di kanan atas simpul | Menangani insiden medis dan menjaga keselamatan jemaah langsung di lokasi |
| **`Ambulan (4)`** | Simpul target | `4` unit tersedia | Ikon lingkaran putih berpalang merah berdenyut di koridor **`Z-M`** | Melakukan respons evakuasi/rujukan cepat dengan estimasi waktu tiba (**ETA**) |
| **`Unit Hidrasi (-12)`** | Simpul target | `-12` stok **`Air`** per aktivasi | Lencana pil toska **`H2O`** di kanan atas simpul selama efek berlangsung | Mengurangi risiko dehidrasi dan penurunan stamina saat suhu atau kepadatan meningkat |
| **`PKO Darurat`** | Kebijakan / armada / koridor | Menggunakan cadangan **`PKO`** sesuai aksi | Tercatat dengan awalan **`[PKO]`** di Log Radio; jalur biru bila Lajur Prioritas aktif | Membuka 6 intervensi cadangan saat sumber daya reguler tidak memadai |

### 3.3 Panduan Praktis Setiap Perintah Lapangan

#### `+1 Bus` — Realokasi Armada Antar-Maktab
Tombol ini memindahkan satu unit bus dari maktab donor ke maktab yang sedang membutuhkan tambahan angkut. Perhatikan angka **`Bus`**, progres rombongan (contoh: `32/64`), serta persentase **`Stamina`** di ketiga kartu kiri sebelum melakukan realokasi.
* **Kapan digunakan:** ketika salah satu maktab menghadapi penumpukan rombongan atau muncul peringatan seperti **`Maktab B: Risti Antre`**, sementara maktab lain relatif lebih longgar.
* **Praktik aman:** umumnya lebih baik menahan realokasi bila ketiga maktab sama-sama padat agar tidak memindahkan masalah ke sektor donor; dalam kondisi itu, pertimbangkan **`Bus Cadangan`** dari menu **`PKO Darurat`**.

#### `Murur Risti` — Mengaktifkan Jalur Pintas Khusus
Selain lewat tombol sakelar **`Murur Risti`** di Bilah Aksi Bawah, Anda juga dapat mengklik langsung **garis lengkung putus-putus berwarna toska** di sisi selatan simpul Muzdalifah pada peta. Saat aktif, garis berubah menjadi solid dengan panah arah dari **Arafah → Mina** dan berlabel **`Jalur Murur (Risti)`**.
* **Kapan digunakan:** idealnya segera saat antrean Muzdalifah mendekati atau melewati kapasitas nyaman sementara masih ada rombongan Risti yang menunggu atau bergerak dari Arafah.
* **Tips pemantauan:** aktifkan tombol **`F`** di header panel kiri atau **`Sorot Risti`** pada kartu Maktab agar token berlian Risti terlihat jelas di tengah hamparan Muzdalifah sebelum maupun sesudah jalur dibuka.

#### `Pengarah Alur` — Mengurai Antrean Naik & Turun Bus
Di sesi standar, tersedia **`9` unit Pengarah Alur** yang dapat ditempatkan di simpul mana pun sesuai target aktif. Profil simulasi membedakan durasi naik/turun standar dengan durasi ketika didampingi Pengarah Alur, sehingga penempatan di titik macet membantu mempercepat perputaran rombongan.
* **Tanda aktif:** kartu simpul menampilkan lencana biru **`P1`**, **`P2`**, dan seterusnya di tepi kanan atas.
* **Tips pemakaian:** biasanya cukup menempatkan 1–2 unit terlebih dahulu pada titik paling sibuk (seperti **Muzdalifah** atau **Arafah**) dan menyisakan sebagian unit sebagai cadangan, karena beberapa pilihan keputusan pada dialog gangguan lapangan mensyaratkan ketersediaan Pengarah Alur.

#### `Tim Medis` — Penanganan Cepat di Lokasi
Tersedia **`6` unit Tim Medis** pada awal sesi standar untuk disiagakan di simpul target. Simpul yang sedang memiliki insiden medis aktif atau dalam perawatan akan menampilkan lencana merah **`+<jumlah>`** di pojok **kiri atas** kartu simpul (misalnya **`+1`**), sedangkan tim medis yang sudah disiagakan tampil sebagai lencana hijau **`M<jumlah>`** di pojok **kanan atas**.
* **Kapan digunakan:** siagakan lebih awal di simpul terbuka yang padat (**Muzdalifah**) atau segera arahkan ke simpul mana pun begitu lencana merah **`+<jumlah>`** muncul.

#### `Ambulan` — Evakuasi & Rujukan Saat Kondisi Mendesak
Dari **`4` unit Ambulan** yang tersedia di awal sesi standar, pengiriman unit akan menghitung **ETA** (estimasi waktu tiba dalam menit simulasi) yang langsung ditampilkan di pesan umpan balik serta dicatat di Log Radio. Di atas peta, pergerakan ambulans terlihat jelas sebagai lingkaran putih berpalang merah dengan aura berdenyut yang melintas di koridor **`Z-M`**.
* **Kapan digunakan:** prioritaskan ketika terjadi insiden medis berat atau saat **`Tim Medis`** lokal sudah penuh, agar keterlambatan penanganan medis yang menekan indeks **Keselamatan** dapat ditekan.

#### `Unit Hidrasi (-12)` — Pengendali Suhu & Stamina
Setiap aktivasi mengonsumsi **`12` stok Air**. Dari persediaan awal **`Air: 96`**, Anda memiliki ruang sekitar **8 kali aktivasi** sebelum memerlukan pasokan ulang terjadwal atau tambahan **`Air Darurat`** dari **PKO**. Selama efek hidrasi masih aktif, lencana **`H2O`** berwarna toska tampil di tepi kanan atas kartu simpul terkait.
* **Kapan digunakan:** paling efektif difokuskan pada area terbuka (**Muzdalifah**) atau simpul padat ketika suhu melonjak siang hari (terutama **Siang Terik** `≥ 40°C`) dan pada skenario **Cuaca Ekstrem**. Gunakan lebih hemat saat malam hari yang cenderung sejuk kecuali stamina jemaah memang sedang turun tajam.

#### `PKO Darurat` — Enam Intervensi Strategis
Tombol ini membuka akses ke enam tindakan darurat berbasis cadangan **`PKO`** (awal sesi standar: **`PKO: 100`**). Besaran biaya PKO dan durasi tiap opsi mengikuti konfigurasi skenario yang tertera langsung saat menu dipilih; setiap aksi yang berhasil tercatat dengan penanda **`[PKO]`** pada panel Radio Lapangan.

1. **Bus Cadangan** — mengerahkan armada tambahan ke lintasan saat realokasi lewat **`+1 Bus`** tidak lagi cukup mengurai antrean.
2. **Lajur Prioritas** — memberi status prioritas sementara pada sebuah koridor (ditandai hamparan warna biru pada jalur tersebut) untuk menjaga kelancaran arus armada.
3. **Air Darurat** — menambah kembali stok **`Air`** lapangan ketika persediaan menipis di tengah gelombang panas.
4. **Tim Medis Ekstra** — menurunkan unit medis tambahan bersifat sementara ketika keenam tim medis reguler sedang kewalahan.
5. **Gelombang Tanazul** — mempercepat pemulangan rombongan prioritas agar kepadatan tenda di **Mina** cepat mereda.
6. **Derek Cepat (*Quick Tow*)** — mengevakuasi bus yang mengalami mogok (bertanda warna oranye-bata di peta) supaya tidak menyumbat koridor terlalu lama.

> **Catatan efisiensi:** karena sisa **`Air`** dan **`PKO`** ikut membentuk efisiensi akhir serta tercatat di **Buku Catatan Operasi**, gunakan opsi **`PKO Darurat`** sebagai langkah korektif atau penahan krisis besar, bukan sebagai pengganti penataan awal dengan unit reguler.

### 3.4 Contoh Langkah Awal (Situasi `9 Zulhijjah 19:00`)

Pada pembukaan sesi standar, layar menampilkan **Muzdalifah** hampir penuh (**`88 / 90`**), indeks **`Keselamatan`** berada di angka **`78`**, **Stamina Maktab B** paling rendah (**`72%`**), serta muncul notifikasi **`Maktab B: Risti Antre`** dengan armada awal **`A: 8`**, **`B: 9`**, **`C: 7`**. Berikut salah satu urutan langkah pembuka yang biasanya efektif sebelum menekan **`> Lanjut`**:

1. **Tetap jeda sejenak dan sorot Risti:** klik kartu notifikasi **`Maktab B: Risti Antre`** atau tombol **`Sorot Risti`** pada **Maktab B** untuk melihat sebaran token berlian Risti di Muzdalifah.
2. **Buka `Murur Risti`:** aktifkan sakelar **`Murur Risti`** (atau klik busur putus-putus di bawah Muzdalifah) agar beban rombongan Risti berikutnya tidak menumpuk di Muzdalifah.
3. **Siagakan `Pengarah Alur` di Muzdalifah:** pastikan target di Bilah Aksi Bawah tertulis **`Muzdalifah`**, lalu kirim 1–2 **`Pengarah Alur`** hingga lencana **`P1`/`P2`** muncul di atas kartu simpul untuk mempercepat pengangkutan ke koridor **`Z-M`**.
4. **Siagakan `Tim Medis` di Muzdalifah:** kirim 1 **`Tim Medis`** (lencana **`M1`**) untuk menjaga **`Keselamatan`** yang sudah mulai turun di **`78`** dan melindungi rombongan dengan stamina **`72%`**.
5. **Simpan sumber daya mahal:** tahan **`Unit Hidrasi (-12)`**, **`Ambulan`**, dan **`PKO Darurat`** sampai benar-benar terlihat tanda suhu naik drastis, antrean memanjang, atau lencana insiden **`+1`** muncul.
6. **Mulai simulasi pada kecepatan `1x`:** tekan **`> Lanjut`** (`Space`) dan pantau pergerakan angka di Bilah Atas, grafik **`TREN KUALITAS`**, serta catatan di panel **Radio Lapangan** (`L`).

---

## Bab 4: Pemantauan, Gangguan Lapangan, & Evaluasi Akhir

Saat waktu simulasi mulai berjalan—terutama pada kecepatan **`2x`** atau **`4x`**—kondisi di empat simpul dan empat koridor dapat berubah cepat. Bab ini membahas perangkat pemantauan yang tersedia untuk mendeteksi masalah lebih dini, cara menangani gangguan mendadak di lapangan, serta proses membaca hasil evaluasi akhir dan memanfaatkan fitur **Rewind** titik krisis.

### 4.1 Memantau Peringatan Lewat Tumpukan Notifikasi

Di pojok kanan atas kanvas peta terdapat **Tumpukan Notifikasi** mengambang yang menampilkan kartu peringatan paling mendesak secara langsung. Pada awal sesi standar, contoh kartu yang muncul adalah **`Maktab B: Risti Antre`**.

Setiap kartu notifikasi membawa informasi berikut:
* **Tingkat keparahan (4 level warna):** aman, waspada, kritis, dan darurat. Apabila terdapat setidaknya satu notifikasi aktif berstatus darurat, sistem audio akan memutar peringatan darurat secara berulang hingga kondisi tertangani atau simulasi dijeda.
* **Teks ringkas masalah:** menjelaskan sektor atau gangguan yang sedang berlangsung.
* **Tautan fokus otomatis:** mengklik kartu notifikasi akan langsung memilih simpul, koridor, atau maktab yang terkait, lalu menampilkan **Popup Info Objek (Inspektor)** di dekatnya apabila tombol **`I`** sedang aktif.

### 4.2 Membaca Detail Lewat Popup Info Objek (Inspektor)

**Popup Info Objek (Inspektor)** adalah panel mengambang yang muncul tepat di samping objek yang sedang Anda periksa pada kanvas peta. Panel ini tersembunyi pada awal sesi dan akan terbuka otomatis setiap kali Anda mengklik salah satu dari empat pemicu berikut:
* Kartu **simpul**, blok **tenda**, atau **koridor** pada peta.
* Kartu **Maktab A**, **Maktab B**, atau **Maktab C** di panel kiri.
* Salah satu kartu pada **Tumpukan Notifikasi** di pojok kanan atas peta.
* Baris entri bertarget di dalam panel **Radio Lapangan & Log Kronologi**.

Anda dapat mengatur kemunculan popup ini kapan saja lewat tombol **`I`** di header **`MAKTAB SEKTOR`** maupun pintasan keyboard **`I`**:
* Saat dinonaktifkan, panel Inspektor langsung ditutup dan Bilah Aksi Bawah menampilkan pesan **`Popup informasi objek: Nonaktif`**.
* Saat diaktifkan kembali, jika masih ada objek yang sedang dipilih, popup langsung muncul lagi di dekat posisinya beserta pesan **`Popup informasi objek: Aktif`**.
* Untuk menutup popup sekaligus membatalkan seleksi aktif, klik tombol tutup pada panel Inspektor, klik area kosong pada peta, atau tekan **`Esc`**.
* Saat ukuran jendela diubah, posisi popup otomatis menyesuaikan ulang agar tetap dekat dengan objek yang dipilih.

### 4.3 Radio Lapangan, Log Kronologi, & Ekspor `.TXT`

Panel **Radio Lapangan & Log Kronologi** berfungsi sebagai catatan hitam (*black box*) operasional selama satu sesi berlangsung. Panel ini tersembunyi secara bawaan agar area peta tetap lapang, dan dapat dibuka atau ditutup melalui tiga cara: tombol **`L`** di header panel kiri, pintasan keyboard **`L`**, atau menu **`Application → Radio & Log Kronologi (L)`** (tanda centang menu mengikuti status panel).

Pada baris tajuk panel terdapat jumlah entri saat ini (contoh: **`(1/1)`**) serta tiga tombol kendali di sisi kanan:
* **`Peringatan Saja`** — menyaring tampilan log agar memfokuskan pesan peringatan/kritis saja.
* **`Ekspor .TXT`** — menyimpan log kronologi ke berkas teks.
* **`X`** — menutup kembali panel log.

> **Catatan tampilan:** karena karakter `&` pada tajuk panel terbaca sebagai penanda garis bawah oleh Windows, judul panel saat ini tampil sebagai **`RADIO LAPANGAN _LOG KRONOLOGI`**.

Berbagai kejadian berikut tercatat otomatis ke dalam log lengkap dengan stempel hari dan jam simulasi (contoh: **`[9Z 19:00]`**):

| Jenis Catatan | Contoh Format Pesan / Awalan | Keterangan |
| :--- | :--- | :--- |
| **Pembukaan & Rekor Sesi** | `Sesi dimulai — Skenario: ...` / `Rekor terbaik skenario ini: ...` | Mencatat skenario aktif; bila skenario tersebut sudah pernah diselesaikan, skor rekor terbaiknya ikut ditampilkan. |
| **Peralihan Fase** | `Peralihan fase operasi: <Fase>` | Muncul setiap kali operasi berpindah ke fase berikutnya (status waspada). |
| **Eskalasi & Pemulihan Radio** | `[RADIO] <Lokasi> eskalasi padat (...)` / `[RADIO] Koridor <Nama> tersendat (...)` / `kembali terkendali` | Mencatat lonjakan kepadatan simpul/koridor ke tingkat kritis/darurat dan pemulihan simpul kembali aman. |
| **Perintah & PKO Operator** | Pesan konfirmasi unit / `[PKO] <Aksi>` | Mencatat realokasi bus, sakelar Murur, pengerahan unit pendukung, hidrasi, serta intervensi PKO Darurat. |
| **Gangguan & Keputusan** | `[EVENT] Gangguan lapangan muncul...` / `[KEPUTUSAN] <Pilihan>` | Mendokumentasikan setiap insiden yang muncul dan opsi solusi yang Anda pilih. |
| **Akhir Sesi, Rekor, & Rewind** | `Sesi simulasi selesai...` / `Rekor sesi disimpan...` / `Simulasi diulang dari snapshot...` | Mencatat evaluasi akhir, penyimpanan otomatis ke Buku Catatan, serta pemutaran ulang titik krisis. |

Mengklik salah satu baris entri log yang memiliki target lokasi akan langsung menyorot simpul, koridor, atau maktab terkait di peta dan membuka popup Inspektornya—sangat praktis untuk menelusuri kembali lokasi munculnya pesan `[RADIO]`.

#### Mengekspor Log ke Berkas `.TXT`

Untuk menyimpan riwayat operasi sebagai bahan evaluasi atau laporan simulasi:
1. Klik tombol **`Ekspor .TXT`** di pojok kanan atas panel log, atau buka menu **`Application → Ekspor Log Kronologi...`**.
2. Simulasi dan suara latar dijeda otomatis selama kotak dialog simpan terbuka.
3. Pilih folder tujuan; nama berkas bawaan yang disiapkan adalah **`masyair_dispatch_log.txt`** dengan format **`*.txt`**.
4. Setelah disimpan, Bilah Aksi Bawah menampilkan konfirmasi **`Log berhasil diekspor: <nama_berkas>`** dan simulasi kembali mengikuti status jeda semula.

### 4.4 Penanda Titik Kritis pada Linimasa & Telemetri

Selain kartu notifikasi dan log teks, ada dua indikator visual yang membantu Anda melacak sejarah jalannya simulasi tanpa membuka jendela tambahan:
* **Berlian Penanda pada Linimasa Fase:** setiap kali muncul dialog gangguan lapangan (warna kritis) atau sebuah simpul pertama kali memasuki status darurat, peta menempelkan ikon **berlian kecil** pada trek **Linimasa Fase** di pojok kiri atas. Hingga **16 penanda** dapat disimpan selama satu sesi dan otomatis dibersihkan apabila Anda memulai ulang sesi atau melakukan *rewind* ke waktu yang lebih awal.
* **Grafik `TREN KUALITAS` & Sampel Telemetri:** setiap interval simulasi tertentu, mesin merekam satu titik telemetri (maksimal **600 titik** per sesi) yang berisi jam simulasi, suhu, sebaran rombongan di empat simpul, rata-rata stamina, ketiga indeks kualitas, sisa stok Air/PKO, serta jumlah insiden medis aktif. Data ini langsung menggambar grafik **`TREN KUALITAS`** di bilah kiri dan juga dipakai untuk menyusun laporan pada layar evaluasi akhir.

### 4.5 Menghadapi Dialog Gangguan Lapangan (Insiden)

Di tengah jalannya operasi, gangguan dinamis dapat muncul secara otomatis mengikuti jendela waktu, syarat lapangan, dan tingkat prioritas masing-masing skenario. Gangguan tersebut terbagi ke dalam empat kategori: **lalu lintas**, **cuaca**, **armada**, dan **jemaah/manusia**.

Begitu gangguan terpicu, alur berikut berlangsung otomatis:
1. Catatan **`[EVENT] Gangguan lapangan muncul — menunggu keputusan operator.`** masuk ke Radio Lapangan.
2. Waktu simulasi dan suara latar **dijeda otomatis** (pintasan keyboard utama juga dikunci sementara agar tidak tertekan tanpa sengaja) selama jendela dialog insiden terbuka.
3. Dialog insiden menyajikan deskripsi gangguan, dampak operasional, serta beberapa opsi keputusan (setiap opsi membawa konsekuensi tersendiri—bisa berupa biaya **PKO**, biaya **Air**, atau syarat tersedianya unit **Pengarah Alur**).
4. Begitu Anda memilih salah satu keputusan, mesin simulasi langsung menerapkan dampaknya (memotong stok Air/PKO bila relevan), menampilkan teks pilihan sebagai umpan balik di Bilah Aksi Bawah, mencatat baris **`[KEPUTUSAN] <Nama Pilihan>`** di Radio Lapangan, lalu **melanjutkan simulasi** kembali.

> **Tips pengambilan keputusan:** perhatikan sisa **`Air`**, **`PKO`**, dan **`Pengarah Alur`** yang terlihat sebelum memilih opsi. Mengambil opsi termurah tidak selalu terbaik jika menimbulkan antrean panjang pada jam puncak, sebaliknya menghabiskan PKO terlalu awal dapat membuat Anda kesulitan saat gangguan berikutnya tiba.

### 4.6 Layar Evaluasi Akhir (*Debrief*) & *Rewind* Titik Krisis

Ketika rangkaian delapan fase operasi mencapai tahap selesai (`Evaluasi Akh.`), aplikasi otomatis menutup putaran waktu dan membuka layar evaluasi akhir (*Debrief*) dengan urutan proses berikut:
1. Mencatat **`Sesi simulasi selesai — evaluasi akhir dibuka.`** ke Radio Lapangan.
2. Menyimpan hasil sesi tersebut secara otomatis ke berkas lokal **`data/logbook.json`** dan mencatat baris **`Rekor sesi disimpan ke Buku Catatan (Skor: <nilai>).`**.
3. Menjeda audio latar, menyinkronkan seluruh angka antarmuka, lalu membuka jendela evaluasi (*Debrief*).

Data kinerja utama yang dievaluasi pada layar akhir mencakup metrik dan statistik berikut:

| Kelompok Metrik | Komponen Utama | Arti Evaluasi |
| :--- | :--- | :--- |
| **Tiga Indeks & Predikat** | **Ketepatan Ibadah** (45%), **Keselamatan** (35%), **Efisiensi** (20%), **Skor Akhir** (0–100) | Menentukan predikat akhir: **Optimal**, **Sebagian (*Partial*)**, atau **Kritis (*Critical Failure*)**. |
| **Kepatuhan Ibadah** | Wukuf sah, Wukuf terlewat, penggunaan Murur, pelanggaran Murur, keterlambatan Nafar Awal | Mengukur ketepatan pelaksanaan rukun/wajib dan disiplin jalur. |
| **Keselamatan & Medis** | Risti terlindungi, insiden medis tertangani, insiden medis tertunda | Mengukur seberapa responsif perlindungan jemaah rentan dan tim medis. |
| **Kepadatan & Titik Balik** | Puncak antrean Muzdalifah, total durasi kemacetan (*gridlock*), serta catatan waktu/deskripsi titik balik | Menunjukkan di fase dan kondisi mana tekanan operasi paling memengaruhi skor. |

Dari layar evaluasi akhir, tersedia dua aksi kelanjutan simulasi selain menutup evaluasi:
* **Ulang dari Titik Krisis (*Rewind*):** tersedia apabila *snapshot* otomatis telah tersimpan (disimpan pada awal sesi dan diperbarui pada peralihan fase yang menandai titik krisis). Memilih aksi ini akan memulihkan kondisi simulasi tepat ke *snapshot* tersebut, membersihkan grafik **`TREN KUALITAS`** serta penanda berlian di linimasa, mengatur ulang pelacak status Radio Lapangan, dan mencatat **`Simulasi diulang dari snapshot titik krisis.`**. Perlu dicatat bahwa hasil sesi sebelum *rewind* sudah tersimpan lebih dulu di Buku Catatan Operasi.
* **Mulai Ulang Sesi (*Restart*):** mereset seluruh simulasi, log kronologi, telemetri, dan grafik dari awal sesi dengan skenario yang sama.

---

## Bab 5: Skenario Tantangan & Buku Catatan Operasi

Setelah menguasai alur pemantauan dan penanganan gangguan, Anda dapat menguji konsistensi strategi melalui dua fitur lanjutan: **Pemilih Skenario** untuk menaikkan tingkat kesulitan lapangan, serta **Buku Catatan Operasi & Rekor Terbaik** untuk merekam perkembangan skor dan pencapaian dari setiap sesi yang berhasil dituntaskan.

### 5.1 Memilih Skenario Tantangan

Jendela **Pilih Skenario Operasi Armuzna** dapat dibuka kapan saja melalui menu **`Application → Pilih Skenario... (S)`** atau langsung dengan menekan tombol **`S`** pada keyboard. Selama jendela ini terbuka, waktu simulasi dan audio latar otomatis dijeda serta pintasan keyboard utama dikunci sementara.

Aplikasi menyediakan tiga pilihan tingkat tantangan dengan karakteristik berikut:

| Skenario (ID Internal) | Lencana | Fokus Tantangan pada Kartu | Penyesuaian Teknis Saat Ini |
| :--- | :---: | :--- | :--- |
| **1. Operasi Standar Armuzna** (`standard`) | **`NORMAL`** | Kondisi cuaca, armada bus, stok Air, dan PKO seimbang untuk latihan alur Arafah – Muzdalifah – Mina. | Menggunakan seluruh kapasitas dasar skenario tanpa pengurangan (`100%`). |
| **2. Cuaca Ekstrem (Gelombang Panas)** (`extreme_heat`) | **`SULIT`** | Menekankan risiko lonjakan panas dan prioritas Hidrasi serta Tim Medis. | Kapasitas nyaman (**`ComfortCap`**) Arafah, Muzdalifah, dan Mina diperketat menjadi **`90%`** (batas minimum masing-masing `60`, `50`, dan `60` rombongan). |
| **3. Krisis Armada & Kepadatan** (`fleet_crisis`) | **`EKSTREM`** | Menekankan tekanan antrean berat, optimasi **Murur Risti**, dan realokasi bus aktif. | **`ComfortCap`** Muzdalifah menjadi **`80%`** (min. `45`), Mina menjadi **`82%`** (min. `60`), dan kapasitas nyaman tenda per maktab di Mina (**`MinaComfortCap`**) menjadi **`85%`** (min. `12`). |

> **Catatan versi saat ini:** keterangan pada kartu **Cuaca Ekstrem** dan **Krisis Armada** turut menyinggung pengetatan suhu, stok Air awal, serta cadangan PKO sebagai tema tantangan. Pada implementasi kode saat ini, perbedaan mekanik antar-skenario bekerja dengan memperketat batas kapasitas nyaman simpul dan tenda Mina sehingga eskalasi padat, perlambatan antrean, serta penurunan stamina lebih cepat terpicu.

#### Cara Mengoperasikan Pemilih Skenario

1. **Pilih kartu skenario** dengan satu klik mouse—bingkai fokus akan menebal dan warna latar kartu tersorot—atau gunakan tombol angka **`1`**, **`2`**, dan **`3`** pada keyboard.
2. **Konfirmasi dan mulai** dengan mengklik tombol **`Mulai Skenario`**, menekan **`Enter`**, atau melakukan **klik ganda** langsung pada kartu skenario pilihan Anda.
3. **Batalkan pilihan** lewat tombol **`Batal`** atau **`Esc`** jika tidak ingin mereset sesi; simulasi akan kembali ke status jeda semula.

Memulai skenario baru otomatis mereset sesi yang sedang berjalan, termasuk membersihkan grafik **`TREN KUALITAS`**, sampel telemetri, dan log kronologi. Anda dapat mengenali skenario yang sedang aktif lewat tiga penanda:
* **Judul jendela utama:** tetap polos pada *Operasi Standar*, atau menampilkan akhiran `[<Nama Skenario>]` pada *Cuaca Ekstrem* dan *Krisis Armada*.
* **Pesan umpan balik Bilah Aksi Bawah:** menampilkan nama skenario terpilih sesaat setelah reset.
* **Baris awal Radio Lapangan:** mencatat `Sesi dimulai — Skenario: <Nama Skenario>`; apabila skenario tersebut sudah pernah diselesaikan sebelumnya, baris berikutnya ikut mencantumkan skor rekor terbaiknya sebagai patokan.

### 5.2 Membuka & Menyimpan Buku Catatan Operasi

**Buku Catatan Operasi & Rekor Terbaik** menyimpan arsip hasil simulasi Anda secara lokal di komputer tanpa membebani kinerja saat simulasi berjalan. Untuk membukanya, klik menu **`Application → Buku Catatan & Rekor... (B)`** atau tekan tombol **`B`** pada keyboard. Seperti dialog lainnya, waktu simulasi dan audio latar dijeda otomatis selama jendela terbuka lalu dikembalikan ke status sebelumnya saat ditutup.

Beberapa aturan penyimpanan yang perlu Anda ketahui:
* **Pencatatan otomatis:** setiap kali simulasi mencapai tahap selesai (`Evaluasi Akh.`), hasil sesi langsung disimpan sebelum jendela *Debrief* tampil.
* **Lokasi berkas lokal:** data tersimpan dalam format JSON ringan pada **`data/logbook.json`** di dalam folder aplikasi (folder `data` dibuat otomatis bila belum ada). Subjudul jendela turut menampilkan ringkasan `Total sesi tercatat: <N>  |  Tersimpan lokal di data/logbook.json`.
* **Batas kapasitas riwayat:** maksimal menyimpan **`100` sesi terbaru**. Ketika sesi ke-101 selesai, catatan terbaru disisipkan di urutan paling atas dan catatan paling lama otomatis tergeser keluar.
* **Pengingat rekor di awal sesi:** saat Anda memulai ulang atau memilih skenario yang sudah memiliki rekor, panel **Radio Lapangan** otomatis menampilkan `Rekor terbaik skenario ini: <Skor> (Ibd <..> | Amn <..> | Ef <..>).`.

### 5.3 Membaca Kartu Rekor Tertinggi per Skenario

Bagian atas jendela menampilkan tiga kartu berdampingan di bawah label **`REKOR TERTINGGI PER SKENARIO`**, masing-masing diberi garis aksen warna sesuai tingkat kesulitannya: **`1. Operasi Standar`** (hijau sage), **`2. Cuaca Ekstrem`** (oranye terakota), dan **`3. Krisis Armada`** (merah bata).

Setiap kartu selalu menampilkan satu catatan dengan **Skor Akhir tertinggi** dari seluruh riwayat sesi untuk skenario tersebut:
* **Jika sudah ada rekor:** pojok kanan atas menampilkan angka **Skor Akhir** (satu desimal), diikuti label predikat (**`OPTIMAL`**, **`SEBAGIAN`**, atau **`KRITIS`**) dan rincian tiga indeks **`Ibd: <..> | Amn: <..> | Ef: <..>`**.
* **Jika belum pernah selesai:** kartu menampilkan **`--`**, status **`BELUM ADA`**, dan keterangan **`Belum ada catatan rekor`**.

Pewarnaan angka **Skor Akhir** (baik pada kartu rekor maupun tabel riwayat) mengikuti skala metrik standar antarmuka: hijau untuk **`≥ 80`**, kuning untuk **`65 – 79,9`**, oranye untuk **`45 – 64,9`**, dan merah untuk **`< 45`**. Sementara warna predikat menggunakan hijau untuk **`OPTIMAL`**, kuning untuk **`SEBAGIAN`**, dan merah untuk **`KRITIS`**.

### 5.4 Lima Lencana Pencapaian Operator

Tepat di bawah kartu rekor terdapat bagian **`LENCANA PENCAPAIAN OPERATOR`** yang berisi lima target jangka panjang. Lencana yang **sudah terbuka** tampil dengan bingkai dan titik indikator berwarna cerah, latar kartu terang, serta teks **tebal**; sedangkan lencana yang **belum terbuka** tampil redup dengan indikator abu-abu.

| Lencana (ID / EN) | Warna Aksen | Syarat Pembukaan |
| :--- | :--- | :--- |
| **`Zero Missed Wukuf`** / *Zero Missed Wukuf* | Biru | Menyelesaikan minimal satu sesi dengan **Wukuf terlewat = `0`** serta meraih predikat **`OPTIMAL`** atau **`SEBAGIAN`**. |
| **`Penjaga Risti`** / *Risti Guardian* | Toska | Menyelesaikan minimal satu sesi dengan **insiden medis tertunda = `0`** serta meraih predikat **`OPTIMAL`** atau **`SEBAGIAN`**. |
| **`Penakluk Panas`** / *Heat Survivor* | Oranye Terakota | Menyelesaikan skenario **Cuaca Ekstrem** (`extreme_heat`) dengan **Skor Akhir ≥ `75,0`**. |
| **`Penakluk Krisis Armada`** / *Fleet Crisis Master* | Merah Bata | Menyelesaikan skenario **Krisis Armada** (`fleet_crisis`) dengan **Skor Akhir ≥ `75,0`**. |
| **`Komandan Optimal`** / *Optimal Commander* | Emas | Meraih predikat **`OPTIMAL`** pada skenario mana pun. |

### 5.5 Membaca Tabel Riwayat Sesi & Menghapus Riwayat

Bagian terbawah jendela memuat **`RIWAYAT SESI OPERASI`** yang menyusun seluruh catatan sesi selesai secara kronologis dengan **sesi terbaru berada di baris paling atas**. Bila belum ada satu pun sesi terselesaikan, area tabel menampilkan pesan *"Belum ada sesi selesai yang tercatat. Selesaikan satu simulasi untuk melihat rekor Anda."* dan tombol **`Hapus Riwayat`** dalam keadaan nonaktif.

Saat riwayat sudah terisi, Anda dapat menggulir daftar secara vertikal dan membandingkan sepuluh kolom berikut:

| Kolom | Isi Data | Kegunaan untuk Evaluasi |
| :--- | :--- | :--- |
| **`Waktu`** | Tanggal & jam selesai (`yyyy-mm-dd hh:nn`) | Membedakan urutan percobaan lintas hari atau sesi. |
| **`Skenario`** | Nama ringkas (`Standar`, `Cuaca Ekstrem`, `Krisis Armada`) | Mengetahui tingkat kesulitan sesi tersebut. |
| **`Predikat`** | `OPTIMAL` / `SEBAGIAN` / `KRITIS` (berwarna) | Penilaian cepat keberhasilan misi. |
| **`Skor`** | Skor akhir satu desimal (berwarna mengikuti skala metrik) | Perbandingan utama performa antarpercobaan. |
| **`Ibadah`** | Indeks Ketepatan Ibadah (dibulatkan) | Memantau kepatuhan rukun/wajib (bobot 45%). |
| **`Aman`** | Indeks Keselamatan (dibulatkan) | Memantau perlindungan Risti & respons medis (bobot 35%). |
| **`Efisien`** | Indeks Efisiensi (dibulatkan) | Memantau kedisiplinan pemakaian sumber daya (bobot 20%). |
| **`Muzd.`** | Puncak antrean rombongan di Muzdalifah | Mengukur seberapa baik Anda meredam titik macet utama. |
| **`PKO`** | Sisa cadangan PKO saat sesi berakhir | Memastikan intervensi darurat tidak boros. |
| **`Air`** | Sisa stok Air saat sesi berakhir | Mengevaluasi efektivitas waktu aktivasi Unit Hidrasi. |

Untuk mengelola jendela Buku Catatan:
* **`Hapus Riwayat`:** memunculkan dialog konfirmasi (*Yes/No*) untuk mengosongkan seluruh riwayat sesi dan rekor terbaik dari `data/logbook.json`. Karena status lima lencana dihitung langsung dari riwayat yang tersimpan, menghapus riwayat juga akan mengunci kembali seluruh lencana.
* **`Tutup` (atau `Esc`):** menutup jendela dan kembali ke sesi aktif.

---

## Bab 6: Tips & Strategi Bermain Efektif

Karena penilaian akhir **Masyair Ops** menggabungkan tiga indeks berbobot tidak sama—**Ketepatan Ibadah (`45%`)**, **Keselamatan (`35%`)**, dan **Efisiensi (`20%`)**—strategi terbaik umumnya berpusat pada urutan prioritas tersebut. Menjaga seluruh rombongan tetap sah beribadah dan terlindungi biasanya memberi dampak skor jauh lebih besar daripada sekadar menghemat seluruh unit, namun pemborosan di awal sesi cenderung membuat Anda kehabisan opsi saat gangguan lapangan datang bertubi-tubi.

### 6.1 Ritme Kendali Waktu dan Deteksi Dini

Kesalahan yang cukup sering terjadi saat bermain adalah membiarkan simulasi melaju pada kecepatan tinggi sepanjang waktu hingga beberapa masalah menumpuk bersamaan. Kebiasaan berikut membantu menjaga kendali posko tetap tenang:

* **Biasakan menjeda sebelum mengambil keputusan:** gunakan tombol **`Space`** setiap kali fase berganti, lonjakan antrean muncul, atau Anda hendak memindahkan beberapa unit sekaligus agar waktu simulasi tidak terbuang saat Anda membaca data.
* **Sesuaikan kecepatan dengan kepadatan fase:** umumnya lebih aman bermain di kecepatan **`1x`** selama fase padat seperti **`Muzdalifah - Mina`** dan **`Nahar`**, lalu naikkan ke **`2x`** atau **`4x`** hanya ketika arus koridor tampak lancar dan stok unit masih terkendali.
* **Baca arah kurva, bukan hanya angka saat ini:** angka besar di Bilah Atas menunjukkan kondisi sesaat, sedangkan grafik **`TREN KUALITAS`** di kiri bawah memperlihatkan kemiringan tren sebelum indeks turun mendekati garis kuning ambang **`50%`**. Kemiringan turun pada garis hijau (**`Aman`**) atau biru (**`Ibadah`**) biasanya menandakan antrean mulai memengaruhi kenyamanan.
* **Manfaatkan lompat cepat lewat Radio Lapangan (`L`):** ketika panel log terbuka, klik baris berawalan **`[RADIO]`** untuk langsung menyeleksi lokasi eskalasi dan memunculkan **Popup Info Objek** (bila tombol **`I`** aktif), sehingga Anda tidak perlu mencari-cari titik masalah di tengah layar saat suasana malam gelap.

### 6.2 Taktik Mengelola Kepadatan Puncak Muzdalifah–Mina

Titik rawan terbesar dalam simulasi umumnya berada di **`Muzdalifah`** dan koridor **`Z-M`** menuju **`Mina`**, terlihat sejak pembukaan sesi standar pukul **`9 Zulhijjah 19:00`** ketika antrean Muzdalifah sudah menyentuh **`88 / 90`** dan muncul peringatan **`Maktab B: Risti Antre`**.

* **Buka `Murur Risti` lebih awal:** mengaktifkan sakelar **`Murur Risti`** (atau mengklik langsung busur putus-putus di bawah Muzdalifah) saat kapasitas mulai sesak membantu mengalihkan pergerakan rombongan Risti yang masih di Arafah melewati Muzdalifah langsung menuju Mina, sehingga status Mabit tetap sah melalui jalur Murur dan beban antrean Muzdalifah berkurang.
* **Gunakan filter Risti untuk membaca antrean:** aktifkan tombol **`F`** di panel kiri atau **`Sorot Risti`** pada kartu maktab yang bermasalah guna memastikan seberapa banyak token berlian Risti yang masih menunggu di hamparan Muzdalifah.
* **Sebar `Pengarah Alur`, tetapi sisakan cadangan:** menempatkan **`1–2` unit** **`Pengarah Alur`** di simpul terpadat membantu mempercepat proses naik dan turun bus, terutama bagi jemaah Risti. Meski tersedia **`9` unit** di sesi standar, sebaiknya jangan mengerahkan seluruhnya sekaligus karena sebagian opsi keputusan pada dialog gangguan lapangan mensyaratkan tersedianya unit **`Pengarah Alur`**.
* **Pantau tenda Mina per maktab, bukan angka total saja:** meski total kapasitas **`Mina`** terlihat masih lega (misalnya **`12 / 180`** di awal sesi), kepadatan berlebih atau gangguan AC tenda (**`ACFailure`**) dapat menimpa satu maktab spesifik (**`A`**, **`B`**, atau **`C`**) yang langsung ditandai bingkai tenda berwarna merah di peta.
* **Siapkan ritme kepulangan sejak Tasyrik:** apabila blok tenda Mina mulai mendekati batas nyaman, pertimbangkan opsi **`Gelombang Tanazul`** melalui **`PKO Darurat`** untuk mempercepat kepulangan gelombang prioritas, sekaligus perhatikan batas waktu **`Nafar Awal`** agar tidak tercatat sebagai keterlambatan kepulangan.

### 6.3 Taktik Menghadapi Gelombang Panas dan Menjaga Stamina

Pada area terbuka seperti **`Muzdalifah`**, panas gurun dan kepadatan mempercepat penurunan stamina sekaligus meningkatkan risiko munculnya insiden medis. Dengan stok awal **`Air: 96`** dan biaya aktivasi **`Unit Hidrasi (-12)`**, Anda pada dasarnya memiliki ruang sekitar **`8` kali aktivasi** sebelum bergantung pada pasokan ulang terjadwal atau tambahan air darurat.

1. **Hemat Air pada malam hari yang sejuk:** saat jam simulasi memasuki **`Malam Mabit`** (`19:45 – 04:30`), tahan aktivasi **`Unit Hidrasi (-12)`** kecuali stamina salah satu maktab memang sedang jatuh tajam (seperti **`Maktab B`** pada **`72%`** di awal sesi).
2. **Fokuskan hidrasi pada puncak panas siang hari:** siapkan sebagian besar stok Air untuk fase yang melewati periode siang terik—efek bias panas mulai tampak di atas **`36,5°C`**, sapuan angin debu menguat mulai **`38°C`**, dan lencana berubah menjadi **`Siang Terik`** saat mencapai **`≥ 40°C`**.
3. **Pasangkan pencegahan medis dan hidrasi di simpul padat:** menempatkan **`1` unit `Tim Medis`** lebih awal di Muzdalifah atau di simpul tempat insiden merah **`+<jumlah>`** muncul biasanya jauh lebih hemat dibandingkan membiarkan insiden tertunda.
4. **Cadangkan `Ambulan` untuk kondisi mendesak:** dari **`4` unit `Ambulan`** yang tersedia di sesi standar, prioritaskan pengiriman ke insiden sedang atau berat serta saat tim medis lokal sudah penuh, karena insiden medis yang tertunda menurunkan bobot **`Keselamatan (35%)`**.

### 6.4 Taktik Keterbatasan Armada Bus dan Cadangan PKO

Mengelola bus dan **`PKO`** (awal sesi standar: **`PKO: 100`**) menuntut disiplin agar Anda tidak kehabisan daya dorong ketika krisis koridor atau gangguan cuaca datang bersamaan.

#### Mengatur Realokasi **`+1 Bus`** Tanpa Memindahkan Masalah

Sebelum menekan **`+1 Bus`**, bandingkan tiga angka pada kartu **`MAKTAB SEKTOR`** di kiri layar: jumlah **`Bus`**, rasio rombongan (`terangkut/total`), dan **`Stamina`**. Sebagai gambaran pada pembukaan sesi standar, **`Maktab A`** memiliki `8` bus (`34/68`, stamina `82%`), **`Maktab B`** memiliki `9` bus (`32/64`, stamina `72%`), dan **`Maktab C`** memiliki `7` bus (`34/68`, stamina `80%`). Memindahkan bus saat sektor donor sendiri mulai penuh cenderung hanya memindahkan antrean ke maktab lain; bila ketiga maktab sama-sama padat, pilihan **`Bus Cadangan`** dari **`PKO Darurat`** umumnya lebih sehat.

#### Prioritas Pemakaian Enam Opsi **`PKO Darurat`**

Sebaiknya sisakan sekitar **`25–40` poin** cadangan **`PKO`** selama pertengahan sesi sebagai penyangga untuk dialog gangguan lapangan yang terkadang membutuhkan biaya PKO. Berikut panduan prioritas penggunaan enam aksi darurat tersebut:

| Aksi `PKO Darurat` | Situasi Terbaik untuk Digunakan | Tingkat Prioritas Umum |
| :--- | :--- | :--- |
| **`Derek Cepat` (*Quick Tow*)** | Saat bus mengalami mogok (tanda oranye-bata) di koridor sibuk seperti **`Z-M`** sehingga berisiko memicu kemacetan total (*gridlock*). | **Sangat tinggi** — segera buka sumbatan sebelum antrean memanjang. |
| **`Lajur Prioritas`** | Saat kepadatan koridor utama memerah/kritis dan rombongan Risti atau batas waktu ibadah mulai terancam. | **Tinggi** — membantu menjaga faktor kecepatan lintasan sementara. |
| **`Air Darurat`** | Saat stok **`Air`** menipis menjelang atau di tengah periode siang terik sementara stamina masih turun. | **Tinggi (kondisional)** — gunakan hanya bila pasokan ulang terjadwal masih jauh. |
| **`Bus Cadangan`** | Saat ketiga maktab sama-sama kewalahan sehingga realokasi **`+1 Bus`** tidak lagi efektif. | **Menengah–tinggi** — efektif pada puncak **`Muzdalifah - Mina`**. |
| **`Tim Medis Ekstra`** | Saat keenam **`Tim Medis`** reguler sibuk menangani insiden aktif sementara lencana **`+<jumlah>`** masih bertambah. | **Menengah** — penting bila mengejar lencana **Penjaga Risti**. |
| **`Gelombang Tanazul`** | Saat tenda **`Mina`** mendekati kapasitas penuh di fase Tasyrik atau terjadi gangguan AC tenda berkepanjangan. | **Menengah** — efektif mengurai beban akhir tanpa mengorbankan keselamatan. |

Perhatikan juga tanda kelelahan armada: bus yang berjalan terlalu lama secara beruntun dapat mengalami penurunan kondisi dan mogok di jalan. Jika koridor mendadak tersendat, periksa apakah ada ikon bus mogok berwarna oranye-bata di atas lintasan sebelum mengerahkan tambahan armada baru ke jalur yang sama.

### 6.5 Strategi per Skenario Tantangan dan Mengejar Lencana

Karena skenario lanjutan memperketat batas kapasitas nyaman (`ComfortCap` dan `MinaComfortCap`), gaya bermain Anda sebaiknya ikut disesuaikan:

| Skenario | Tekanan Utama di Lapangan | Penyesuaian Strategi yang Disarankan |
| :--- | :--- | :--- |
| **Operasi Standar** | Kapasitas dasar seimbang; cocok untuk mempelajari ritme perpindahan **`Arafah → Muzdalifah → Mina`**. | Latih pembukaan cepat (`Murur Risti` + `1–2` Pengarah Alur + `1` Tim Medis), hemat Air di malam hari, dan jaga sisa PKO tinggi untuk mengejar **`OPTIMAL`**. |
| **Cuaca Ekstrem** | Kapasitas nyaman Arafah, Muzdalifah, dan Mina diperketat menjadi **`90%`** sehingga eskalasi padat dan penurunan stamina lebih mudah terpicu. | Siagakan **`Tim Medis`** lebih dini di Muzdalifah dan Mina, alokasikan **`Unit Hidrasi (-12)`** secara disiplin pada siang hari, serta siapkan **`PKO`** untuk **`Air Darurat`** bila stok mulai menipis. |
| **Krisis Armada** | Kapasitas nyaman Muzdalifah diperketat menjadi **`80%`**, Mina menjadi **`82%`**, dan tenda tiap maktab di Mina menjadi **`85%`**. | Aktifkan **`Murur Risti`** sejak detik pertama, pantau rapat pergerakan **`Bus`** dan tanda bus mogok, serta prioritaskan **`Derek Cepat`**, **`Lajur Prioritas`**, dan **`Gelombang Tanazul`** untuk mencegah *gridlock* panjang. |

#### Tips Praktis Mengejar Lima Lencana & Memakai *Rewind*

* **`Zero Missed Wukuf`:** prioritaskan kelancaran arus menuju dan dari Arafah sebelum batas waktu berakhir; hindari menahan pelepasan rombongan di Arafah terlalu lama lewat pilihan insiden yang berisiko memotong jendela waktu ibadah.
* **`Penjaga Risti`:** pastikan **`0`** insiden medis tertunda dengan menyiagakan minimal satu **`Tim Medis`** di simpul terbuka paling padat dan mengirim **`Ambulan`** segera saat insiden berat muncul.
* **`Penakluk Panas` & `Penakluk Krisis Armada`:** target minimal skor akhir **`75,0`** pada masing-masing skenario; bermain di kecepatan **`1x`** pada jam-jam sibuk biasanya jauh membantu menjaga **`Keselamatan`** di atas ambang aman dibandingkan memacu **`4x`**.
* **`Komandan Optimal`:** umumnya paling mudah diraih pertama kali di **Operasi Standar** dengan menjaga **`Ketepatan Ibadah`** tetap tinggi, merespons insiden medis tepat waktu, dan tidak membuang stok **`Air`** atau **`PKO`** tanpa kebutuhan jelas.
* **Manfaatkan *Rewind* untuk eksperimen strategi:** bila sebuah sesi selesai dengan skor belum memuaskan karena salah langkah di fase kritis, gunakan tombol **Ulang dari Titik Krisis (*Rewind*)** di layar *Debrief* untuk membandingkan pendekatan berbeda dari *snapshot* yang sama sebelum memulai sesi baru.

---

## Lampiran A: Daftar Pintasan Keyboard

Pintasan keyboard utama di bawah ini hanya aktif ketika **tidak ada tombol pengubah** (`Shift`, `Ctrl`, atau `Alt`) yang ditekan dan **tidak ada jendela dialog modal** yang sedang terbuka.

### A.1 Pintasan Layar Utama

| Tombol | Fungsi | Padanan Menu / Tombol di Layar |
| :---: | :--- | :--- |
| **`Space`** | Menjeda atau melanjutkan jalannya simulasi. | Tombol **`> Lanjut`** di Bilah Atas |
| **`1`** | Mengatur kecepatan simulasi ke **`1x`**. | Tombol **`1x`** di Bilah Atas |
| **`2`** | Mengatur kecepatan simulasi ke **`2x`**. | Tombol **`2x`** di Bilah Atas |
| **`3`** | Mengatur kecepatan simulasi ke **`4x`** *(bukan tombol `4`)*. | Tombol **`4x`** di Bilah Atas |
| **`I`** | Mengaktifkan atau menonaktifkan **Popup Info Objek (Inspektor)**. | Tombol **`I`** di header `MAKTAB SEKTOR` |
| **`L`** | Membuka atau menutup panel **Radio Lapangan & Log Kronologi**. | Tombol **`L`** / menu **`Application → Radio & Log Kronologi (L)`** |
| **`S`** | Membuka dialog **Pilih Skenario**. | Menu **`Application → Pilih Skenario... (S)`** |
| **`B`** | Membuka jendela **Buku Catatan Operasi & Rekor Terbaik**. | Menu **`Application → Buku Catatan & Rekor... (B)`** |
| **`M`** | Membisukan atau mengaktifkan kembali suara (*mute/unmute*). | Tombol **`A`** di kanan Bilah Atas |
| **`F1`** | Membuka jendela **Glosarium**. | Tombol **`?`** di kanan Bilah Atas |
| **`Esc`** | Menutup **Popup Inspektor** dan membatalkan seleksi objek aktif. | Klik area kosong pada peta / tombol tutup Inspektor |

> **Perhatian untuk tombol panel kiri dan atas:** tombol **`R`** (*reset* sesi), **`F`** (filter Risti), **`A`** (audio), **`ID`/`EN`** (ganti bahasa), dan **`?`** (glosarium) pada antarmuka tidak memiliki pintasan keyboard yang sama persis dengan huruf ikonnya—audio menggunakan **`M`** dan glosarium menggunakan **`F1`**, sementara **`R`**, **`F`**, dan pergantian bahasa diakses lewat klik mouse.

### A.2 Pintasan di Dalam Jendela Dialog

Saat jendela dialog modal terbuka, navigasi mengikuti kontrol masing-masing jendela:

* **Dialog Pilih Skenario:** tombol **`1`**, **`2`**, dan **`3`** memilih kartu skenario; **`Enter`** (atau klik ganda pada kartu) langsung memulai skenario; **`Esc`** membatalkan pilihan dan mengembalikan status jeda semula.
* **Jendela Buku Catatan Operasi & Rekor Terbaik:** tombol **`Esc`** atau **`Enter`** menutup jendela dan kembali ke sesi aktif.

---

## Lampiran B: Glosarium Istilah Ibadah & Operasional

Bagian ini merangkum istilah kunci yang muncul di dalam antarmuka, log kronologi, dan evaluasi akhir **Masyair Ops**.

### B.1 Istilah Ibadah & Tahapan Waktu Armuzna

| Istilah | Arti & Peran dalam Simulasi |
| :--- | :--- |
| **Armuzna** | Singkatan kawasan operasi **Arafah, Muzdalifah, dan Mina** yang menjadi peta utama simulasi. |
| **Tarwiyah** | Fase awal pada **8 Zulhijjah** untuk persiapan dan pergerakan jemaah dari **Hotel Makkah** menuju **Arafah**. |
| **Wukuf** | Rukun haji di **Arafah** dengan acuan jendela waktu sejak tergelincir matahari (*zawal*) hingga Maghrib; status tiap rombongan dicatat sebagai belum mulai, berjalan, **sah**, atau **terlewat**. |
| **Zawal** | Waktu masuk Zuhur di **Arafah** yang digunakan skenario sebagai penanda acuan awal pelaksanaan Wukuf. |
| **Mabit** | Ibadah bermalam/singgah sementara di **Muzdalifah** (dengan acuan tengah malam hingga batas fajar) atau **Mina**; status di Muzdalifah dicatat sebagai **sah**, **sah via Murur**, atau **terlewat**. |
| **Murur (Murur Risti)** | Skema lintas pintas khusus rombongan **Risti** yang melewati hamparan **Muzdalifah** langsung menuju **Mina** tanpa turun dari bus, guna mengurangi kepadatan dan kelelahan. |
| **Hari Nahar** | **10 Zulhijjah**; fase puncak kedatangan jemaah di **Mina** setelah pergeseran dari Muzdalifah. |
| **Hari Tasyrik (`Tasyrik 1–3`)** | Tiga hari lanjutan (**11–13 Zulhijjah**) di **Mina** yang berfokus pada ketahanan tenda, hidrasi, serta penjadwalan kepulangan ke **Hotel Makkah**. |
| **Nafar Awal** | Rencana kepulangan lebih awal pada batas waktu fase **Tasyrik 2**; keterlambatan melewati batas ini dicatat dalam evaluasi akhir. |
| **Nafar Tsani** | Rencana kepulangan akhir pada fase **Tasyrik 3** dari **Mina** menuju **Hotel Makkah**. |
| **Tanazul** | Skema pemulangan awal berprioritas (didukung lewat aksi **Gelombang Tanazul** pada **PKO Darurat**) untuk mengurai kepadatan tenda Mina dan melindungi rombongan rentan. |

### B.2 Istilah Operasional, Armada, & Antarmuka

| Istilah | Arti & Peran dalam Simulasi |
| :--- | :--- |
| **Maktab (Sektor)** | Pengelompokan layanan jemaah menjadi tiga sektor (**Maktab A**, **B**, dan **C**) yang masing-masing mengelola jumlah rombongan, armada bus, dan tenda sendiri di Arafah serta Mina. |
| **Reguler & Risti** | Dua kelompok jemaah: **Reguler** (daya tahan standar) dan **Risti / Risiko Tinggi** (lebih rentan terhadap antrean panjang, panas ekstrem, dan insiden medis; menjadi prioritas Murur dan Tanazul). |
| **Taraddudi** | Sistem angkutan bus putar satu arah lintas empat koridor (**`H-A`**, **`A-Z`**, **`Z-M`**, **`M-H`**) yang mengantar muatan lalu kembali kosong untuk menjemput rombongan berikutnya. |
| **Gridlock** | Kondisi kemacetan parah pada koridor ketika kepadatan armada atau hambatan (seperti bus mogok atau penutupan lajur) membuat laju pergerakan merosot tajam; total durasinya dicatat dalam evaluasi akhir. |
| **ComfortCap & MinaComfortCap** | Batas kapasitas nyaman rombongan di sebuah simpul (`ComfortCap`) dan tenda per maktab di Mina (`MinaComfortCap`); bila terlampaui, eskalasi kepadatan dan penurunan stamina makin cepat terpicu. |
| **PKO (Pusat Kendali Operasi)** | Cadangan poin strategis terbatas untuk memicu enam aksi **`PKO Darurat`**: **Bus Cadangan**, **Lajur Prioritas**, **Air Darurat**, **Tim Medis Ekstra**, **Gelombang Tanazul**, dan **Derek Cepat (*Quick Tow*)**. |
| **Pengarah Alur (*Flow Marshal*)** | Unit lapangan yang mempercepat proses naik dan turun bus di simpul padat; sebagian opsi keputusan insiden turut mensyaratkan ketersediaan unit ini. |
| **Tim Medis & Ambulan** | Unit respons kesehatan: **Tim Medis** menangani insiden langsung di simpul, sedangkan **Ambulan** melakukan rujukan/evakuasi cepat dengan estimasi waktu tiba (**ETA**). |
| **Unit Hidrasi** | Layanan pengurangan dampak panas dan dehidrasi di simpul terpilih yang mengonsumsi stok **Air** per aktivasi. |
| **Derek Cepat (*Quick Tow*)** | Aksi **PKO Darurat** untuk mengevakuasi bus mogok agar koridor tidak tersumbat terlalu lama. |
| **ETA** | *Estimated Time of Arrival*; perkiraan waktu tiba **Ambulan** di lokasi target dalam satuan menit simulasi. |
| **Inspektor** | Panel **Popup Info Objek** mengambang yang muncul di samping simpul, koridor, atau kartu maktab saat diklik (bila tombol **`I`** aktif). |
| **Debrief & Rewind** | **Debrief** adalah layar evaluasi akhir berisi rincian skor **Ketepatan Ibadah (45%)**, **Keselamatan (35%)**, dan **Efisiensi (20%)** beserta predikat akhir; **Rewind** mengulang simulasi dari *snapshot* titik krisis yang tersimpan otomatis. |

---

## Lampiran C: Referensi Warna, Simbol Peta, & Berkas Data

### C.1 Empat Tingkat Warna Status Operasional

Palet antarmuka menggunakan empat warna status dengan kontras tegas namun tetap teduh agar mudah dibedakan pada siang hari maupun *dark mode* malam:

| Tingkat Status | Nama Warna | Kode Hex | Arti Operasional |
| :--- | :--- | :---: | :--- |
| **Aman** (`slSafe`) | Hijau Sage | `#5D9C76` | Kondisi normal, kapasitas masih nyaman, atau pemulihan berhasil. |
| **Waspada** (`slCaution`) | Kuning Oker | `#D19A36` | Mulai padat atau muncul tekanan awal; perlu pemantauan dekat. |
| **Kritis** (`slCritical`) | Oranye Terakota | `#D16E3F` | Kepadatan tinggi atau gangguan lapangan yang perlu segera ditangani. |
| **Darurat** (`slEmergency`) | Merah Bata Redup | `#B54545` | Melampaui batas kritis; memicu aura tepi berdenyut pada simpul dan pengulangan bunyi peringatan bila tampil sebagai notifikasi darurat. |

### C.2 Ambang Warna Skor Metrik & Stamina

Pergantian warna bilah progres dan angka indikator di Bilah Atas, kartu Maktab, kartu Rekor, serta tabel Riwayat mengikuti ambang berikut:

| Kategori | Aman (`#5D9C76`) | Waspada (`#D19A36`) | Kritis (`#D16E3F`) | Darurat (`#B54545`) |
| :--- | :---: | :---: | :---: | :---: |
| **Skor & Indeks Kualitas** *(0–100)* | `≥ 80` | `65 – 79,9` | `45 – 64,9` | `< 45` |
| **Stamina Maktab** *(0–100%)* | `≥ 75%` | `58% – 74,9%` | `40% – 57,9%` | `< 40%` |

### C.3 Warna Identitas Maktab, Jalur Khusus, & Grafik

Palet tiga maktab dirancang agar tetap mudah dibedakan oleh pengguna dengan buta warna merah-hijau:

* **Maktab A:** Biru Laut Teduh (`#3E78AD`).
* **Maktab B:** Zaitun / Toska Hangat (`#3F8782`).
* **Maktab C:** Ochre / Perunggu Lembut (`#B98A46`).
* **Jalur Murur:** Biru-Toska (`#438C88`) — tampil putus-putus saat nonaktif dan solid saat aktif.
* **Jalur Prioritas:** Biru (`#3B7AA8`) — menandai koridor yang sedang mendapat prioritas pergerakan sementara.
* **Aksen Sah Ibadah & Penanda Risti Emas:** Emas (`#D6AF54`).
* **Seri Grafik `TREN KUALITAS`:** **`Ibadah`** berwarna biru (`#3B7AA8`), **`Aman`** berwarna hijau sage (`#5D9C76`), dan **`Efisien`** berwarna emas (`#D6AF54`), dengan garis putus-putus penanda skala `25%`, `75%`, serta ambang waspada kuning pada `50%`.

### C.4 Simbol, Token, Lencana Peta, & Landmark

| Elemen Visual | Bentuk & Warna | Arti |
| :--- | :--- | :--- |
| **Token Reguler** | Pil membulat sesuai warna maktab | Mewakili rombongan jemaah reguler (pada **Muzdalifah**, grid `10 × 4` menampilkan maks. `40` token dengan skala `1 token ≈ 3 rombongan`). |
| **Token Risti** | Berlian toska (bingkai emas berdenyut saat difilter/disorot) | Mewakili rombongan Risiko Tinggi. |
| **Bus** | Persegi panjang membulat berwarna maktab (solid bermuatan / pucat kembali kosong) | Armada bus pada koridor; bus bermuatan Risti memiliki **berlian emas kecil** di tengahnya. |
| **Bus Mogok** | Persegi panjang oranye-bata (`#C45630`) bertepi putih | Armada yang mengalami gangguan teknis di lintasan. |
| **Ambulan** | Lingkaran putih (`#FFFFFF`) berpalang merah (`#C23B3B`) dengan aura berdenyut | Unit evakuasi medis yang sedang melintas pada koridor **`Z-M`**. |
| **Lencana `P<n>` / `M<n>` / `H2O`** | Pil biru (`P`), hijau (`M`), atau toska (`H2O`) di kanan atas kartu simpul | Jumlah **Pengarah Alur** aktif, **Tim Medis** aktif, dan status **Unit Hidrasi** berjalan. |
| **Lencana `+<n>`** | Pil merah (`#C23B3B`) di kiri atas kartu simpul | Jumlah insiden medis aktif atau sedang dirawat di simpul tersebut. |
| **Pil `<aktif>/<kapasitas>`** | Pil kecil di label koridor (berwarna mengikuti status, biru saat Prioritas, merah bila penutupan lajur) | Rasio jumlah bus aktif dibanding kapasitas efektif koridor. |
| **Penanda Berlian Linimasa** | Berlian kecil berwarna kritis / darurat (maks. `16` penanda) | Mencatat waktu terjadinya gangguan lapangan atau eskalasi darurat simpul pada trek **Linimasa Fase**. |
| **Ikon Landmark Peta** | **Ka'bah** (dekat Hotel Makkah), **Masjid Al-Khaif** (Mina), **Masjid Al-Mash'ar Al-Haram** (Muzdalifah), **Jabal Rahmah & Tugu Putih** (Arafah), dan **Masjid Namirah** (Arafah) | Penanda geografis simbolis latar lanskap gurun Tanah Suci. |

> **Dinamika cahaya & cuaca:** latar peta berangsur gelap ke suasana malam mulai **`19:45`** hingga **`04:30`** (lengkap dengan bintang berkelip, bulan sabit, serta pendar cahaya hangat pada simpul dan bus), sementara siang hari di atas **`36,5°C`** memunculkan efek bias panas yang memuncak di sekitar **`46°C`** dan sapuan debu angin yang menguat di atas **`38°C`**.

### C.5 Berkas Data, Konfigurasi, & Penyimpanan Lokal

| Berkas / Pola Nama | Lokasi / Jenis | Fungsi |
| :--- | :--- | :--- |
| **`data/logbook.json`** | Di dalam folder aplikasi (dibuat otomatis) | Menyimpan hingga **`100` riwayat sesi selesai** terbaru untuk **Buku Catatan Operasi**, perhitungan rekor terbaik per skenario, dan status lima lencana pencapaian. |
| **`masyair_dispatch_log.txt`** | Nama bawaan dialog simpan (lokasi bebas dipilih) | Hasil ekspor teks **Radio Lapangan & Log Kronologi** untuk keperluan arsip atau evaluasi sesi. |
| **`app.ini`** | Berkas konfigurasi aplikasi | Memuat pengaturan utama seperti `[Application]`, `[Localization]`, `[Display]`, `[Simulation]`, `[Database]`, `[Audio]`, dan `[Debug]` (termasuk jalur skenario aktif, bahasa bawaan, FPS target, serta opsi audio). |
| **`scenario_*.json`** | Berkas profil skenario (JSON) | Menyimpan data statis skenario seperti jadwal 8 fase, kurva suhu harian, profil tiga maktab, kapasitas simpul dan koridor, serta sebaran awal rombongan. |
| **Berkas pendamping (sesuai `app.ini`)** | Berkas bahasa, glosarium, event, audio, log debug, dan basis data | Mengatur terjemahan **`ID`/`EN`**, daftar istilah glosarium, katalog gangguan dinamis, efek suara/ambien, opsi log *debug*, serta jalur penyimpanan telemetri basis data bila diaktifkan. |