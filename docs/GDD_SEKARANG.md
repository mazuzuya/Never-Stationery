# GDD Never Stationery (versi sekarang)

Dulu bernama Meja Raya. Dokumen ini menjelaskan game yang sudah jadi. Semua angka diambil dari kode di `lib/game/`. Satuan jarak adalah **kotak** (tile).

## 1. Ringkasan

| | |
|---|---|
| Genre | Puzzle platformer 2D, 1 pemain, 3 karakter bergantian |
| Platform | Flutter (Android sudah dicoba di emulator), layar tegak dan mendatar |
| Tema | Alat tulis hidup di atas meja belajar raksasa milik Naya |
| Inti | **Tubuh teman yang diam adalah alat**: pijakan, trampolin, atau jembatan |
| Gambar | 102 file: 42 di `assets/images`, 60 di `assets/tower` |

**Cerita.** Kusut, gumpalan coretan yang marah karena tidak pernah selesai digambar, mengacak isi meja. Buku gambar Naya tercerai dan trio terpisah. Raut mencari teman-temannya, lalu mengumpulkan halaman Naya satu per satu.

## 2. Trio

| | Raut (rautan) | Hapus (penghapus) | Pustaka (buku mini) |
|---|---|---|---|
| Peran | Berat dan kuat | Lincah dan memantul | Melayang dan membentang |
| Lari (kotak/detik) | 4 | 5,5 | 5 |
| Tinggi lompat | 1,3 | 2,2 | 1,85 |
| Berat | 3 + jumlah serutan | 1 | 1 |
| Skill 1 | Menyerut krayon, dapat serutan | Menghapus coretan, badan menyusut | Jembatan 4 kotak, atau tangga bila ada dinding |
| Skill 2 | Menuang serutan jadi gundukan 1 kotak | Memungut remah, badan membesar | Menjepret: meratakan atau membuat pusing musuh |
| Saat diam | Beban saklar, penahan angin | Trampolin | Jembatan |
| Lompat ditahan | - | - | Melayang 2,5 detik |

Pantulan di atas Hapus: 5,15 / 4,15 / 3,15 kotak untuk ukuran besar / sedang / kecil. Raut hanya mendapat 60% karena berat.

## 3. Kontrol

Tuas kiri untuk jalan. Kanan: Lompat, Skill 1, Skill 2, Swap. Kiri atas: pilih karakter langsung, Diam/Ikut, dan Panggil (menarik teman dalam 8 kotak, tidak berlaku di ruang puzzle). Tiap ruang puzzle punya tombol Ulang.

## 4. Area

| Area | Isi | Bos | Hadiah |
|---|---|---|---|
| Kampung Kotak Pensil | Pusat, tutorial, toko, gerbang | - | - |
| Hutan Krayon | Saklar Berat, Danau Kecil, Jalan Jepit | Raja Krayon Patah | Tangki Dalam: muat 3 serutan |
| Lembah Coretan | Tembok Ganda, Jungkit, Celah Sempit | Cakar Ayam Raksasa | Sisi Biru: bisa menghapus pulpen dan tinta |
| Tebing Buku | Kipas Meja, Jurang Halaman | Kutu Buku | Halaman Tambahan: melayang 4 detik, jembatan 6 kotak |

Setiap area di atas punya **lapis belakang**, ruang rahasia kecil yang dimasuki lewat lipatan kertas.

### Babak kedua: lima dunia teka-teki

Pintu ke **Lorong** muncul di Kampung setelah satu bos kalah. Dari Lorong ada lima dunia, masing-masing empat ruang. Dunia berikutnya terbuka setelah keempat ruang selesai, dan satu ruang baru dihitung selesai kalau **ketiga teman** sampai di titik simpan. Di ujung tiap dunia ada peti (10 permata) dan gerbang ke menaranya.

| Dunia | Aturan baru | Ruang |
|---|---|---|
| Gurun Kipas | Kardus runtuh diinjak yang berat; kipas meniup lalu berhenti | Kardus Rapuh, Angin Bernapas, Rem Angin, Cerobong Angin |
| Danau Tinta | Kertas isap tenggelam; kepala ubur-ubur memantulkan | Kertas Isap, Pantulan Ubur-ubur, Pulau Serutan, Tangga Ubur-ubur |
| Kota Lampu | Pijakan kuning padat saat terang, ungu saat gelap | Saklar Lampu, Ular Colokan, Lampu Kedip, Gardu Listrik |
| Kolong Laci | Laci membuka dan menutup mengikuti irama | Laci Berirama, Brankas Kancing, Jungkit Layang, Mesin Laci |
| Halaman Terakhir | Pijakan dan pintu hanya berlaku untuk pemilik warnanya | Milik Siapa?, Pintu Warna, Tiga Krayon, Barisan Terakhir |

