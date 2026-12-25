// The second chapter: a hall with five doors, and five worlds of four puzzle
// rooms each. Every room is drawn from its own left edge, so its numbers can
// be read on their own. test/puzzle_test.dart plays every room to its end.
import 'areas.dart';
import 'config.dart';

const int _floor = 12;
const int _height = 18;
const int _corridor = 5;

/// A puzzle room: how wide it is and what it builds from its left edge [x].
class _Room {
  const _Room(this.name, this.width, this.build);
  final String name;
  final int width;
  final void Function(AreaBuilder b, int x) build;
}

AreaBuilder _area(String id, int music, List<_Room> rooms) {
  const lead = 8;
  final width = lead + rooms.fold<int>(0, (sum, r) => sum + r.width + _corridor) + 14;
  final b = AreaBuilder(id, width, _height, bg: 'NEXT_BG', music: music);
  b.ground(0, width - 1, _floor).fill(0, 0, 0, _height - 1).fill(width - 1, 0, width - 1, _height - 1);
  b.e('gate', 2, 12, to: 'lorong', label: 'Lorong');
  b.e('start', 4, 12);
  var x = lead;
  for (final (i, r) in rooms.indexed) {
    b.room(x, x + r.width - 1, x + 1, 12, r.name);
    r.build(b, x);
    x += r.width;
    // The step out of each room is where the trio regroups and saves.
    b.gems([(x + 0.0, 11)]);
    b.e('checkpoint', x + 2, 12, kind: '${i + 1}');
    x += _corridor;
  }
  b.e('chest', x + 1, 12);
  b.e('tower-gate', x + 5, 12, to: id, label: 'Menara ${areaNames[id]}');
  b.e('gate', x + 10, 12, to: 'lorong', label: 'Lorong');
  return b;
}

/// Wood from the top of the map down to row [y1]: nobody jumps over it.
void _curtain(AreaBuilder b, int x0, int x1, int y1) => b.fill(x0, 0, x1, y1);

// ---------------------------------------------------------------- the hall

AreaBuilder _lorong() {
  final b = AreaBuilder('lorong', 48, 16, bg: 'BG_KAMPUNG', music: 0);
  b.ground(0, 47, 12).fill(0, 0, 0, 15).fill(47, 0, 47, 15);
  b.e('gate', 2, 12, to: 'kampung', label: 'Kampung');
  b.e('start', 4, 12);
  b.e('hint', 5, 12, text: 'Setiap pintu menyimpan empat teka-teki. Selesaikan semuanya untuk membuka pintu berikutnya.');
  b.e('checkpoint', 6, 12);
  for (final (i, id) in nextAreas.indexed) {
    b.e('gate', 11.0 + i * 7, 12, to: id, label: areaNames[id]!);
  }
  b.gems([(8, 10), (15, 9), (22, 9), (29, 9), (36, 9), (43, 10)]);
  return b;
}

// ---------------------------------------------------------------- Gurun Kipas: weight and wind

AreaBuilder _gurun() => _area('gurun', 1, [
  _Room('Kardus Rapuh', 20, (b, x) {
    // Only something heavy opens the way under the wall.
    _curtain(b, x + 10, x + 11, 13);
    b.clear(x + 6, 12, x + 8, 15).clear(x + 6, 14, x + 15, 15).clear(x + 13, 12, x + 16, 15);
    b.fill(x + 14, 15, x + 14, 15).fill(x + 15, 14, x + 15, 15).fill(x + 16, 13, x + 16, 15);
    b.e('plat', x + 6, 12, w: 3, kind: 'fragile', need: 3);
    b.e('hint', x + 3, 12, text: 'Kardus ini kuat menahan yang ringan. Yang berat? Coba saja.');
    b.gems([(x + 10, 16), (x + 11, 16)]);
  }),
  _Room('Angin Bernapas', 22, (b, x) {
    b.ink(x + 8, x + 11, 12);
    b.e('fan', x + 20, 12, fanDir: 'left', range: 14, period: 3.6, onFor: 1.8);
    b.e('hint', x + 4, 12, text: 'Kipasnya meniup lalu berhenti. Jembatan tidak ikut tertiup, tapi yang melayang iya.');
    b.gems([(x + 9, 9), (x + 10, 9)]);
  }),
  _Room('Rem Angin', 25, (b, x) {
    b.fill(x + 12, 11, x + 24, 11).ink(x + 10, x + 11, 12);
    b.e('switch', x + 5, 12, w: 2, need: 4, link: 'g3');
    b.e('fan', x + 21, 11, fanDir: 'left', range: 16, link: 'g3', kind: 'stop');
    b.e('switch', x + 17, 11, w: 2, need: 1, link: 'g3');
    b.e('hint', x + 4, 12, text: 'Saklar berat ini mematikan kipas selama ditekan. Butuh 4: Raut saja kurang.');
    b.e('enemy', x + 14, 11, kind: 'debu', x0: x + 13.0, x1: x + 15.0);
    b.gems([(x + 19, 10)]);
  }),
  _Room('Cerobong Angin', 25, (b, x) {
    b.fill(x + 12, 4, x + 22, 9);
    b.e('switch', x + 5, 12, w: 2, need: 3, link: 'g4');
    b.e('fan', x + 9, 12, fanDir: 'up', range: 13, link: 'g4', kind: 'go');
    b.e('door', x + 12, 10, h: 2, link: 'g4b');
    b.e('switch', x + 16, 4, w: 2, need: 1, link: 'g4b');
    b.e('hint', x + 4, 12, text: 'Kipas ini baru menyala kalau saklarnya ditekan. Siapa yang bisa terbang di atasnya?');
    b.e('enemy', x + 20, 3, kind: 'capung', x0: x + 19.0, x1: x + 21.0);
    b.gems([(x + 14, 4), (x + 17, 12), (x + 19, 12)]);
  }),
]);

