// Core numbers from the GDD, in tiles and seconds.
import 'dart:ui';

const double gravity = 32;
const List<String> order = ['raut', 'hapus', 'pustaka'];

class CharDef {
  const CharDef(this.name, this.speed, this.jump, this.w, this.h, this.baseWeight, this.color, this.art);
  final String name;
  final double speed, jump, w, h;
  final int baseWeight;
  final Color color;
  final double art;
}

const Map<String, CharDef> charDefs = {
  'raut': CharDef('Raut', 4, 1.3, 0.86, 0.92, 3, Color(0xFFE9A92F), 1.22),
  'hapus': CharDef('Hapus', 5.5, 2.2, 0.74, 0.9, 1, Color(0xFFF2A0A8), 1.18),
  'pustaka': CharDef('Pustaka', 5, 1.85, 0.7, 0.92, 1, Color(0xFF2FA08C), 1.18),
};

// Hapus: three sizes share the same frames at 100/80/60 %.
const List<double> hapusScale = [1, 0.8, 0.6];
const List<double> hapusBounce = [5.15, 4.15, 3.15];
const double rautBounceFactor = 0.6;

const double glideFall = 2; // tiles per second while gliding
const double glideTime = 2.5;
const double glideTimePlus = 4;
const int bridgeLen = 4;
const int bridgeLenPlus = 6;
const double bridgeMaxWeight = 5;
const double callRange = 8;
const int maxHearts = 5;
const double wetTime = 5;

// Tile codes in an area grid.
const int tEmpty = 0;
const int tWood = 1;
const int tLedge = 2; // one-way book ledge
const int tBeam = 3; // ruler beam: solid only in the top 0.3 of the cell
const int tInk = 4;
const int tMound = 5; // poured shavings, solid

const Map<String, String> areaNames = {
  'kampung': 'Kampung Kotak Pensil',
  'hutan': 'Hutan Krayon',
  'lembah': 'Lembah Coretan',
  'tebing': 'Tebing Buku',
  'lorong': 'Lorong Halaman',
  'gurun': 'Gurun Kipas',
  'danau': 'Danau Tinta',
  'kota': 'Kota Lampu',
  'laci': 'Kolong Laci',
  'akhir': 'Halaman Terakhir',
};

/// The second chapter, in the order it opens. Each has [roomsPerArea] puzzles.
const List<String> nextAreas = ['gurun', 'danau', 'kota', 'laci', 'akhir'];
const int roomsPerArea = 4;

const Map<String, String> areaMottos = {
  'kampung': 'Rumah semua alat tulis',
  'hutan': 'Serut, tuang, lalu lompat',
  'lembah': 'Semua coretan bisa dihapus',
  'tebing': 'Di atas sini anginnya kencang',
  'lorong': 'Lima pintu, lima dunia baru',
  'gurun': 'Anginnya bernapas. Tunggu jedanya.',
  'danau': 'Jangan berdiri terlalu lama',
  'kota': 'Terang membuka, gelap juga membuka',
  'laci': 'Dengarkan iramanya',
  'akhir': 'Setiap warna punya pemiliknya',
};

class AbilityDef {
  const AbilityDef(this.name, this.text, this.icon);
  final String name, text, icon;
}

const Map<String, AbilityDef> abilityDefs = {
  'tangki': AbilityDef('Tangki Dalam', 'Perut Raut kini muat 3 serutan. Berat sampai 6.', 'tangki_dalam'),
  'sisiBiru': AbilityDef('Sisi Biru', 'Hapus kini bisa menghapus coretan pulpen dan tinta.', 'sisi_biru'),
  'halaman': AbilityDef('Halaman Tambahan', 'Melayang 4 detik dan jembatan 6 kotak.', 'halaman_tambahan'),
};

const List<(String, int)> stickerDefs = [
  ('star', 3), ('heart', 3), ('moon', 4), ('sun', 4), ('rainbow', 6), ('cat', 5), ('dog', 5), ('flower', 3),
  ('leaf', 3), ('mushroom', 4), ('rocket', 7), ('crown', 8), ('cherry', 4), ('lightning', 5), ('cloud', 3),
  ('fish', 4), ('bird', 4), ('music', 5), ('smile', 3), ('diamond', 8), ('clover', 6), ('apple', 3),
  ('ghost', 5), ('planet', 7), ('dino', 7), ('bee', 4), ('pizza', 5), ('donut', 5), ('balloon', 4), ('anchor', 6),
];

const Map<String, String> wargaNames = {
  'klip': 'Klip', 'peniti': 'Peniti', 'karet': 'Karet', 'paku': 'Paku', 'tutup': 'Tutup', 'jepitan': 'Jepitan',
};

const Map<String, (String, String)> pageDefs = {
  'hutan': ('Halaman Pertama', 'Naya menggambar rumah dengan krayon merah. Ia tertawa saat atapnya miring.'),
  'lembah': ('Halaman Kedua', 'Coretan pertama Naya memenuhi satu halaman penuh. Tidak ada yang salah, semuanya percobaan.'),
  'tebing': ('Halaman Ketiga', 'Naya pernah menggambar langit di atas tumpukan buku. Ia bilang, dari atas semuanya kelihatan baik-baik saja.'),
};
