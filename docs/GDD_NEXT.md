# GDD Never Stationery: Loncat Estafet

Lanjutan game utama, dulu bernama Meja Raya. Teka-teki yang sekarang tetap ada; pembaruan ini menambah **lima menara yang dipanjat sambil lari dan loncat**, cerita sampai tamat, dan mode tanpa ujung.

> **Satu kalimat:** lari ke atas menara, dan setiap kali ganti karakter di udara, teman yang kamu tinggalkan berubah jadi pijakan untuk loncatan berikutnya.

## Implementasi Flutter

- Buka **Menara** dari layar judul atau **Menara Estafet** dari menu jeda. Campaign memakai simpanan aktif. Progres menara ditambahkan ke format save versi 1.
- Gambar sumber ada di `gambar_baru/`. Game memuat WebP dan atlas JSON dari `assets/tower/` saat tema dibuka. Jalankan `python tool/slice_tower_art.py --publish` untuk menyiapkan pembaruan aset.
- Tantangan Harian memakai tanggal UTC dan menonaktifkan hadiah kemampuan campaign agar susunan dan kemampuan awal konsisten.
- Lapisan drum pengejaran belum terpasang karena hasil Sound belum bisa diunduh ke workspace. Uji pemain baru yang disebut di bagian 10 juga masih diperlukan untuk menilai tempo dan keterbacaan estafet.

## 1. Yang bikin unik: Estafet

Karakter lari sendiri dan berbalik saat kena dinding. Pemain hanya memakai **dua tombol**.

| Tombol | Fungsi |
|---|---|
| **Lompat** (kanan) | Loncat; tahan supaya lebih tinggi. Ditekan lagi di udara: jurus udara |
| **Estafet** (kiri) | Ganti ke karakter berikutnya. Kalau di udara, teman lama jadi pijakan |

Urutannya selalu **Raut → Hapus → Pustaka → Raut**. Ikon karakter berikutnya tampil di tombol, jadi pemain bisa merencanakan.

| Estafet | Teman lama berubah jadi | Yang baru langsung | Total tinggi | Jarak aman untuk level |
|---|---|---|---|---|
| Raut → Hapus | **Kotak** berat, lalu jatuh | Loncat 2,2 dari atasnya | 3,5 | 2,8 |
| Hapus → Pustaka | **Trampolin** | Terpental 4,15, lalu bisa melayang | 6,35 | 5 |
| Pustaka → Raut | **Jembatan** 3 kotak, 1,5 detik | Loncat 1,3 dari atasnya | 3,15 | 2,5 |

Tinggi dihitung dari angka lompat game sekarang. Total = tinggi loncatan karakter lama + dorongan untuk karakter baru.

**Jurus udara**
- **Raut, Hentak:** menghantam lurus ke bawah, menghancurkan pijakan rapuh dan musuh di bawahnya.
- **Hapus, Pantul Dinding:** menempel sebentar di dinding lalu memantul ke arah lain.
- **Pustaka, Melayang:** tahan tombol untuk turun pelan.

**Aturan supaya adil**
- Estafet hanya sekali per loncatan, dan terisi lagi saat mendarat di pijakan biasa.
- **Pita Emas** yang melayang mengisi ulang estafet di udara. Rangkaian pita menghasilkan kombo panjang.
- Celah wajib paling tinggi 2,5 kotak supaya bisa dilewati siapa pun dengan estafet. Celah 3–5 kotak hanya untuk jalan pintas dan permata.
- Tombol diterima 0,12 detik lebih awal, dan masih bisa loncat 0,1 detik setelah lewat tepi.

## 2. Kejar-kejaran: Kusut Naik

Di bagian akhir tiap menara, Kusut membanjir dari bawah sebagai ombak coretan. Pijakan yang tersentuh ikut kusut dan hilang.

- Di lima menara: kecepatan tetap 1,2 kotak/detik di menara pertama, bertambah 0,05 tiap menara. Di Tanpa Ujung: awal 1,2, naik perlahan sampai 2,2.
- Kalau pemain jauh di atas, ombak mempercepat diri. Kalau hampir tertangkap, ia melambat sedikit.
- Tersentuh: hilang 1 hati, terlempar ke atas, dan ombak mundur 3 kotak. Tidak langsung kalah.
- Musiknya menambah lapisan drum saat Kusut mendekat.