// ---------------------------------------------------------------- Danau Tinta: things that sink and things that bounce

AreaBuilder _danau() => _area('danau', 2, [
  _Room('Kertas Isap', 22, (b, x) {
    b.ink(x + 5, x + 18, 12);
    for (final dx in [7, 11, 15]) {
      b.e('plat', x + dx + 0.0, 12, w: 2, kind: 'sink');
    }
    b.e('enemy', x + 13, 13, kind: 'hiu', period: 3.4, onFor: 1.2);
    b.e('hint', x + 3, 12, text: 'Kertas isap tenggelam kalau diinjak terlalu lama. Yang berat tenggelam lebih cepat.');
    b.gems([(x + 8, 10), (x + 12, 10), (x + 16, 10)]);
  }),
  _Room('Pantulan Ubur-ubur', 23, (b, x) {
    b.fill(x + 12, 8, x + 18, 9).ink(x + 6, x + 11, 12);
    b.e('enemy', x + 7, 10.9, kind: 'ubur', range: 0.3);
    b.e('door', x + 12, 10, h: 2, link: 'd2');
    b.e('lift', x + 6, 12, w: 6, link: 'd2');
    b.e('switch', x + 15, 8, w: 2, need: 1, link: 'd2');
    b.e('hint', x + 4, 12, text: 'Kepala Ubur Tinta empuk sekali. Badannya tidak.');
    b.gems([(x + 9, 7), (x + 13, 7), (x + 15, 12)]);
  }),
  _Room('Pulau Serutan', 21, (b, x) {
    b.e('crayon', x + 5, 11, h: 1);
    b.e('crayon', x + 8, 11, h: 1);
    b.ink(x + 11, x + 16, 12);
    b.e('hint', x + 4, 12, text: 'Danau ini selebar enam kotak, jembatan Pustaka cuma empat. Serutan mengapung lho.');
    b.gems([(x + 13, 9), (x + 15, 9)]);
  }),
  _Room('Tangga Ubur-ubur', 25, (b, x) {
    b.fill(x + 13, 3, x + 22, 9).ledge(x + 8, x + 10, 7);
    b.e('enemy', x + 5, 10.9, kind: 'ubur', range: 0.3);
    b.e('enemy', x + 11.4, 6.1, kind: 'ubur', range: 0.2);
    b.e('wall', x + 15, 0, h: 3);
    b.e('switch', x + 18, 3, w: 2, need: 1, link: 'd4');
    b.e('door', x + 13, 10, h: 2, link: 'd4');
    b.e('hint', x + 4, 12, text: 'Naik lewat dua kepala. Di atas ada coretan, jadi pikirkan siapa yang ikut naik.');
    b.gems([(x + 9, 5), (x + 16, 12), (x + 18, 12)]);
  }),
]);

// ---------------------------------------------------------------- Kota Lampu: two worlds, one lamp