Jumlah ruang teka-teki sekarang 28: 8 di babak pertama, 20 di babak kedua. Tiap ruang diuji otomatis: bisa diselesaikan, dan tidak bisa ditembus hanya dengan lari dan lompat memakai satu teman.

### Menara Estafet

Lima menara 120, 132, 144, 156, dan 168 m, ditambah Tanpa Ujung dan Tantangan Harian. Aturannya ada di [GDD_NEXT.md](GDD_NEXT.md). Selain yang tertulis di sana, ada **balon** yang mengangkat 4,4 m lalu tumbuh lagi setelah 3,5 detik, dan **peti** 5 permata di setiap titik simpan kedua.

## 5. Musuh dan bos

| Musuh | Perilaku | Cara mengalahkan |
|---|---|---|
| Cakar Ayam | Berjalan bolak-balik | Dihapus oleh Hapus |
| Krayon Nakal | Menyeruduk bila melihat pemain | Diserut oleh Raut |
| Kertas Lecek | Berjalan dan melompat | Dijepret Pustaka, lalu jadi pijakan |
| Jepit | Diam, menggigit | Diinjak Raut |
| Tetes | Melompat, membasahi Pustaka 5 detik | Kena serutan yang dituang, atau dihapus setelah punya Sisi Biru |
| Pelubang | Menembakkan bulatan kertas | Pelurunya dipantulkan badan Hapus |

| Bos (masing-masing 3 nyawa) | Serangan | Cara melukai |
|---|---|---|
| Raja Krayon Patah | Hantaman yang mengirim gelombang | Raut mendarat di mahkotanya |
| Cakar Ayam Raksasa | Mencakar dan menggambar tembok | Hapus menggosoknya dari dekat |
| Kutu Buku | Menukik dan memakan pijakan | Pustaka menjepret saat ia menukik atau pusing |

## 6. Kemajuan

- 5 hati. Kalau habis, trio bangkit di titik simpan.
- 3 slot simpanan, tersimpan otomatis.
- 48 permata di babak pertama, ditambah permata dan peti di babak kedua, menara, dan satu dari tiap musuh yang kalah.
- Peta menunjukkan kemajuan tiap dunia. Tempat yang sudah terbuka bisa diketuk untuk langsung pergi ke sana.
- 30 stiker di toko, total harga 143 permata, hanya untuk hiasan.
- 12 warga: 6 di dunia, 6 dari menara.
- 7 halaman Naya: 3 dari bos, 4 dari menara.

## 7. Gaya visual dan suara

- Kartun lucu bergaris tepi cokelat tua tebal, warna hangat, bayangan lembut.
- Latar ungu dan jingga senja yang pudar supaya karakter menonjol.
- Warna utama: krem `#FFF6E0`, tinta `#3A2418`, kuning `#E9A92F`, hijau toska `#2FA08C`, merah `#D8443C`.
- Huruf: Baloo 2 untuk judul, Nunito untuk teks.
- Musik kalimba per area, ditambah musik bos.

## 8. Tampilan dan gerak

- Judul: huruf melompat satu per satu, kamera bergerak pelan, serpihan kertas melayang.
- Datang ke tempat baru: layar terbuka dari lingkaran sambil menampilkan nama dunia.
- Teka-teki selesai: pita kain menyapu layar dengan konfeti. Bos muncul dengan bilah sinema, dan pukulan terakhir diperlambat.
- Semua pop-up berupa kertas buku tulis yang ditempel selotip, dan isinya masuk bergantian.
- Tombol mengempis saat ditekan. Tepi layar berdenyut merah saat nyawa tinggal satu.

## 9. Performa

Diukur di LDPlayer (900x1600, Android 14) dengan `flutter build apk --profile --dart-define=PERF=true`. Buka log dengan `adb logcat -s flutter` dan cari baris `[perf]`.

| Bagian | Sebelum | Sesudah |
|---|---|---|
| Menara, fps | 52-55 | 60 |
| Menara, waktu gambar per frame | 17-18 ms | sekitar 3 ms |
| Dunia teka-teki | - | 60 fps, sekitar 3 ms |

LDPlayer memakai GPU komputer, jadi HP murah tetap perlu dicoba langsung.

## 10. Yang masih kurang

1. **Belum dicoba di HP sungguhan**, terutama HP murah.
2. **Belum dicoba pemain baru.** Tes otomatis membuktikan teka-tekinya bisa selesai, bukan bahwa petunjuknya mudah dipahami.
3. **Musik babak kedua masih memakai lagu yang sudah ada.**
