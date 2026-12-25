// The world, built from small commands instead of ASCII so every puzzle
// measurement (heights, gaps, door rows) is explicit. Coordinates are tiles,
// y grows downward; a standing thing's y is the row of the floor under it.
import 'areas_next.dart';
import 'config.dart';
import 'world.dart';

class AreaBuilder {
  AreaBuilder(this.id, this.w, this.h, {required this.bg, required this.music, this.back = false}) : tiles = List.filled(w * h, 0);
  final String id;
  final int w, h;
  final String bg;
  final int music;
  final bool back;
  final List<int> tiles;
  final List<Ent> ents = [];
  final List<Room> rooms = [];

  AreaBuilder fill(int x0, int y0, int x1, int y1, [int v = tWood]) {
    for (var y = y0; y <= y1; y++) {
      for (var x = x0; x <= x1; x++) {
        if (x >= 0 && x < w && y >= 0 && y < h) tiles[y * w + x] = v;
      }
    }
    return this;
  }

  AreaBuilder ground(int x0, int x1, int top) => fill(x0, top, x1, h - 1);
  AreaBuilder clear(int x0, int y0, int x1, int y1) => fill(x0, y0, x1, y1, 0);
  AreaBuilder ledge(int x0, int x1, int y) => fill(x0, y, x1, y, tLedge);
  AreaBuilder ink(int x0, int x1, int top, [int depth = 2]) => fill(x0, top, x1, top + depth - 1, tInk);

  void e(String type, double x, double y, {double w = 1, double h = 0, bool thick = false, bool pen = false, double need = 0, double gap = 0, double range = 0, String link = '', String kind = '', String who = '', String to = '', String label = '', String text = '', String fanDir = '', double? x0, double? x1, double period = 0, double onFor = 0, double phase = 0, int tint = -1}) {
    ents.add(
      Ent('$id:${ents.length}', type, x, y)
        ..w = w
        ..h = h
        ..thick = thick
        ..pen = pen
        ..need = need
        ..gap = gap
        ..range = range
        ..link = link
        ..kind = kind
        ..who = who
        ..to = to
        ..label = label
        ..text = text
        ..fanDir = fanDir
        ..x0 = x0
        ..x1 = x1
        ..period = period
        ..onFor = onFor
        ..phase = phase
        ..tint = tint,
    );
  }

  void room(int x0, int x1, double sx, double sy, String name) => rooms.add(Room(x0, x1, sx, sy, name));

  void gems(List<(double, double)> list) {
    for (final (x, y) in list) {
      e('gem', x, y);
    }
  }
}

AreaBuilder _kampung() {
  final b = AreaBuilder('kampung', 72, 16, bg: 'BG_KAMPUNG', music: 0);
  b.ground(0, 71, 12).fill(0, 0, 0, 15).fill(71, 0, 71, 15);
  b.e('start', 3, 12);
  b.e('kusut', 8, 9);
  b.e('hint', 4, 12, text: 'Geser tuas untuk berjalan, tombol kuning untuk lompat.');
  b.e('crayon', 11, 10, h: 2);
  b.e('hint', 9, 12, text: 'Tahan Skill 1 di depan krayon untuk menyerut!');
  b.e('meet', 14, 12, who: 'hapus');
  b.e('hint', 16, 12, text: 'Tombol Swap mengganti karakter. Hapus bisa menghapus coretan.');
  b.e('wall', 19, 9, h: 3);
  b.e('hint', 21, 12, text: 'Biarkan Hapus diam, lalu lompat ke atasnya dengan Raut. Boing!');
  b.fill(23, 9, 28, 11);
  b.e('meet', 26, 9, who: 'pustaka');
  b.e('hint', 29, 12, text: 'Pustaka: Skill 1 untuk membentang jadi jembatan. Pita merah memanggil teman.');
  b.ink(31, 33, 12, 2);
  b.e('checkpoint', 37, 12);
  b.e('shop', 41, 12);
  b.e('gate', 47, 12, to: 'hutan', label: 'Hutan Krayon');
  b.e('gate', 54, 12, to: 'lembah', label: 'Lembah Coretan');
  b.e('gate', 61, 12, to: 'tebing', label: 'Tebing Buku');
  b.e('fold', 67, 12, to: 'kampung_back', label: 'Lipatan');
  b.e('home', 44, 12);
  b.gems([(6, 10), (16, 10), (25, 7), (27, 7), (35, 10), (44, 9), (51, 10), (58, 10), (65, 10)]);
  return b;
}