AreaBuilder _kota() => _area('kota', 3, [
  _Room('Saklar Lampu', 23, (b, x) {
    b.ink(x + 7, x + 11, 12).ink(x + 16, x + 20, 12);
    b.e('lamp', x + 5, 12);
    b.e('plat', x + 8, 12, w: 3, kind: 'light');
    b.e('lamp', x + 13, 12);
    b.e('plat', x + 17, 12, w: 3, kind: 'dark');
    b.e('hint', x + 3, 12, text: 'Kuning padat saat terang, ungu padat saat gelap. Injak saklar untuk mengganti lampu.');
    b.gems([(x + 9, 9), (x + 18, 9)]);
  }),
  _Room('Ular Colokan', 23, (b, x) {
    _curtain(b, x + 7, x + 9, 10);
    b.ink(x + 12, x + 16, 12);
    b.e('lamp', x + 5, 12);
    b.e('enemy', x + 8, 12, kind: 'colokan');
    b.e('plat', x + 13, 12, w: 3, kind: 'light');
    b.e('lamp', x + 19, 12);
    b.e('hint', x + 3, 12, text: 'Ular Colokan menyetrum saat terang dan tidur saat gelap. Tapi pijakannya butuh terang...');
    b.gems([(x + 11, 11), (x + 14, 9)]);
  }),
  _Room('Lampu Kedip', 23, (b, x) {
    b.ink(x + 5, x + 9, 12).ink(x + 14, x + 18, 12);
    b.e('bulb', x + 11, 7, x0: x + 0.0, x1: x + 22.0);
    b.e('plat', x + 6, 12, w: 3, kind: 'dark');
    b.e('plat', x + 15, 12, w: 3, kind: 'light');
    b.e('hint', x + 3, 12, text: 'Lampu ini berganti setiap kali kamu ganti teman. Hitung gantinya!');
    b.gems([(x + 7, 9), (x + 16, 9)]);
  }),
  _Room('Gardu Listrik', 24, (b, x) {
    b.ink(x + 7, x + 10, 12);
    _curtain(b, x + 16, x + 19, 10);
    b.e('lamp', x + 5, 12);
    b.e('plat', x + 8, 12, w: 2, kind: 'light');
    b.e('switch', x + 13, 12, w: 2, need: 4, link: 'k4');
    b.e('enemy', x + 17, 12, kind: 'colokan');
    b.e('door', x + 19, 11, h: 1, link: 'k4');
    b.e('switch', x + 21, 12, w: 2, need: 1, link: 'k4');
    b.e('hint', x + 3, 12, text: 'Raut butuh terang untuk menyeberang, ular butuh gelap untuk tidur. Siapa yang terakhir di saklar?');
    b.gems([(x + 8, 9), (x + 12, 9)]);
  }),
]);

// ---------------------------------------------------------------- Kolong Laci: rhythm and machines

AreaBuilder _laci() => _area('laci', 1, [
  _Room('Laci Berirama', 23, (b, x) {
    b.fill(x + 15, 8, x + 21, 11).ink(x + 6, x + 14, 12);
    b.e('plat', x + 7, 11, w: 2, kind: 'drawer', period: 3.6, onFor: 2.4);
    b.e('plat', x + 10, 10, w: 2, kind: 'drawer', period: 3.6, onFor: 2.4, phase: 2.7);
    b.e('plat', x + 13, 9, w: 2, kind: 'drawer', period: 3.6, onFor: 2.4, phase: 1.8);
    b.e('hint', x + 3, 12, text: 'Laci bergetar sebelum menutup. Naik satu per satu mengikuti iramanya.');
    b.gems([(x + 8, 9), (x + 11, 8), (x + 14, 7)]);
  }),
  _Room('Brankas Kancing', 23, (b, x) {
    b.e('crayon', x + 5, 10, h: 2);
    b.e('switch', x + 8, 12, w: 2, need: 4, link: 'l2a');
    b.fill(x + 11, 9, x + 12, 9);
    b.e('switch', x + 11, 9, w: 2, need: 1, link: 'l2b');
    for (final (dx, link) in [(14, 'l2a'), (16, 'l2b')]) {
      _curtain(b, x + dx, x + dx, 8);
      b.e('door', x + dx + 0.0, 9, h: 3, link: link);
    }
    b.e('switch', x + 19, 12, w: 2, need: 1, link: 'l2a');
    b.e('switch', x + 19, 12, w: 2, need: 1, link: 'l2b');
    b.e('hint', x + 4, 12, text: 'Dua pintu, dua saklar, tiga teman. Kepala Raut bisa jadi tangga.');
    b.gems([(x + 12, 8), (x + 18, 10)]);
  }),
  _Room('Jungkit Layang', 28, (b, x) {
    b.e('ruler', x + 7, 12);
    b.fill(x + 11, 6, x + 13, 6).ink(x + 11, x + 22, 12);
    b.e('switch', x + 25, 12, w: 2, need: 1, link: 'l3');
    b.e('lift', x + 11, 12, w: 12, link: 'l3');
    b.e('hint', x + 4, 12, text: 'Satu duduk di ujung kanan, Raut lompat ke ujung kiri. Lalu melayanglah sejauh mungkin.');
    b.gems([(x + 12, 5), (x + 16, 8), (x + 19, 9)]);
  }),
  _Room('Mesin Laci', 27, (b, x) {
    b.e('switch', x + 5, 12, w: 2, need: 3, link: 'l4');
    _curtain(b, x + 9, x + 9, 8);
    b.e('door', x + 9, 9, h: 3, link: 'l4');
    b.e('switch', x + 11, 12, w: 2, need: 2, link: 'l4');
    b.ink(x + 14, x + 20, 12);
    b.e('plat', x + 15, 12, w: 2, kind: 'drawer', period: 3.6, onFor: 2.2);
    b.e('plat', x + 18, 12, w: 2, kind: 'drawer', period: 3.6, onFor: 2.2, phase: 1.8);
    _curtain(b, x + 23, x + 24, 10);
    b.e('enemy', x + 23, 12, kind: 'stapler', period: 2.6, onFor: 1.1);
    b.e('hint', x + 4, 12, text: 'Raut menahan pintu dari sini. Dari sana, butuh berat dua teman. Awas rahang Stapler!');
    b.gems([(x + 15, 10), (x + 19, 10)]);
  }),
]);