Semua angka di bagian ini tebakan awal dan harus disetel lewat prototipe.

## 3. Lima menara

Tiap menara punya satu ide baru, lalu ide itu dicampur dengan estafet. Susunannya: belajar, variasi, tantangan, kejar-kejaran, bos. Tinggi 120–168 kotak, lebar 8 kotak main, dengan titik simpan antarbagian.

### 3.1 Gurun Kipas
- **Tempat:** bukit debu serutan, kardus, kipas meja raksasa. Kuning pasir dan toska.
- **Ide baru, angin berirama:** kipas meniup tiap 3 detik dengan tanda dulu. Pustaka terbawa jauh, Hapus terdorong, Raut tidak bergeser.
- **Musuh:** *Debu Gulung* menggelinding di pijakan. *Capung Kertas* terbang dan meniup pemain ke samping.
- **Bos, Ratu Kipas:** menyedot dan meniup bergantian. Jatuhkan kotak Raut ke baling-balingnya sampai macet, lalu pantulkan diri ke mahkotanya.
- **Hadiah, Pita Panjang:** estafet boleh dua kali per loncatan.

### 3.2 Danau Tinta
- **Tempat:** gua botol tinta dengan kertas isap mengambang. Biru tua dan ungu menyala.
- **Ide baru, pijakan isap:** kertas isap menyerap tinta dan tenggelam setelah 2 detik diinjak. Raut menenggelamkannya dua kali lebih cepat.
- **Musuh:** *Ubur Tinta* naik turun dan kepalanya bisa dipantuli. *Hiu Pena* melompat dari tinta setelah ada gelembung.
- **Bos, Gurita Stabilo:** lengannya menutup jalur dengan garis neon. Garis itu bisa dipijak sebelum luntur; panjat sampai kepalanya.
- **Hadiah, Sampul Anti Air:** Pustaka tetap bisa melayang saat basah.

### 3.3 Kota Lampu
- **Tempat:** kota malam dari lampu belajar, colokan, dan kabel. Biru malam dan kuning lampu.
- **Ide baru, dunia terang dan gelap:** pijakan kuning padat saat lampu menyala, pijakan ungu padat saat lampu mati. **Setiap estafet menekan saklar lampu.** Jadi satu tombol mengganti karakter sekaligus mengganti dunia.
- **Musuh:** *Ngengat Kertas* mengejar cahaya, bukan pemain, dan tidur saat lampu mati. *Ular Colokan* menyetrum saat lampu menyala dan tidur saat mati.
- **Bos, Raja Lampu:** sorotannya berbahaya. Padamkan dengan estafet di saat yang tepat, lalu Hentak kepalanya dalam gelap.
- **Hadiah, Karet Super:** trampolin Hapus memantul 1 kotak lebih tinggi.

### 3.4 Kolong Laci
- **Tempat:** tumpukan laci berisi barang hilang: kelereng, kancing, koin, penggaris. Cokelat kayu dan merah tua.
- **Ide baru, laci berirama:** laci keluar masuk mengikuti ketukan musik. Laci bergetar satu ketukan sebelum bergerak.
- **Musuh:** *Buaya Stapler* menutup rahang tiap beberapa ketukan; saat tertutup, punggungnya jadi pijakan. *Kelereng Nakal* menggelinding turun dari laci ke laci.
- **Bos, Monster Laci:** lidahnya meteran yang menjulur. Lari di atas lidah sebelum ditarik, lalu masuk ke mulutnya.
- **Hadiah, Kotak Baja:** kotak Raut menghancurkan semua pijakan rapuh yang dilewatinya saat jatuh.

### 3.5 Halaman Terakhir
- **Tempat:** kertas putih kosong berisi sketsa yang belum jadi. Dunia makin berwarna saat pemain naik.
- **Ide baru, mewarnai dengan loncat:** pijakan masih berupa garis putus-putus kuning, merah muda, atau toska. Pijakan itu baru padat bila disentuh karakter yang warnanya sama, jadi estafet dipakai untuk memilih warna.
- **Musuh:** *Coret Kembar* meniru gerakan pemain dengan jeda 1 detik. *Lubang Hampa* menghapus pijakan di sekitarnya.
- **Bos, Kusut Raksasa:** tidak dikalahkan, tetapi **diselesaikan**. Tiga babak, tiap karakter melengkapi satu garis tubuhnya sambil memanjat. Di akhir, Kusut menjadi gambar utuh yang indah.