AreaBuilder _kampungBack() {
  final b = AreaBuilder('kampung_back', 26, 12, bg: 'BG_KAMPUNG', music: 0, back: true);
  b.ground(0, 25, 9).fill(0, 0, 0, 11).fill(25, 0, 25, 11);
  b.e('fold', 3, 9, to: 'kampung', label: 'Kembali');
  b.ledge(7, 9, 7).ledge(12, 14, 6);
  b.e('wall', 18, 6, h: 3, pen: true);
  b.gems([(8, 6), (13, 5), (20, 8), (21, 8), (22, 8), (23, 8)]);
  return b;
}

AreaBuilder _hutan() {
  final b = AreaBuilder('hutan', 112, 16, bg: 'BG_HUTAN', music: 1);
  b.ground(0, 111, 12).fill(0, 0, 0, 15).fill(111, 0, 111, 15);
  b.e('gate', 2, 12, to: 'kampung', label: 'Kampung');
  b.e('start', 4, 12);
  // R1: open forest, serut and pour lessons.
  b.e('crayon', 9, 10, h: 2);
  b.e('enemy', 13, 12, kind: 'krayon_nakal', x0: 11, x1: 17);
  b.e('fold', 15, 12, to: 'hutan_back', label: 'Lipatan');
  b.e('hint', 17, 12, text: 'Krayon tebal butuh perut kosong. Skill 2: tuang serutan jadi gundukan.');
  b.e('crayon', 20, 9, h: 3, thick: true);
  // R2: heavy switch (weight 5) and the clip door.
  b.room(24, 42, 25, 12, 'Saklar Berat');
  b.e('crayon', 27, 10, h: 2);
  b.e('switch', 31, 12, w: 2, need: 5, link: 'h1');
  b.e('hint', 30, 12, text: 'Saklar butuh berat 5. Raut berat 3 + serutan. Hapus bisa naik ke kepalanya.');
  b.fill(38, 0, 38, 8);
  b.e('door', 38, 9, h: 3, link: 'h1');
  b.e('hint', 36, 12, text: 'Pintu menutup saat saklar kosong, kecuali ada teman yang mengganjal.');
  b.gems([(34, 10), (40, 10)]);
  // R3: ink lake, mound + bridge (Jembatan Serap).
  b.room(44, 62, 45, 12, 'Danau Kecil');
  b.e('crayon', 47, 10, h: 2);
  b.fill(48, 8, 50, 8);
  b.e('warga', 49, 8, who: 'peniti');
  b.ink(52, 56, 12, 2);
  b.e('hint', 50, 12, text: 'Tuang serutan ke tinta jadi pulau. Pustaka bisa membentang dari sana.');
  b.e('enemy', 59, 12, kind: 'tetes', x0: 58, x1: 61);
  b.gems([(54, 9), (55, 9)]);
  // R4: clips, paper ball and a 2-tile step.
  b.room(64, 86, 65, 12, 'Jalan Jepit');
  b.e('enemy', 68, 12, kind: 'jepit');
  b.e('enemy', 71, 12, kind: 'jepit');
  b.e('hint', 66, 12, text: 'Jepit hanya terbuka kalau diinjak Raut yang berat.');
  b.e('enemy', 75, 12, kind: 'kertas_lecek', x0: 73, x1: 79);
  b.fill(80, 10, 86, 11);
  b.e('hint', 77, 12, text: 'Jepret kertas lecek dengan Pustaka, ia jadi pijakan.');
  b.gems([(83, 9), (84, 9)]);
  b.e('crayon', 88, 9, h: 3, thick: true);
  b.e('checkpoint', 90, 12);
  // Boss arena.
  b.room(92, 110, 93, 12, 'Arena Raja Krayon');
  b.e('boss', 106, 12, kind: 'raja');
  b.e('exit', 108, 12, to: 'kampung', label: 'Kampung');
  return b;
}