// ---------------------------------------------------------------- Halaman Terakhir: colours with an owner

AreaBuilder _akhir() => _area('akhir', 2, [
  _Room('Milik Siapa?', 21, (b, x) {
    b.ink(x + 5, x + 15, 12);
    for (final dx in [6, 10, 14]) {
      b.e('plat', x + dx + 0.0, 12, w: 2, kind: 'color', tint: 0);
    }
    b.e('plat', x + 8, 11, kind: 'color', tint: 1);
    b.e('plat', x + 12, 11, kind: 'color', tint: 1);
    b.e('plat', x + 8, 12, w: 2, kind: 'color', tint: 2);
    b.e('plat', x + 12, 12, w: 2, kind: 'color', tint: 2);
    b.e('hint', x + 3, 12, text: 'Segitiga kuning milik Raut, bulat merah muda milik Hapus, kotak toska milik Pustaka.');
    b.gems([(x + 10, 8), (x + 13, 9)]);
  }),
  _Room('Pintu Warna', 28, (b, x) {
    for (final (dx, tint, need, link) in [(8, 0, 2.0, 'a2a'), (14, 1, 4.0, 'a2b'), (20, 2, 4.0, 'a2c')]) {
      _curtain(b, x + dx, x + dx, 8);
      b.e('door', x + dx + 0.0, 9, h: 3, link: link, tint: tint);
      b.e('switch', x + dx + 2.0, 12, w: 2, need: need, link: link);
    }
    b.e('hint', x + 4, 12, text: 'Pintu berwarna hanya menghalangi pemilik warnanya. Yang lain lewat begitu saja.');
    b.gems([(x + 12, 10), (x + 18, 10), (x + 24, 10)]);
  }),
  _Room('Tiga Krayon', 26, (b, x) {
    b.fill(x + 7, 9, x + 8, 9).fill(x + 13, 7, x + 14, 7).fill(x + 18, 10, x + 19, 11);
    b.e('key', x + 7, 9, tint: 1, link: 'a3');
    b.e('key', x + 14, 7, tint: 2, link: 'a3');
    b.e('key', x + 19, 10, tint: 0, link: 'a3');
    _curtain(b, x + 22, x + 22, 8);
    b.e('door', x + 22, 9, h: 3, link: 'a3', kind: 'sketch');
    b.e('hint', x + 4, 12, text: 'Pintu ini belum diwarnai. Setiap krayon hanya mau diambil pemilik warnanya.');
  }),
  _Room('Barisan Terakhir', 29, (b, x) {
    _curtain(b, x + 6, x + 6, 8);
    b.e('door', x + 6, 9, h: 3, link: 'a4a', tint: 2);
    b.e('switch', x + 8, 12, w: 2, need: 4, link: 'a4a');
    b.ink(x + 13, x + 18, 12);
    b.e('plat', x + 15, 12, w: 2, kind: 'sink');
    b.fill(x + 19, 8, x + 26, 9);
    b.e('door', x + 19, 10, h: 2, link: 'a4b');
    b.e('switch', x + 22, 8, w: 2, need: 1, link: 'a4b');
    b.e('hint', x + 4, 12, text: 'Teka-teki terakhir memakai semuanya: berat, pantulan, layang, dan waktu.');
    b.gems([(x + 16, 5), (x + 20, 5), (x + 22, 12), (x + 24, 12)]);
  }),
]);

const Map<String, AreaBuilder Function()> nextBuilders = {
  'lorong': _lorong,
  'gurun': _gurun,
  'danau': _danau,
  'kota': _kota,
  'laci': _laci,
  'akhir': _akhir,
};