## 4. Cerita sampai tamat

Kusut adalah gambar pertama Naya yang tidak pernah selesai, dan ia mengira dirinya gagal. Empat halaman baru (Gurun, Danau, Kota, Laci) melengkapi 7 halaman di Koleksi, dan isinya menunjukkan Naya sebenarnya terus mencari gambar itu. Di puncak, trio menyelesaikan Kusut bersama-sama. Setelah tamat, Kusut tinggal di Kampung sebagai penjaga mode tanpa ujung.

## 5. Mode Menara Tanpa Ujung

- Terbuka setelah menara pertama selesai.
- Menara disusun dari potongan setinggi 8–12 kotak yang dibuat tangan, diacak, lalu makin sulit tiap 100 kotak.
- **Tantangan Harian:** susunannya dibuat dari tanggal, jadi sama untuk semua pemain tanpa perlu server.
- Nilai = tinggi + kombo estafet + permata. Rekor tersimpan di HP.
- Tiap 50 kotak tema menara berganti.

## 6. Alasan main ulang

- **3 medali tiap menara:** selesai, semua permata, dan di bawah target waktu.
- **6 warga baru**, melengkapi 12: Kancing, Kelereng Biru, Baterai, Prangko, Lonceng, Benang.
- **24 stiker baru**, total 54.
- **Kombo:** estafet beruntun tanpa menyentuh pijakan biasa memberi permata tambahan.

## 7. Bantuan dan kenyamanan

- Mode Santai: Kusut 40% lebih lambat dan hati tidak berkurang.
- Pijakan berwarna selalu punya **bentuk** pembeda (segitiga, lingkaran, kotak) supaya aman untuk buta warna.
- Tombol kiri dan kanan bisa ditukar. Kilatan layar di Kota Lampu bisa diredupkan.

## 8. Kebutuhan 60 gambar

42 gambar yang ada + 60 baru = **102**, sedikit melewati target 100. Prompt lengkapnya ada di [PROMPT_60_GAMBAR.md](PROMPT_60_GAMBAR.md).

| Kelompok | Jumlah |
|---|---|
| Latar menara dan lapisan tengah (5 × 2) | 10 |
| Pijakan tiap menara | 5 |
| Musuh (5 × 2) | 10 |
| Bos (5 × 2) | 10 |
| Gerakan baru trio (3 × 2) | 6 |
| Warga baru | 3 |
| Kusut mengejar | 2 |
| Efek | 2 |
| Benda | 3 |
| Ikon | 1 |
| Stiker | 2 |
| Halaman cerita dan tamat | 5 |
| Gambar judul | 1 |
| **Total** | **60** |

## 9. Yang bisa dipakai ulang dan yang harus dibuat

- **Dipakai ulang:** fisika, trampolin, jembatan, melayang, permata, titik simpan, simpanan, toko, dan angin.
- **Dibuat baru:** lari otomatis, estafet di udara, kamera ke atas, ombak Kusut, penyusun menara acak, dan perilaku lima bos.
- Simpanan lama harus tetap terbaca. Data menara disimpan sebagai tambahan.
- Gambar menara dimuat **per menara**, bukan semuanya di awal, supaya memori HP tetap hemat.

## 10. Urutan pengerjaan

1. **Prototipe satu menara dengan gambar yang sudah ada.** Tujuannya memastikan estafet benar-benar seru sebelum membuat banyak gambar.
2. Setel angka loncat dan kecepatan Kusut sampai enak.
3. Gurun Kipas lengkap dengan gambar baru, sebagai standar mutu.
4. Menara Tanpa Ujung, karena langsung membuat game bisa dimainkan berulang.
5. Danau, Kota, dan Laci.
6. Halaman Terakhir dan tamat.

**Syarat lanjut dari langkah 1:** beberapa orang mencoba tanpa dijelaskan, paham estafet dalam satu menit, dan mau mengulang sendiri setelah jatuh. Kalau tidak, perbaiki estafetnya dulu.