AreaBuilder _hutanBack() {
  final b = AreaBuilder('hutan_back', 26, 12, bg: 'BG_HUTAN', music: 1, back: true);
  b.ground(0, 25, 9).fill(0, 0, 0, 11).fill(25, 0, 25, 11);
  b.e('fold', 2, 9, to: 'hutan', label: 'Kembali');
  b.e('crayon', 10, 7, h: 2);
  b.e('warga', 20, 9, who: 'klip');
  b.e('wall', 15, 6, h: 3, pen: true);
  b.gems([(6, 7), (13, 7), (17, 8), (22, 8)]);
  return b;
}

AreaBuilder _lembah() {
  final b = AreaBuilder('lembah', 122, 16, bg: 'BG_LEMBAH', music: 2);
  b.ground(0, 121, 12).fill(0, 0, 0, 15).fill(121, 0, 121, 15);
  b.e('gate', 2, 12, to: 'kampung', label: 'Kampung');
  b.e('start', 4, 12);
  b.e('enemy', 10, 12, kind: 'cakar_ayam', x0: 7, x1: 14);
  b.e('wall', 16, 9, h: 3);
  b.e('hint', 15, 12, text: 'Hapus menyusut setiap menghapus. Skill 2 memungut remahnya kembali.');
  b.e('enemy', 20, 12, kind: 'cakar_ayam', x0: 18, x1: 24);
  b.e('fold', 22, 12, to: 'lembah_back', label: 'Lipatan');
  // R2: double wall and a 5-tile cliff.
  b.room(26, 44, 27, 12, 'Tembok Ganda');
  b.e('wall', 30, 9, h: 3);
  b.e('crayon', 34, 10, h: 2);
  b.fill(40, 7, 52, 11);
  b.e('hint', 37, 12, text: 'Tebing 5 kotak. Pantulan Hapus besar 5, sedang 4. Gundukan menambah 1.');
  b.e('warga', 50, 7, who: 'paku');
  b.gems([(42, 6), (44, 6)]);
  // R3: seesaw ruler.
  b.room(54, 72, 55, 12, 'Jungkit');
  b.e('ruler', 60, 12);
  b.e('hint', 56, 12, text: 'Hapus duduk di ujung kanan, Raut melompat ke ujung kiri. Jungkit!');
  b.fill(64, 6, 72, 6);
  b.e('switch', 67, 6, w: 2, need: 1, link: 'l1');
  b.fill(73, 0, 73, 4);
  b.e('door', 73, 9, h: 3, link: 'l1');
  b.fill(73, 6, 73, 8, 0);
  b.gems([(65, 5), (70, 5)]);
  // R4: crawl gap under a raised door, hole punch.
  b.room(76, 98, 77, 12, 'Celah Sempit');
  b.e('wall', 79, 9, h: 3);
  b.e('wall', 82, 9, h: 3);
  b.fill(87, 0, 87, 8);
  b.e('door', 87, 9, h: 3, link: 'l2', gap: 0.66);
  b.e('hint', 85, 12, text: 'Hanya Hapus kecil yang muat di celah bawah pintu.');
  b.e('switch', 90, 12, w: 2, need: 1, link: 'l2');
  b.e('enemy', 95, 12, kind: 'pelubang');
  b.e('hint', 92, 12, text: 'Peluru Pelubang memantul dari badan Hapus.');
  b.e('checkpoint', 100, 12);
  b.room(102, 120, 103, 12, 'Arena Cakar Ayam');
  b.e('boss', 116, 12, kind: 'cakar_raksasa');
  b.e('exit', 118, 12, to: 'kampung', label: 'Kampung');
  return b;
}

AreaBuilder _lembahBack() {
  final b = AreaBuilder('lembah_back', 26, 12, bg: 'BG_LEMBAH', music: 2, back: true);
  b.ground(0, 25, 9).fill(0, 0, 0, 11).fill(25, 0, 25, 11);
  b.e('fold', 2, 9, to: 'lembah', label: 'Kembali');
  b.e('wall', 9, 6, h: 3);
  b.e('warga', 20, 9, who: 'karet');
  b.e('enemy', 14, 9, kind: 'cakar_ayam', x0: 12, x1: 17);
  b.gems([(6, 8), (11, 8), (18, 7), (22, 8)]);
  return b;
}

AreaBuilder _tebing() {
  final b = AreaBuilder('tebing', 98, 20, bg: 'BG_TEBING', music: 3);
  b.ground(0, 97, 16).fill(0, 0, 0, 19).fill(97, 0, 97, 19);
  b.e('gate', 2, 16, to: 'kampung', label: 'Kampung');
  b.e('start', 4, 16);
  // R1: fan wind, Raut shields the others (Tameng Angin).
  b.room(7, 28, 8, 16, 'Kipas Meja');
  b.e('crayon', 10, 14, h: 2);
  b.e('fan', 26, 16, fanDir: 'left', range: 15);
  b.e('hint', 12, 16, text: 'Angin mendorong yang ringan. Raut berat 4 menahan angin; berjalanlah di belakangnya.');
  b.gems([(18, 14), (22, 14)]);
  // R2: chasm, Pantul Layang and a lift bridge.
  b.room(30, 56, 31, 16, 'Jurang Halaman');
  b.fill(30, 8, 32, 8);
  b.e('warga', 31, 8, who: 'tutup');
  b.e('fan', 34, 16, fanDir: 'up', range: 9);
  b.clear(38, 16, 49, 17).ink(38, 49, 18, 2);
  b.e('hint', 33, 16, text: 'Pustaka memantul di Hapus lalu tahan lompat untuk melayang jauh.');
  b.e('switch', 53, 16, w: 2, need: 1, link: 't1');
  b.e('lift', 38, 16, w: 12, link: 't1');
  b.e('hint', 52, 16, text: 'Saklar ini menurunkan jembatan penggaris untuk teman.');
  b.gems([(40, 12), (43, 11), (46, 12)]);
  // R3: climbing book ledges.
  b.e('enemy', 60, 16, kind: 'kertas_lecek', x0: 57, x1: 63);
  b.ledge(64, 66, 14).ledge(67, 69, 12).ledge(70, 72, 10);
  b.fill(73, 8, 96, 15);
  b.e('hint', 64, 16, text: 'Hapus memanjat lebih dulu, lalu panggil teman dengan pita.');
  b.gems([(65, 13), (68, 11), (71, 9)]);
  b.e('checkpoint', 76, 8);
  b.room(79, 96, 80, 8, 'Arena Kutu Buku');
  b.ledge(84, 86, 5).ledge(90, 92, 5).ledge(87, 89, 3);
  b.e('boss', 93, 6, kind: 'kutu_buku');
  b.e('exit', 95, 8, to: 'kampung', label: 'Kampung');
  b.gems([(85, 4), (91, 4), (88, 2)]);
  return b;
}

AreaBuilder _tebingBack() {
  final b = AreaBuilder('tebing_back', 26, 14, bg: 'BG_TEBING', music: 3, back: true);
  b.ground(0, 25, 11).fill(0, 0, 0, 13).fill(25, 0, 25, 13);
  b.e('fold', 2, 11, to: 'tebing', label: 'Kembali');
  b.ledge(7, 9, 9).ledge(11, 13, 7).ledge(15, 17, 5);
  b.fill(19, 5, 24, 10);
  b.e('warga', 22, 5, who: 'jepitan');
  b.gems([(8, 8), (12, 6), (16, 4), (20, 4)]);
  return b;
}

const Map<String, AreaBuilder Function()> _builders = {
  'kampung': _kampung,
  'kampung_back': _kampungBack,
  'hutan': _hutan,
  'hutan_back': _hutanBack,
  'lembah': _lembah,
  'lembah_back': _lembahBack,
  'tebing': _tebing,
  'tebing_back': _tebingBack,
  ...nextBuilders,
};

/// Fresh, unmodified copy of an area. The run keeps its own mutable copy.
AreaBuilder buildArea(String id) => _builders[id]!();

final List<String> areaIds = _builders.keys.toList();
