# Prompt 60 gambar baru

Untuk game di [GDD_NEXT.md](GDD_NEXT.md). Prompt ditulis dalam bahasa Inggris karena hasil gambarnya biasanya lebih tepat.

## Cara pakai

1. Untuk tiap gambar, **lampirkan file referensi** yang tertulis di atas promptnya. Semuanya ada di `assets/images/`, kecuali yang tertulis sebagai hasil sebelumnya.
2. Salin satu kotak prompt, kirim ke GPT, dan minta ukuran yang tertulis.
3. Simpan sebagai **PNG** dengan nama file yang tertulis, ke folder `gambar_baru/` di proyek. Jangan langsung ke `assets/images/`, karena masih harus dipotong dan dibuatkan JSON.
4. Kalau hasilnya melenceng, balas: *"Same character and style as the reference, fix: ..."*. Kalau gerakannya berantakan, minta satu baris saja per gambar.

**Mulai dari 4 gambar uji dulu:** nomor 1, 11, 16, 36. Kalau gaya dan susunan kotaknya sudah cocok, baru lanjutkan sisanya.

**Periksa sebelum menyimpan:**

- Karakternya sama di semua kotak, dengan ukuran yang sama.
- Tidak ada gambar yang menempel ke tetangganya atau terpotong tepi.
- Tidak ada tulisan.
- Latarnya transparan atau hijau polos. Latar kotak-kotak abu-abu berarti transparansinya palsu; minta ulang dengan hijau polos.

Ukuran tiap kotak tidak perlu persis. Yang penting ada jarak kosong di antara gambar.

## Daftar cek

| No | File | Isi | Selesai |
|---|---|---|---|
| 1 | `bg_menara_gurun.png` | Latar Gurun Kipas | [x] |
| 2 | `mid_menara_gurun.png` | Lapisan tengah Gurun Kipas | [x] |
| 3 | `bg_menara_danau.png` | Latar Danau Tinta | [x] |
| 4 | `mid_menara_danau.png` | Lapisan tengah Danau Tinta | [x] |
| 5 | `bg_menara_kota.png` | Latar Kota Lampu | [x] |
| 6 | `mid_menara_kota.png` | Lapisan tengah Kota Lampu | [x] |
| 7 | `bg_menara_laci.png` | Latar Kolong Laci | [x] |
| 8 | `mid_menara_laci.png` | Lapisan tengah Kolong Laci | [x] |
| 9 | `bg_menara_akhir.png` | Latar Halaman Terakhir | [x] |
| 10 | `mid_menara_akhir.png` | Lapisan tengah Halaman Terakhir | [x] |
| 11 | `pijakan_gurun.png` | Pijakan Gurun Kipas | [x] |
| 12 | `pijakan_danau.png` | Pijakan Danau Tinta | [x] |
| 13 | `pijakan_kota.png` | Pijakan Kota Lampu | [x] |
| 14 | `pijakan_laci.png` | Pijakan Kolong Laci | [x] |
| 15 | `pijakan_akhir.png` | Pijakan Halaman Terakhir | [x] |
| 16 | `enemy_debu.png` | Debu Gulung | [x] |
| 17 | `enemy_capung.png` | Capung Kertas | [x] |
| 18 | `enemy_ubur.png` | Ubur Tinta | [x] |
| 19 | `enemy_hiu.png` | Hiu Pena | [x] |
| 20 | `enemy_ngengat.png` | Ngengat Kertas | [x] |
| 21 | `enemy_colokan.png` | Ular Colokan | [x] |
| 22 | `enemy_stapler.png` | Buaya Stapler | [x] |
| 23 | `enemy_kelereng.png` | Kelereng Nakal | [x] |
| 24 | `enemy_kembar.png` | Coret Kembar | [x] |
| 25 | `enemy_hampa.png` | Lubang Hampa | [x] |
| 26 | `boss_kipas_1.png` | Ratu Kipas: diam dan serang | [x] |
| 27 | `boss_kipas_2.png` | Ratu Kipas: kena dan kalah | [x] |
| 28 | `boss_gurita_1.png` | Gurita Stabilo: diam dan serang | [x] |
| 29 | `boss_gurita_2.png` | Gurita Stabilo: kena dan kalah | [x] |
| 30 | `boss_lampu_1.png` | Raja Lampu: diam dan serang | [x] |
| 31 | `boss_lampu_2.png` | Raja Lampu: kena dan kalah | [x] |
| 32 | `boss_laci_1.png` | Monster Laci: diam dan serang | [x] |
| 33 | `boss_laci_2.png` | Monster Laci: kena dan kalah | [x] |
| 34 | `boss_kusut_1.png` | Kusut Raksasa: marah | [x] |
| 35 | `boss_kusut_2.png` | Kusut Raksasa: selesai digambar | [x] |
| 36 | `raut_anim_menara_1.png` | Raut: lari dan jurus udara | [x] |
| 37 | `raut_anim_menara_2.png` | Raut: berubah jadi pijakan | [x] |
| 38 | `hapus_anim_menara_1.png` | Hapus: lari dan jurus udara | [x] |
| 39 | `hapus_anim_menara_2.png` | Hapus: berubah jadi pijakan | [x] |
| 40 | `pustaka_anim_menara_1.png` | Pustaka: lari dan jurus udara | [x] |
| 41 | `pustaka_anim_menara_2.png` | Pustaka: berubah jadi pijakan | [x] |
| 42 | `warga_c.png` | Kancing dan Kelereng Biru | [x] |
| 43 | `warga_d.png` | Baterai dan Prangko | [x] |
| 44 | `warga_e.png` | Lonceng dan Benang | [x] |
| 45 | `kusut_ombak.png` | Ombak coretan | [x] |
| 46 | `kusut_wajah.png` | Wajah Kusut mengejar | [x] |
| 47 | `fx_c.png` | Efek estafet | [x] |
| 48 | `fx_d.png` | Efek menara | [x] |
| 49 | `props_b.png` | Benda menara umum | [x] |
| 50 | `props_c.png` | Benda Gurun, Danau, Kota | [x] |
| 51 | `props_d.png` | Benda Laci dan Halaman Terakhir | [x] |
| 52 | `icons_b.png` | Ikon baru | [x] |
| 53 | `stickers_c.png` | Stiker C | [x] |
| 54 | `stickers_d.png` | Stiker D | [x] |
| 55 | `halaman_gurun.png` | Halaman Keempat | [x] |
| 56 | `halaman_danau.png` | Halaman Kelima | [x] |
| 57 | `halaman_kota.png` | Halaman Keenam | [x] |
| 58 | `halaman_laci.png` | Halaman Ketujuh | [x] |
| 59 | `tamat_art.png` | Gambar tamat | [x] |
| 60 | `title_menara.png` | Gambar judul baru | [x] |

## A. Latar menara

### 1. Latar Gurun Kipas

File: `bg_menara_gurun.png` · Ukuran: 1024x1536 (tegak) · Referensi: `bg_tebing`

```text
Cute 2D mobile game art, hand-painted cartoon style, thick uniform dark brown outline (#3A2418), soft cel shading, warm slightly muted colors, rounded chunky shapes, small expressive faces. Match the attached reference images exactly in style.

Tall vertical background for a climbing game: a desert of golden pencil-shaving dust on a giant study desk, cardboard cliffs, huge retro desk fans far away, warm sunset light, sand yellow and teal. Low contrast, hazy and slightly faded so characters in front stand out. The view goes from low at the bottom to high at the top. Top edge and bottom edge have similar soft plain colors so the image can repeat vertically. Fill the entire canvas, no characters, no text, no frame.
```

### 2. Lapisan tengah Gurun Kipas

File: `mid_menara_gurun.png` · Ukuran: 1024x1536 (tegak) · Referensi: `bg_tebing`

```text
Cute 2D mobile game art, hand-painted cartoon style, thick uniform dark brown outline (#3A2418), soft cel shading, warm slightly muted colors, rounded chunky shapes, small expressive faces. Match the attached reference images exactly in style.

Parallax middle layer for a climbing game: only decorations along the left edge and the right edge (cardboard box towers, bent paper flags and leaning pencils), each side covering about 22% of the width. The center 56% of the image is completely empty. Soft muted colors, thin outline, slightly hazy. Transparent background (PNG alpha); if that is impossible use one flat pure green #00FF00 background. No ground shadow, no grid lines, no borders, no text, no numbers, no watermark.
```

### 3. Latar Danau Tinta

File: `bg_menara_danau.png` · Ukuran: 1024x1536 (tegak) · Referensi: `bg_tebing`

```text
Cute 2D mobile game art, hand-painted cartoon style, thick uniform dark brown outline (#3A2418), soft cel shading, warm slightly muted colors, rounded chunky shapes, small expressive faces. Match the attached reference images exactly in style.

Tall vertical background for a climbing game: a deep cave made of giant glass ink bottles, glowing purple-blue ink pools, soaked paper hanging like curtains, magical dim light, navy and violet. Low contrast, hazy and slightly faded so characters in front stand out. The view goes from low at the bottom to high at the top. Top edge and bottom edge have similar soft plain colors so the image can repeat vertically. Fill the entire canvas, no characters, no text, no frame.
```

### 4. Lapisan tengah Danau Tinta

File: `mid_menara_danau.png` · Ukuran: 1024x1536 (tegak) · Referensi: `bg_tebing`

```text
Cute 2D mobile game art, hand-painted cartoon style, thick uniform dark brown outline (#3A2418), soft cel shading, warm slightly muted colors, rounded chunky shapes, small expressive faces. Match the attached reference images exactly in style.

Parallax middle layer for a climbing game: only decorations along the left edge and the right edge (tall ink bottles, dripping quill pens and hanging wet paper strips), each side covering about 22% of the width. The center 56% of the image is completely empty. Soft muted colors, thin outline, slightly hazy. Transparent background (PNG alpha); if that is impossible use one flat pure green #00FF00 background. No ground shadow, no grid lines, no borders, no text, no numbers, no watermark.
```

### 5. Latar Kota Lampu

File: `bg_menara_kota.png` · Ukuran: 1024x1536 (tegak) · Referensi: `bg_tebing`

```text
Cute 2D mobile game art, hand-painted cartoon style, thick uniform dark brown outline (#3A2418), soft cel shading, warm slightly muted colors, rounded chunky shapes, small expressive faces. Match the attached reference images exactly in style.

Tall vertical background for a climbing game: a night city built from desk lamps, plugs, sockets and curly cables, tiny lit windows, starry dark blue sky, warm lamp glow. Low contrast, hazy and slightly faded so characters in front stand out. The view goes from low at the bottom to high at the top. Top edge and bottom edge have similar soft plain colors so the image can repeat vertically. Fill the entire canvas, no characters, no text, no frame.
```

### 6. Lapisan tengah Kota Lampu

File: `mid_menara_kota.png` · Ukuran: 1024x1536 (tegak) · Referensi: `bg_tebing`

```text
Cute 2D mobile game art, hand-painted cartoon style, thick uniform dark brown outline (#3A2418), soft cel shading, warm slightly muted colors, rounded chunky shapes, small expressive faces. Match the attached reference images exactly in style.

Parallax middle layer for a climbing game: only decorations along the left edge and the right edge (desk-lamp street lights, stacked power sockets and looping cables), each side covering about 22% of the width. The center 56% of the image is completely empty. Soft muted colors, thin outline, slightly hazy. Transparent background (PNG alpha); if that is impossible use one flat pure green #00FF00 background. No ground shadow, no grid lines, no borders, no text, no numbers, no watermark.
```

### 7. Latar Kolong Laci

File: `bg_menara_laci.png` · Ukuran: 1024x1536 (tegak) · Referensi: `bg_tebing`

```text
Cute 2D mobile game art, hand-painted cartoon style, thick uniform dark brown outline (#3A2418), soft cel shading, warm slightly muted colors, rounded chunky shapes, small expressive faces. Match the attached reference images exactly in style.

Tall vertical background for a climbing game: the inside of a gigantic wooden desk drawer cabinet seen from within, stacked drawers full of lost buttons, coins and marbles, slits of golden light, wood brown and deep red. Low contrast, hazy and slightly faded so characters in front stand out. The view goes from low at the bottom to high at the top. Top edge and bottom edge have similar soft plain colors so the image can repeat vertically. Fill the entire canvas, no characters, no text, no frame.
```

### 8. Lapisan tengah Kolong Laci

File: `mid_menara_laci.png` · Ukuran: 1024x1536 (tegak) · Referensi: `bg_tebing`

```text
Cute 2D mobile game art, hand-painted cartoon style, thick uniform dark brown outline (#3A2418), soft cel shading, warm slightly muted colors, rounded chunky shapes, small expressive faces. Match the attached reference images exactly in style.

Parallax middle layer for a climbing game: only decorations along the left edge and the right edge (half-open wooden drawers, a hanging measuring tape and piles of buttons), each side covering about 22% of the width. The center 56% of the image is completely empty. Soft muted colors, thin outline, slightly hazy. Transparent background (PNG alpha); if that is impossible use one flat pure green #00FF00 background. No ground shadow, no grid lines, no borders, no text, no numbers, no watermark.
```

### 9. Latar Halaman Terakhir

File: `bg_menara_akhir.png` · Ukuran: 1024x1536 (tegak) · Referensi: `bg_tebing`

```text
Cute 2D mobile game art, hand-painted cartoon style, thick uniform dark brown outline (#3A2418), soft cel shading, warm slightly muted colors, rounded chunky shapes, small expressive faces. Match the attached reference images exactly in style.

Tall vertical background for a climbing game: a vast blank cream sketchbook page, faint unfinished pencil sketches of hills, houses and clouds, only a few spots colored with crayon near the top, hopeful soft light. Low contrast, hazy and slightly faded so characters in front stand out. The view goes from low at the bottom to high at the top. Top edge and bottom edge have similar soft plain colors so the image can repeat vertically. Fill the entire canvas, no characters, no text, no frame.
```

### 10. Lapisan tengah Halaman Terakhir

File: `mid_menara_akhir.png` · Ukuran: 1024x1536 (tegak) · Referensi: `bg_tebing`

```text
Cute 2D mobile game art, hand-painted cartoon style, thick uniform dark brown outline (#3A2418), soft cel shading, warm slightly muted colors, rounded chunky shapes, small expressive faces. Match the attached reference images exactly in style.

Parallax middle layer for a climbing game: only decorations along the left edge and the right edge (unfinished pencil-sketched trees, a sketched ladder and loose crayon strokes), each side covering about 22% of the width. The center 56% of the image is completely empty. Soft muted colors, thin outline, slightly hazy. Transparent background (PNG alpha); if that is impossible use one flat pure green #00FF00 background. No ground shadow, no grid lines, no borders, no text, no numbers, no watermark.
```

## B. Pijakan

### 11. Pijakan Gurun Kipas

File: `pijakan_gurun.png` · Ukuran: 1536x1024 (mendatar) · Referensi: `book_ledge`

```text
Cute 2D mobile game art, hand-painted cartoon style, thick uniform dark brown outline (#3A2418), soft cel shading, warm slightly muted colors, rounded chunky shapes, small expressive faces. Match the attached reference images exactly in style.

Game platform pieces on an invisible, evenly spaced grid of 3 columns x 3 rows with clear gaps, side view, flat horizontal top. Row 1, corrugated cardboard strip with dusty sand on top: left end piece; middle piece whose left and right edges match so it can repeat; right end piece. Row 2, thin dry cardboard: the fragile platform intact; the same platform cracked; the same platform broken into falling pieces. Row 3: a small round vent grille that blows air; a paper windsock; a coiled spring made of cardboard. Transparent background (PNG alpha); if that is impossible use one flat pure green #00FF00 background. No ground shadow, no grid lines, no borders, no text, no numbers, no watermark.
```

### 12. Pijakan Danau Tinta

File: `pijakan_danau.png` · Ukuran: 1536x1024 (mendatar) · Referensi: `book_ledge`

```text
Cute 2D mobile game art, hand-painted cartoon style, thick uniform dark brown outline (#3A2418), soft cel shading, warm slightly muted colors, rounded chunky shapes, small expressive faces. Match the attached reference images exactly in style.

Game platform pieces on an invisible, evenly spaced grid of 3 columns x 3 rows with clear gaps, side view, flat horizontal top. Row 1, thick cream blotting paper with a torn edge: left end piece; middle piece whose left and right edges match so it can repeat; right end piece. Row 2, soaked blotting paper stained by blue ink: the fragile platform intact; the same platform cracked; the same platform broken into falling pieces. Row 3: a floating cork; a round ink bottle lid; a lily pad made of folded paper. Transparent background (PNG alpha); if that is impossible use one flat pure green #00FF00 background. No ground shadow, no grid lines, no borders, no text, no numbers, no watermark.
```

### 13. Pijakan Kota Lampu

File: `pijakan_kota.png` · Ukuran: 1536x1024 (mendatar) · Referensi: `book_ledge`

```text
Cute 2D mobile game art, hand-painted cartoon style, thick uniform dark brown outline (#3A2418), soft cel shading, warm slightly muted colors, rounded chunky shapes, small expressive faces. Match the attached reference images exactly in style.

Game platform pieces on an invisible, evenly spaced grid of 3 columns x 3 rows with clear gaps, side view, flat horizontal top. Row 1, glossy yellow lamp-glass platform that glows, with a small triangle mark: left end piece; middle piece whose left and right edges match so it can repeat; right end piece. Row 2, dark purple glass platform, unlit, with a small circle mark: left end piece; seamless middle piece; right end piece. Row 3: a wall socket; a big toggle switch in ON position; the same toggle switch in OFF position. Transparent background (PNG alpha); if that is impossible use one flat pure green #00FF00 background. No ground shadow, no grid lines, no borders, no text, no numbers, no watermark.
```

### 14. Pijakan Kolong Laci

File: `pijakan_laci.png` · Ukuran: 1536x1024 (mendatar) · Referensi: `book_ledge`

```text
Cute 2D mobile game art, hand-painted cartoon style, thick uniform dark brown outline (#3A2418), soft cel shading, warm slightly muted colors, rounded chunky shapes, small expressive faces. Match the attached reference images exactly in style.

Game platform pieces on an invisible, evenly spaced grid of 3 columns x 3 rows with clear gaps, side view, flat horizontal top. Row 1, front edge of a sturdy wooden drawer with a brass knob: left end piece; middle piece whose left and right edges match so it can repeat; right end piece. Row 2, old cracked thin wood plank: the fragile platform intact; the same platform cracked; the same platform broken into falling pieces. Row 3: a closed drawer seen from the front; the same drawer pulled halfway out; a big sewing button platform. Transparent background (PNG alpha); if that is impossible use one flat pure green #00FF00 background. No ground shadow, no grid lines, no borders, no text, no numbers, no watermark.
```

### 15. Pijakan Halaman Terakhir

File: `pijakan_akhir.png` · Ukuran: 1536x1024 (mendatar) · Referensi: `book_ledge`

```text
Cute 2D mobile game art, hand-painted cartoon style, thick uniform dark brown outline (#3A2418), soft cel shading, warm slightly muted colors, rounded chunky shapes, small expressive faces. Match the attached reference images exactly in style.

Game platform pieces on an invisible, evenly spaced grid of 3 columns x 3 rows with clear gaps, side view, flat horizontal top. Row 1, platform fully colored with crayon strokes on paper: left end piece; middle piece whose left and right edges match so it can repeat; right end piece. Row 2, platform drawn only as dashed pencil outline, empty inside: left end piece; seamless middle piece; right end piece. Row 3: a dashed yellow outline platform with a triangle; a dashed pink outline platform with a circle; a dashed teal outline platform with a square. Transparent background (PNG alpha); if that is impossible use one flat pure green #00FF00 background. No ground shadow, no grid lines, no borders, no text, no numbers, no watermark.
```

## C. Musuh

### 16. Debu Gulung

File: `enemy_debu.png` · Ukuran: 1536x1024 (mendatar) · Referensi: `enemy_tetes`

```text
Cute 2D mobile game art, hand-painted cartoon style, thick uniform dark brown outline (#3A2418), soft cel shading, warm slightly muted colors, rounded chunky shapes, small expressive faces. Match the attached reference images exactly in style.

Enemy character: a grumpy round dust bunny made of gray-beige fluff and pencil shavings, tiny angry eyes, two small feet. Sprite sheet on an invisible, evenly spaced grid of 6 columns x 3 rows. One pose per cell, centered, fully inside its cell with a clear empty gap around it. Same character, same size, same colors and same feet height in every cell. Row 1 (move, 6 frames left to right): rolling forward, squash and stretch. Row 2 (attack, 6 frames left to right): puffing up and lunging. Row 3 (defeat, 6 frames left to right): bursting into a small dust puff. Facing right. Transparent background (PNG alpha); if that is impossible use one flat pure green #00FF00 background. No ground shadow, no grid lines, no borders, no text, no numbers, no watermark.
```

### 17. Capung Kertas

File: `enemy_capung.png` · Ukuran: 1536x1024 (mendatar) · Referensi: `enemy_tetes`

```text
Cute 2D mobile game art, hand-painted cartoon style, thick uniform dark brown outline (#3A2418), soft cel shading, warm slightly muted colors, rounded chunky shapes, small expressive faces. Match the attached reference images exactly in style.

Enemy character: a cheeky dragonfly folded from cream paper with teal wings, seen from the side. Sprite sheet on an invisible, evenly spaced grid of 6 columns x 3 rows. One pose per cell, centered, fully inside its cell with a clear empty gap around it. Same character, same size, same colors and same feet height in every cell. Row 1 (move, 6 frames left to right): hovering with flapping wings. Row 2 (attack, 6 frames left to right): inhaling, then blowing a gust from its mouth. Row 3 (defeat, 6 frames left to right): crumpling into a paper ball and fading. Facing right. Transparent background (PNG alpha); if that is impossible use one flat pure green #00FF00 background. No ground shadow, no grid lines, no borders, no text, no numbers, no watermark.
```

### 18. Ubur Tinta

File: `enemy_ubur.png` · Ukuran: 1536x1024 (mendatar) · Referensi: `enemy_tetes`

```text
Cute 2D mobile game art, hand-painted cartoon style, thick uniform dark brown outline (#3A2418), soft cel shading, warm slightly muted colors, rounded chunky shapes, small expressive faces. Match the attached reference images exactly in style.

Enemy character: a round navy ink jellyfish with a shiny springy cap and short wavy tentacles, sleepy face. Sprite sheet on an invisible, evenly spaced grid of 6 columns x 3 rows. One pose per cell, centered, fully inside its cell with a clear empty gap around it. Same character, same size, same colors and same feet height in every cell. Row 1 (move, 6 frames left to right): pulsing up and down. Row 2 (attack, 6 frames left to right): stretching tentacles down with small sparks. Row 3 (defeat, 6 frames left to right): melting into an ink puddle. Facing right. Transparent background (PNG alpha); if that is impossible use one flat pure green #00FF00 background. No ground shadow, no grid lines, no borders, no text, no numbers, no watermark.
```

### 19. Hiu Pena

File: `enemy_hiu.png` · Ukuran: 1536x1024 (mendatar) · Referensi: `enemy_tetes`

```text
Cute 2D mobile game art, hand-painted cartoon style, thick uniform dark brown outline (#3A2418), soft cel shading, warm slightly muted colors, rounded chunky shapes, small expressive faces. Match the attached reference images exactly in style.

Enemy character: a mischievous shark whose nose is a golden fountain-pen nib, dark blue body, seen from the side. Sprite sheet on an invisible, evenly spaced grid of 6 columns x 3 rows. One pose per cell, centered, fully inside its cell with a clear empty gap around it. Same character, same size, same colors and same feet height in every cell. Row 1 (move, 6 frames left to right): swimming with a waving tail. Row 2 (attack, 6 frames left to right): leaping upward with an open mouth. Row 3 (defeat, 6 frames left to right): dizzy and flopping, then sinking. Facing right. Transparent background (PNG alpha); if that is impossible use one flat pure green #00FF00 background. No ground shadow, no grid lines, no borders, no text, no numbers, no watermark.
```

### 20. Ngengat Kertas

File: `enemy_ngengat.png` · Ukuran: 1536x1024 (mendatar) · Referensi: `enemy_tetes`

```text
Cute 2D mobile game art, hand-painted cartoon style, thick uniform dark brown outline (#3A2418), soft cel shading, warm slightly muted colors, rounded chunky shapes, small expressive faces. Match the attached reference images exactly in style.

Enemy character: a fluffy moth made of folded lavender paper with big shiny eyes. Sprite sheet on an invisible, evenly spaced grid of 6 columns x 3 rows. One pose per cell, centered, fully inside its cell with a clear empty gap around it. Same character, same size, same colors and same feet height in every cell. Row 1 (move, 6 frames left to right): fluttering its wings. Row 2 (attack, 6 frames left to right): diving forward excitedly. Row 3 (defeat, 6 frames left to right): wings folding, falling gently. Facing right. Transparent background (PNG alpha); if that is impossible use one flat pure green #00FF00 background. No ground shadow, no grid lines, no borders, no text, no numbers, no watermark.
```

### 21. Ular Colokan

File: `enemy_colokan.png` · Ukuran: 1536x1024 (mendatar) · Referensi: `enemy_tetes`

```text
Cute 2D mobile game art, hand-painted cartoon style, thick uniform dark brown outline (#3A2418), soft cel shading, warm slightly muted colors, rounded chunky shapes, small expressive faces. Match the attached reference images exactly in style.

Enemy character: a snake made of an orange electric cable whose head is a two-pin plug with a face. Sprite sheet on an invisible, evenly spaced grid of 6 columns x 3 rows. One pose per cell, centered, fully inside its cell with a clear empty gap around it. Same character, same size, same colors and same feet height in every cell. Row 1 (move, 6 frames left to right): slithering forward. Row 2 (attack, 6 frames left to right): head rearing with a yellow electric spark. Row 3 (defeat, 6 frames left to right): going limp and tying into a knot. Facing right. Transparent background (PNG alpha); if that is impossible use one flat pure green #00FF00 background. No ground shadow, no grid lines, no borders, no text, no numbers, no watermark.
```

### 22. Buaya Stapler

File: `enemy_stapler.png` · Ukuran: 1536x1024 (mendatar) · Referensi: `enemy_tetes`

```text
Cute 2D mobile game art, hand-painted cartoon style, thick uniform dark brown outline (#3A2418), soft cel shading, warm slightly muted colors, rounded chunky shapes, small expressive faces. Match the attached reference images exactly in style.

Enemy character: a crocodile that is a red metal stapler, long flat back, stubby feet, seen from the side. Sprite sheet on an invisible, evenly spaced grid of 6 columns x 3 rows. One pose per cell, centered, fully inside its cell with a clear empty gap around it. Same character, same size, same colors and same feet height in every cell. Row 1 (move, 6 frames left to right): waddling with the jaw slightly open. Row 2 (attack, 6 frames left to right): opening the jaw wide, then snapping shut. Row 3 (defeat, 6 frames left to right): jaw falling open, staples popping out. Facing right. Transparent background (PNG alpha); if that is impossible use one flat pure green #00FF00 background. No ground shadow, no grid lines, no borders, no text, no numbers, no watermark.
```

### 23. Kelereng Nakal

File: `enemy_kelereng.png` · Ukuran: 1536x1024 (mendatar) · Referensi: `enemy_tetes`

```text
Cute 2D mobile game art, hand-painted cartoon style, thick uniform dark brown outline (#3A2418), soft cel shading, warm slightly muted colors, rounded chunky shapes, small expressive faces. Match the attached reference images exactly in style.

Enemy character: a glass marble with an orange swirl inside and a naughty grin. Sprite sheet on an invisible, evenly spaced grid of 6 columns x 3 rows. One pose per cell, centered, fully inside its cell with a clear empty gap around it. Same character, same size, same colors and same feet height in every cell. Row 1 (move, 6 frames left to right): rolling, with the swirl rotating. Row 2 (attack, 6 frames left to right): spinning fast with short speed marks. Row 3 (defeat, 6 frames left to right): cracking and breaking into shiny pieces. Facing right. Transparent background (PNG alpha); if that is impossible use one flat pure green #00FF00 background. No ground shadow, no grid lines, no borders, no text, no numbers, no watermark.
```

### 24. Coret Kembar

File: `enemy_kembar.png` · Ukuran: 1536x1024 (mendatar) · Referensi: `enemy_tetes`

```text
Cute 2D mobile game art, hand-painted cartoon style, thick uniform dark brown outline (#3A2418), soft cel shading, warm slightly muted colors, rounded chunky shapes, small expressive faces. Match the attached reference images exactly in style.

Enemy character: a small hollow copy-cat creature made only of messy black pencil scribbles, big white eyes, two legs. Sprite sheet on an invisible, evenly spaced grid of 6 columns x 3 rows. One pose per cell, centered, fully inside its cell with a clear empty gap around it. Same character, same size, same colors and same feet height in every cell. Row 1 (move, 6 frames left to right): running with jittery lines. Row 2 (attack, 6 frames left to right): jumping with raised arms. Row 3 (defeat, 6 frames left to right): scribble lines unraveling and vanishing. Facing right. Transparent background (PNG alpha); if that is impossible use one flat pure green #00FF00 background. No ground shadow, no grid lines, no borders, no text, no numbers, no watermark.
```

### 25. Lubang Hampa

File: `enemy_hampa.png` · Ukuran: 1536x1024 (mendatar) · Referensi: `enemy_tetes`

```text
Cute 2D mobile game art, hand-painted cartoon style, thick uniform dark brown outline (#3A2418), soft cel shading, warm slightly muted colors, rounded chunky shapes, small expressive faces. Match the attached reference images exactly in style.

Enemy character: a floating ragged hole torn in paper, dark inside, with two glowing eyes and torn paper edges as teeth. Sprite sheet on an invisible, evenly spaced grid of 6 columns x 3 rows. One pose per cell, centered, fully inside its cell with a clear empty gap around it. Same character, same size, same colors and same feet height in every cell. Row 1 (move, 6 frames left to right): drifting and wobbling. Row 2 (attack, 6 frames left to right): opening wide and sucking in paper bits. Row 3 (defeat, 6 frames left to right): closing up like a healed paper tear. Facing right. Transparent background (PNG alpha); if that is impossible use one flat pure green #00FF00 background. No ground shadow, no grid lines, no borders, no text, no numbers, no watermark.
```

## D. Bos

### 26. Ratu Kipas: diam dan serang

File: `boss_kipas_1.png` · Ukuran: 1536x1024 (mendatar) · Referensi: `boss_raja`

```text
Cute 2D mobile game art, hand-painted cartoon style, thick uniform dark brown outline (#3A2418), soft cel shading, warm slightly muted colors, rounded chunky shapes, small expressive faces. Match the attached reference images exactly in style.

Boss character: a haughty queen who is a giant retro desk fan, cream metal body, teal blades behind a round grille, eyes and mouth on the hub, small golden crown. Sprite sheet on an invisible, evenly spaced grid of 4 columns x 2 rows. One pose per cell, centered, fully inside its cell with a clear empty gap around it. Same character, same size, same colors and same feet height in every cell. Row 1 (idle, 4 frames left to right): swaying proudly, blades turning slowly. Row 2 (attack, 4 frames left to right): leaning back to inhale, then blowing hard with fast blades. Facing left. Transparent background (PNG alpha); if that is impossible use one flat pure green #00FF00 background. No ground shadow, no grid lines, no borders, no text, no numbers, no watermark.
```

### 27. Ratu Kipas: kena dan kalah

File: `boss_kipas_2.png` · Ukuran: 1536x1024 (mendatar) · Referensi: boss_kipas_1 (hasil sebelumnya)

```text
Cute 2D mobile game art, hand-painted cartoon style, thick uniform dark brown outline (#3A2418), soft cel shading, warm slightly muted colors, rounded chunky shapes, small expressive faces. Match the attached reference images exactly in style.

Boss character: a haughty queen who is a giant retro desk fan, cream metal body, teal blades behind a round grille, eyes and mouth on the hub, small golden crown. Exactly the same character as in the attached previous sheet. Sprite sheet on an invisible, evenly spaced grid of 4 columns x 2 rows. One pose per cell, centered, fully inside its cell with a clear empty gap around it. Same character, same size, same colors and same feet height in every cell. Row 1 (hit, 4 frames left to right): blades jammed by a wooden block, shocked face. Row 2 (defeat, 4 frames left to right): grille bent, blades falling off, sitting down dizzy. Facing left. Transparent background (PNG alpha); if that is impossible use one flat pure green #00FF00 background. No ground shadow, no grid lines, no borders, no text, no numbers, no watermark.
```

### 28. Gurita Stabilo: diam dan serang

File: `boss_gurita_1.png` · Ukuran: 1536x1024 (mendatar) · Referensi: `boss_raja`

```text
Cute 2D mobile game art, hand-painted cartoon style, thick uniform dark brown outline (#3A2418), soft cel shading, warm slightly muted colors, rounded chunky shapes, small expressive faces. Match the attached reference images exactly in style.

Boss character: a big cheerful-evil octopus whose eight arms end in highlighter-marker tips (yellow, orange, pink), round purple body. Sprite sheet on an invisible, evenly spaced grid of 4 columns x 2 rows. One pose per cell, centered, fully inside its cell with a clear empty gap around it. Same character, same size, same colors and same feet height in every cell. Row 1 (idle, 4 frames left to right): floating with waving arms. Row 2 (attack, 4 frames left to right): swinging two arms and drawing glowing neon lines. Facing left. Transparent background (PNG alpha); if that is impossible use one flat pure green #00FF00 background. No ground shadow, no grid lines, no borders, no text, no numbers, no watermark.
```

### 29. Gurita Stabilo: kena dan kalah

File: `boss_gurita_2.png` · Ukuran: 1536x1024 (mendatar) · Referensi: boss_gurita_1 (hasil sebelumnya)

```text
Cute 2D mobile game art, hand-painted cartoon style, thick uniform dark brown outline (#3A2418), soft cel shading, warm slightly muted colors, rounded chunky shapes, small expressive faces. Match the attached reference images exactly in style.

Boss character: a big cheerful-evil octopus whose eight arms end in highlighter-marker tips (yellow, orange, pink), round purple body. Exactly the same character as in the attached previous sheet. Sprite sheet on an invisible, evenly spaced grid of 4 columns x 2 rows. One pose per cell, centered, fully inside its cell with a clear empty gap around it. Same character, same size, same colors and same feet height in every cell. Row 1 (hit, 4 frames left to right): squeezing its eyes shut, arms curled. Row 2 (defeat, 4 frames left to right): arms drying out and drooping, body deflating. Facing left. Transparent background (PNG alpha); if that is impossible use one flat pure green #00FF00 background. No ground shadow, no grid lines, no borders, no text, no numbers, no watermark.
```

### 30. Raja Lampu: diam dan serang

File: `boss_lampu_1.png` · Ukuran: 1536x1024 (mendatar) · Referensi: `boss_raja`

```text
Cute 2D mobile game art, hand-painted cartoon style, thick uniform dark brown outline (#3A2418), soft cel shading, warm slightly muted colors, rounded chunky shapes, small expressive faces. Match the attached reference images exactly in style.

Boss character: a king who is a giant bent desk lamp, dark green metal shade as a head with stern glowing eyes, a crown on top, springy arm as a neck. Sprite sheet on an invisible, evenly spaced grid of 4 columns x 2 rows. One pose per cell, centered, fully inside its cell with a clear empty gap around it. Same character, same size, same colors and same feet height in every cell. Row 1 (idle, 4 frames left to right): looking around, neck bobbing. Row 2 (attack, 4 frames left to right): aiming its head down and firing a bright cone of light. Facing left. Transparent background (PNG alpha); if that is impossible use one flat pure green #00FF00 background. No ground shadow, no grid lines, no borders, no text, no numbers, no watermark.
```

### 31. Raja Lampu: kena dan kalah

File: `boss_lampu_2.png` · Ukuran: 1536x1024 (mendatar) · Referensi: boss_lampu_1 (hasil sebelumnya)

```text
Cute 2D mobile game art, hand-painted cartoon style, thick uniform dark brown outline (#3A2418), soft cel shading, warm slightly muted colors, rounded chunky shapes, small expressive faces. Match the attached reference images exactly in style.

Boss character: a king who is a giant bent desk lamp, dark green metal shade as a head with stern glowing eyes, a crown on top, springy arm as a neck. Exactly the same character as in the attached previous sheet. Sprite sheet on an invisible, evenly spaced grid of 4 columns x 2 rows. One pose per cell, centered, fully inside its cell with a clear empty gap around it. Same character, same size, same colors and same feet height in every cell. Row 1 (hit, 4 frames left to right): bulb flickering, head knocked sideways. Row 2 (defeat, 4 frames left to right): bulb going dark, neck folding down asleep. Facing left. Transparent background (PNG alpha); if that is impossible use one flat pure green #00FF00 background. No ground shadow, no grid lines, no borders, no text, no numbers, no watermark.
```

### 32. Monster Laci: diam dan serang

File: `boss_laci_1.png` · Ukuran: 1536x1024 (mendatar) · Referensi: `boss_raja`

```text
Cute 2D mobile game art, hand-painted cartoon style, thick uniform dark brown outline (#3A2418), soft cel shading, warm slightly muted colors, rounded chunky shapes, small expressive faces. Match the attached reference images exactly in style.

Boss character: a mimic monster that is a wooden drawer cabinet, the open drawer is its mouth with wooden teeth, brass knobs as eyes, a yellow measuring tape as its tongue. Sprite sheet on an invisible, evenly spaced grid of 4 columns x 2 rows. One pose per cell, centered, fully inside its cell with a clear empty gap around it. Same character, same size, same colors and same feet height in every cell. Row 1 (idle, 4 frames left to right): breathing, drawers opening slightly. Row 2 (attack, 4 frames left to right): mouth opening wide and the measuring-tape tongue shooting out to the left. Facing left. Transparent background (PNG alpha); if that is impossible use one flat pure green #00FF00 background. No ground shadow, no grid lines, no borders, no text, no numbers, no watermark.
```

### 33. Monster Laci: kena dan kalah

File: `boss_laci_2.png` · Ukuran: 1536x1024 (mendatar) · Referensi: boss_laci_1 (hasil sebelumnya)

```text
Cute 2D mobile game art, hand-painted cartoon style, thick uniform dark brown outline (#3A2418), soft cel shading, warm slightly muted colors, rounded chunky shapes, small expressive faces. Match the attached reference images exactly in style.

Boss character: a mimic monster that is a wooden drawer cabinet, the open drawer is its mouth with wooden teeth, brass knobs as eyes, a yellow measuring tape as its tongue. Exactly the same character as in the attached previous sheet. Sprite sheet on an invisible, evenly spaced grid of 4 columns x 2 rows. One pose per cell, centered, fully inside its cell with a clear empty gap around it. Same character, same size, same colors and same feet height in every cell. Row 1 (hit, 4 frames left to right): drawers rattling, eyes crossed. Row 2 (defeat, 4 frames left to right): all drawers falling open, coins and buttons spilling, tongue limp. Facing left. Transparent background (PNG alpha); if that is impossible use one flat pure green #00FF00 background. No ground shadow, no grid lines, no borders, no text, no numbers, no watermark.
```

### 34. Kusut Raksasa: marah

File: `boss_kusut_1.png` · Ukuran: 1536x1024 (mendatar) · Referensi: `kusut`

```text
Cute 2D mobile game art, hand-painted cartoon style, thick uniform dark brown outline (#3A2418), soft cel shading, warm slightly muted colors, rounded chunky shapes, small expressive faces. Match the attached reference images exactly in style.

Final boss character: Kusut, a huge fluffy creature made of tangled gray pencil scribbles with streaks of red, blue and yellow crayon, a small sad-angry face. Sprite sheet on an invisible, evenly spaced grid of 4 columns x 2 rows. One pose per cell, centered, fully inside its cell with a clear empty gap around it. Same character, same size, same colors and same feet height in every cell. Row 1 (rage idle, 4 frames left to right): heaving and trembling, loose lines whipping around. Row 2 (attack, 4 frames left to right): swelling up and lashing out two big scribble arms. Facing left. Transparent background (PNG alpha); if that is impossible use one flat pure green #00FF00 background. No ground shadow, no grid lines, no borders, no text, no numbers, no watermark.
```

### 35. Kusut Raksasa: selesai digambar

File: `boss_kusut_2.png` · Ukuran: 1536x1024 (mendatar) · Referensi: `kusut`, `boss_kusut_1`

```text
Cute 2D mobile game art, hand-painted cartoon style, thick uniform dark brown outline (#3A2418), soft cel shading, warm slightly muted colors, rounded chunky shapes, small expressive faces. Match the attached reference images exactly in style.

Final boss character: Kusut, a huge fluffy creature made of tangled gray pencil scribbles with streaks of red, blue and yellow crayon, a small sad-angry face. Sprite sheet on an invisible, evenly spaced grid of 4 columns x 2 rows. One pose per cell, centered, fully inside its cell with a clear empty gap around it. Same character, same size, same colors and same feet height in every cell. Row 1 (calming, 4 frames left to right): tangled lines slowly combing into neat strokes, face turning from angry to surprised. Row 2 (finished, 4 frames left to right): transforming into a beautiful finished drawing: a round smiling cloud-like creature neatly colored in soft rainbow crayon, tears of joy. Facing left. Transparent background (PNG alpha); if that is impossible use one flat pure green #00FF00 background. No ground shadow, no grid lines, no borders, no text, no numbers, no watermark.
```

## E. Gerakan baru trio

### 36. Raut: lari dan jurus udara

File: `raut_anim_menara_1.png` · Ukuran: 1536x1024 (mendatar) · Referensi: `raut_base`, `raut_anim_1`

```text
Cute 2D mobile game art, hand-painted cartoon style, thick uniform dark brown outline (#3A2418), soft cel shading, warm slightly muted colors, rounded chunky shapes, small expressive faces. Match the attached reference images exactly in style.

Character: Raut, the attached yellow pencil-sharpener character with a gray metal blade on top, an open belly with wood shavings and short brown feet. Keep the design identical to the reference. Sprite sheet on an invisible, evenly spaced grid of 6 columns x 3 rows. One pose per cell, centered, fully inside its cell with a clear empty gap around it. Same character, same size, same colors and same feet height in every cell. Row 1 (run, 6 frames left to right): fast determined run cycle. Row 2 (slam, 6 frames left to right): tucking in the air, then dropping straight down like a heavy block with an impact squash. Row 3 (wall_turn, 6 frames left to right): bumping a wall, turning around. Facing right. Transparent background (PNG alpha); if that is impossible use one flat pure green #00FF00 background. No ground shadow, no grid lines, no borders, no text, no numbers, no watermark.
```

### 37. Raut: berubah jadi pijakan

File: `raut_anim_menara_2.png` · Ukuran: 1536x1024 (mendatar) · Referensi: `raut_base`, `raut_anim_1`

```text
Cute 2D mobile game art, hand-painted cartoon style, thick uniform dark brown outline (#3A2418), soft cel shading, warm slightly muted colors, rounded chunky shapes, small expressive faces. Match the attached reference images exactly in style.

Character: Raut, the attached yellow pencil-sharpener character with a gray metal blade on top, an open belly with wood shavings and short brown feet. Keep the design identical to the reference. Sprite sheet on an invisible, evenly spaced grid of 6 columns x 3 rows. One pose per cell, centered, fully inside its cell with a clear empty gap around it. Same character, same size, same colors and same feet height in every cell. Row 1 (become_box, 6 frames left to right): pulling in his feet and turning into a square solid yellow box, face still visible. Row 2 (box, 6 frames left to right): box form resting, small breathing squash. Row 3 (cheer, 6 frames left to right): jumping with joy, shavings flying. Facing right. Transparent background (PNG alpha); if that is impossible use one flat pure green #00FF00 background. No ground shadow, no grid lines, no borders, no text, no numbers, no watermark.
```

### 38. Hapus: lari dan jurus udara

File: `hapus_anim_menara_1.png` · Ukuran: 1536x1024 (mendatar) · Referensi: `hapus_base`, `hapus_anim_1`

```text
Cute 2D mobile game art, hand-painted cartoon style, thick uniform dark brown outline (#3A2418), soft cel shading, warm slightly muted colors, rounded chunky shapes, small expressive faces. Match the attached reference images exactly in style.

Character: Hapus, the attached eraser character with a blue top, pink middle with a cute face, cream bottom and small round pink hands and feet. Keep the design identical to the reference. Sprite sheet on an invisible, evenly spaced grid of 6 columns x 3 rows. One pose per cell, centered, fully inside its cell with a clear empty gap around it. Same character, same size, same colors and same feet height in every cell. Row 1 (run, 6 frames left to right): light bouncy run cycle. Row 2 (wall_kick, 6 frames left to right): sticking to a wall on the right, squashing, then springing away. Row 3 (wall_turn, 6 frames left to right): bumping a wall, turning around. Facing right. Transparent background (PNG alpha); if that is impossible use one flat pure green #00FF00 background. No ground shadow, no grid lines, no borders, no text, no numbers, no watermark.
```

### 39. Hapus: berubah jadi pijakan

File: `hapus_anim_menara_2.png` · Ukuran: 1536x1024 (mendatar) · Referensi: `hapus_base`, `hapus_anim_1`

```text
Cute 2D mobile game art, hand-painted cartoon style, thick uniform dark brown outline (#3A2418), soft cel shading, warm slightly muted colors, rounded chunky shapes, small expressive faces. Match the attached reference images exactly in style.

Character: Hapus, the attached eraser character with a blue top, pink middle with a cute face, cream bottom and small round pink hands and feet. Keep the design identical to the reference. Sprite sheet on an invisible, evenly spaced grid of 6 columns x 3 rows. One pose per cell, centered, fully inside its cell with a clear empty gap around it. Same character, same size, same colors and same feet height in every cell. Row 1 (become_trampoline, 6 frames left to right): lying down flat and stretching into a wide springy cushion. Row 2 (trampoline, 6 frames left to right): cushion form being pressed down deep, then springing up. Row 3 (cheer, 6 frames left to right): spinning and jumping with joy. Facing right. Transparent background (PNG alpha); if that is impossible use one flat pure green #00FF00 background. No ground shadow, no grid lines, no borders, no text, no numbers, no watermark.
```

### 40. Pustaka: lari dan jurus udara

File: `pustaka_anim_menara_1.png` · Ukuran: 1536x1024 (mendatar) · Referensi: `pustaka_base`, `pustaka_anim_1`

```text
Cute 2D mobile game art, hand-painted cartoon style, thick uniform dark brown outline (#3A2418), soft cel shading, warm slightly muted colors, rounded chunky shapes, small expressive faces. Match the attached reference images exactly in style.

Character: Pustaka, the attached small teal book character with confident eyes, cream pages, a red ribbon bookmark and small brown feet. Keep the design identical to the reference. Sprite sheet on an invisible, evenly spaced grid of 6 columns x 3 rows. One pose per cell, centered, fully inside its cell with a clear empty gap around it. Same character, same size, same colors and same feet height in every cell. Row 1 (run, 6 frames left to right): elegant quick run cycle, ribbon trailing. Row 2 (glide_up, 6 frames left to right): covers open like wings, rising on the wind. Row 3 (wall_turn, 6 frames left to right): bumping a wall, turning around. Facing right. Transparent background (PNG alpha); if that is impossible use one flat pure green #00FF00 background. No ground shadow, no grid lines, no borders, no text, no numbers, no watermark.
```

### 41. Pustaka: berubah jadi pijakan

File: `pustaka_anim_menara_2.png` · Ukuran: 1536x1024 (mendatar) · Referensi: `pustaka_base`, `pustaka_anim_1`

```text
Cute 2D mobile game art, hand-painted cartoon style, thick uniform dark brown outline (#3A2418), soft cel shading, warm slightly muted colors, rounded chunky shapes, small expressive faces. Match the attached reference images exactly in style.

Character: Pustaka, the attached small teal book character with confident eyes, cream pages, a red ribbon bookmark and small brown feet. Keep the design identical to the reference. Sprite sheet on an invisible, evenly spaced grid of 6 columns x 3 rows. One pose per cell, centered, fully inside its cell with a clear empty gap around it. Same character, same size, same colors and same feet height in every cell. Row 1 (become_bridge, 6 frames left to right): opening fully and flattening into a wide horizontal book bridge. Row 2 (bridge, 6 frames left to right): wide open book bridge bending slightly under weight. Row 3 (cheer, 6 frames left to right): clapping its covers with joy. Facing right. Transparent background (PNG alpha); if that is impossible use one flat pure green #00FF00 background. No ground shadow, no grid lines, no borders, no text, no numbers, no watermark.
```

## F. Warga baru

### 42. Kancing dan Kelereng Biru

File: `warga_c.png` · Ukuran: 1536x1024 (mendatar) · Referensi: `warga_a`

```text
Cute 2D mobile game art, hand-painted cartoon style, thick uniform dark brown outline (#3A2418), soft cel shading, warm slightly muted colors, rounded chunky shapes, small expressive faces. Match the attached reference images exactly in style.

Two friendly characters. A: a round red four-hole sewing button with a shy face, thin arms and legs. B: a friendly blue glass marble with a star swirl, tiny hands and feet. Sprite sheet on an invisible, evenly spaced grid of 6 columns x 4 rows. One pose per cell, centered, fully inside its cell with a clear empty gap around it. Same character, same size, same colors and same feet height in every cell. Row 1 (A idle, 6 frames left to right): gentle breathing and blinking. Row 2 (A happy, 6 frames left to right): waving and hopping. Row 3 (B idle, 6 frames left to right): gentle breathing and blinking. Row 4 (B happy, 6 frames left to right): waving and hopping. Transparent background (PNG alpha); if that is impossible use one flat pure green #00FF00 background. No ground shadow, no grid lines, no borders, no text, no numbers, no watermark.
```

### 43. Baterai dan Prangko

File: `warga_d.png` · Ukuran: 1536x1024 (mendatar) · Referensi: `warga_a`

```text
Cute 2D mobile game art, hand-painted cartoon style, thick uniform dark brown outline (#3A2418), soft cel shading, warm slightly muted colors, rounded chunky shapes, small expressive faces. Match the attached reference images exactly in style.

Two friendly characters. A: an energetic small orange and black battery with a silver cap, thin arms and legs. B: a polite postage stamp with zigzag edges and a tiny sailboat picture on its belly, thin arms and legs. Sprite sheet on an invisible, evenly spaced grid of 6 columns x 4 rows. One pose per cell, centered, fully inside its cell with a clear empty gap around it. Same character, same size, same colors and same feet height in every cell. Row 1 (A idle, 6 frames left to right): gentle breathing and blinking. Row 2 (A happy, 6 frames left to right): waving and hopping. Row 3 (B idle, 6 frames left to right): gentle breathing and blinking. Row 4 (B happy, 6 frames left to right): waving and hopping. Transparent background (PNG alpha); if that is impossible use one flat pure green #00FF00 background. No ground shadow, no grid lines, no borders, no text, no numbers, no watermark.
```

### 44. Lonceng dan Benang

File: `warga_e.png` · Ukuran: 1536x1024 (mendatar) · Referensi: `warga_a`

```text
Cute 2D mobile game art, hand-painted cartoon style, thick uniform dark brown outline (#3A2418), soft cel shading, warm slightly muted colors, rounded chunky shapes, small expressive faces. Match the attached reference images exactly in style.

Two friendly characters. A: a small golden desk bell with rosy cheeks, tiny hands and feet. B: a cozy spool of purple thread with a loose curl as hair, tiny hands and feet. Sprite sheet on an invisible, evenly spaced grid of 6 columns x 4 rows. One pose per cell, centered, fully inside its cell with a clear empty gap around it. Same character, same size, same colors and same feet height in every cell. Row 1 (A idle, 6 frames left to right): gentle breathing and blinking. Row 2 (A happy, 6 frames left to right): waving and hopping. Row 3 (B idle, 6 frames left to right): gentle breathing and blinking. Row 4 (B happy, 6 frames left to right): waving and hopping. Transparent background (PNG alpha); if that is impossible use one flat pure green #00FF00 background. No ground shadow, no grid lines, no borders, no text, no numbers, no watermark.
```

## G. Kusut mengejar

### 45. Ombak coretan

File: `kusut_ombak.png` · Ukuran: 1536x1024 (mendatar) · Referensi: `kusut`

```text
Cute 2D mobile game art, hand-painted cartoon style, thick uniform dark brown outline (#3A2418), soft cel shading, warm slightly muted colors, rounded chunky shapes, small expressive faces. Match the attached reference images exactly in style.

Top edge of a rising flood of tangled gray pencil scribbles with streaks of red, blue and yellow crayon. Sprite sheet on an invisible, evenly spaced grid of 4 columns x 2 rows. One pose per cell, centered, fully inside its cell touching the left and right cell edges so strips can repeat. Same character, same size, same colors and same feet height in every cell. Row 1 (wave surface A, 4 frames left to right): wide wave strip filling the cell from its left edge to its right edge, curling lines moving. Row 2 (wave surface B, 4 frames left to right): same strip, more agitated, small scribble hands reaching up. The bottom of each strip is dense and solid. Transparent background (PNG alpha); if that is impossible use one flat pure green #00FF00 background. No ground shadow, no grid lines, no borders, no text, no numbers, no watermark.
```

### 46. Wajah Kusut mengejar

File: `kusut_wajah.png` · Ukuran: 1536x1024 (mendatar) · Referensi: `kusut`

```text
Cute 2D mobile game art, hand-painted cartoon style, thick uniform dark brown outline (#3A2418), soft cel shading, warm slightly muted colors, rounded chunky shapes, small expressive faces. Match the attached reference images exactly in style.

The face and two arms of Kusut, a huge fluffy creature made of tangled gray pencil scribbles with streaks of red, blue and yellow crayon, a small sad-angry face, seen from the front, rising from below. Sprite sheet on an invisible, evenly spaced grid of 6 columns x 3 rows. One pose per cell, centered, fully inside its cell with a clear empty gap around it. Same character, same size, same colors and same feet height in every cell. Row 1 (chase, 6 frames left to right): climbing eagerly, arms alternating. Row 2 (near, 6 frames left to right): mouth wide open, reaching upward. Row 3 (tired, 6 frames left to right): panting and slowing down, almost sad. Transparent background (PNG alpha); if that is impossible use one flat pure green #00FF00 background. No ground shadow, no grid lines, no borders, no text, no numbers, no watermark.
```

## H. Efek

### 47. Efek estafet

File: `fx_c.png` · Ukuran: 1536x1024 (mendatar) · Referensi: `fx_a`

```text
Cute 2D mobile game art, hand-painted cartoon style, thick uniform dark brown outline (#3A2418), soft cel shading, warm slightly muted colors, rounded chunky shapes, small expressive faces. Match the attached reference images exactly in style.

Game visual effects, no characters. Sprite sheet on an invisible, evenly spaced grid of 6 columns x 4 rows. One pose per cell, centered, fully inside its cell with a clear empty gap around it. Same character, same size, same colors and same feet height in every cell. Row 1 (relay_ribbon, 6 frames left to right): golden ribbon swirl appearing, spinning, vanishing. Row 2 (box_impact, 6 frames left to right): heavy landing dust with wood shavings. Row 3 (trampoline_ring, 6 frames left to right): pink spring ring expanding upward. Row 4 (page_flutter, 6 frames left to right): teal and cream pages scattering. Transparent background (PNG alpha); if that is impossible use one flat pure green #00FF00 background. No ground shadow, no grid lines, no borders, no text, no numbers, no watermark.
```

### 48. Efek menara

File: `fx_d.png` · Ukuran: 1536x1024 (mendatar) · Referensi: `fx_b`

```text
Cute 2D mobile game art, hand-painted cartoon style, thick uniform dark brown outline (#3A2418), soft cel shading, warm slightly muted colors, rounded chunky shapes, small expressive faces. Match the attached reference images exactly in style.

Game visual effects, no characters. Sprite sheet on an invisible, evenly spaced grid of 6 columns x 4 rows. One pose per cell, centered, fully inside its cell with a clear empty gap around it. Same character, same size, same colors and same feet height in every cell. Row 1 (light_on, 6 frames left to right): warm yellow light burst. Row 2 (light_off, 6 frames left to right): purple dark ripple shrinking. Row 3 (color_fill, 6 frames left to right): crayon strokes filling an empty rectangle shape. Row 4 (combo_star, 6 frames left to right): gold star popping with sparkles. Transparent background (PNG alpha); if that is impossible use one flat pure green #00FF00 background. No ground shadow, no grid lines, no borders, no text, no numbers, no watermark.
```

## I. Benda, ikon, dan stiker

### 49. Benda menara umum

File: `props_b.png` · Ukuran: 1536x1024 (mendatar) · Referensi: `props_atlas`

```text
Cute 2D mobile game art, hand-painted cartoon style, thick uniform dark brown outline (#3A2418), soft cel shading, warm slightly muted colors, rounded chunky shapes, small expressive faces. Match the attached reference images exactly in style.

Asset sheet on an invisible, evenly spaced grid of 4 columns x 3 rows, one object per cell, centered, all at a similar size, with a clear empty gap around each. In reading order: 1) golden ribbon loop pickup, glowing; 2) checkpoint flag made of a pencil and red cloth, lowered; 3) the same flag raised with sparkles; 4) tower entrance: a tall open book standing as an arch; 5) tower entrance closed with a paper lock; 6) finish trophy: a golden pencil cup; 7) red heart balloon that restores health; 8) arrow sign made of folded paper pointing up; 9) warning sign with a scribble swirl; 10) big yellow gem worth ten; 11) wooden clothespin hook; 12) paper medal ribbon. Transparent background (PNG alpha); if that is impossible use one flat pure green #00FF00 background. No ground shadow, no grid lines, no borders, no text, no numbers, no watermark.
```

### 50. Benda Gurun, Danau, Kota

File: `props_c.png` · Ukuran: 1536x1024 (mendatar) · Referensi: `props_atlas`

```text
Cute 2D mobile game art, hand-painted cartoon style, thick uniform dark brown outline (#3A2418), soft cel shading, warm slightly muted colors, rounded chunky shapes, small expressive faces. Match the attached reference images exactly in style.

Asset sheet on an invisible, evenly spaced grid of 4 columns x 3 rows, one object per cell, centered, all at a similar size, with a clear empty gap around each. In reading order: 1) small desk fan facing left; 2) small desk fan facing up; 3) cardboard cactus; 4) ink bottle leaking; 5) ink bubble; 6) fountain-pen spout; 7) street light lit; 8) the same street light unlit; 9) power socket with spark; 10) neon highlighter line, short; 11) coiled orange cable; 12) light bulb pickup. Transparent background (PNG alpha); if that is impossible use one flat pure green #00FF00 background. No ground shadow, no grid lines, no borders, no text, no numbers, no watermark.
```

### 51. Benda Laci dan Halaman Terakhir

File: `props_d.png` · Ukuran: 1536x1024 (mendatar) · Referensi: `props_atlas`

```text
Cute 2D mobile game art, hand-painted cartoon style, thick uniform dark brown outline (#3A2418), soft cel shading, warm slightly muted colors, rounded chunky shapes, small expressive faces. Match the attached reference images exactly in style.

Asset sheet on an invisible, evenly spaced grid of 4 columns x 3 rows, one object per cell, centered, all at a similar size, with a clear empty gap around each. In reading order: 1) brass drawer knob; 2) measuring tape stretched to the left; 3) horseshoe magnet; 4) old coin; 5) pile of buttons; 6) metronome made of a ruler; 7) yellow crayon stroke pickup; 8) pink crayon stroke pickup; 9) teal crayon stroke pickup; 10) pencil-sketched door; 11) the same door fully colored; 12) torn paper hole in the ground. Transparent background (PNG alpha); if that is impossible use one flat pure green #00FF00 background. No ground shadow, no grid lines, no borders, no text, no numbers, no watermark.
```

### 52. Ikon baru

File: `icons_b.png` · Ukuran: 1536x1024 (mendatar) · Referensi: `icons_atlas`

```text
Cute 2D mobile game art, hand-painted cartoon style, thick uniform dark brown outline (#3A2418), soft cel shading, warm slightly muted colors, rounded chunky shapes, small expressive faces. Match the attached reference images exactly in style.

Asset sheet on an invisible, evenly spaced grid of 4 columns x 3 rows, one object per cell, centered, all at a similar size, with a clear empty gap around each. In reading order: 1) relay: two hands passing a golden ribbon; 2) sharpener slam: yellow block with down arrow; 3) eraser wall kick: pink eraser bouncing off a wall; 4) book glide: open teal book with wind lines; 5) long ribbon upgrade; 6) waterproof book cover upgrade with a water drop; 7) super rubber upgrade: pink spring; 8) steel box upgrade: metal cube; 9) endless tower: tower with an infinity loop; 10) daily challenge: calendar page with a star; 11) bronze, silver and gold medals together; 12) stopwatch. Bold readable shapes for small buttons. Transparent background (PNG alpha); if that is impossible use one flat pure green #00FF00 background. No ground shadow, no grid lines, no borders, no text, no numbers, no watermark.
```

### 53. Stiker C

File: `stickers_c.png` · Ukuran: 1536x1024 (mendatar) · Referensi: `stickers_a`

```text
Cute 2D mobile game art, hand-painted cartoon style, thick uniform dark brown outline (#3A2418), soft cel shading, warm slightly muted colors, rounded chunky shapes, small expressive faces. Match the attached reference images exactly in style.

Asset sheet on an invisible, evenly spaced grid of 4 columns x 3 rows, one object per cell, centered, all at a similar size, with a clear empty gap around each. In reading order: 1) panda face; 2) fox face; 3) bunny face; 4) penguin; 5) turtle; 6) octopus; 7) butterfly; 8) ladybug; 9) sunflower; 10) cactus in a pot; 11) strawberry; 12) watermelon slice. Cute die-cut sticker look with a white border around each. Transparent background (PNG alpha); if that is impossible use one flat pure green #00FF00 background. No ground shadow, no grid lines, no borders, no text, no numbers, no watermark.
```

### 54. Stiker D

File: `stickers_d.png` · Ukuran: 1536x1024 (mendatar) · Referensi: `stickers_a`

```text
Cute 2D mobile game art, hand-painted cartoon style, thick uniform dark brown outline (#3A2418), soft cel shading, warm slightly muted colors, rounded chunky shapes, small expressive faces. Match the attached reference images exactly in style.

Asset sheet on an invisible, evenly spaced grid of 4 columns x 3 rows, one object per cell, centered, all at a similar size, with a clear empty gap around each. In reading order: 1) ice cream cone; 2) cupcake; 3) boba milk tea; 4) sushi; 5) game controller; 6) headphones; 7) camera; 8) paper plane; 9) umbrella; 10) snowflake; 11) little robot; 12) crystal ball. Cute die-cut sticker look with a white border around each. Transparent background (PNG alpha); if that is impossible use one flat pure green #00FF00 background. No ground shadow, no grid lines, no borders, no text, no numbers, no watermark.
```

## J. Cerita dan judul

### 55. Halaman Keempat

File: `halaman_gurun.png` · Ukuran: 1024x1024 (persegi) · Referensi: props_atlas (gambar rumah)

```text
Match the attached reference drawing in style.

Illustration in the style of a child's crayon and colored-pencil drawing on cream sketchbook paper with one torn edge, innocent wobbly lines, warm and touching: a paper boat sailing over sand dunes under a big fan-shaped sun, and one gray unfinished scribble watching from a hill. Full image, no text.
```

### 56. Halaman Kelima

File: `halaman_danau.png` · Ukuran: 1024x1024 (persegi) · Referensi: `halaman_gurun`

```text
Match the attached reference drawing in style.

Illustration in the style of a child's crayon and colored-pencil drawing on cream sketchbook paper with one torn edge, innocent wobbly lines, warm and touching: a girl with two short pigtails crying next to a spilled ink bottle on her drawing, the gray scribble half covered by ink. Full image, no text.
```

### 57. Halaman Keenam

File: `halaman_kota.png` · Ukuran: 1024x1024 (persegi) · Referensi: `halaman_gurun`

```text
Match the attached reference drawing in style.

Illustration in the style of a child's crayon and colored-pencil drawing on cream sketchbook paper with one torn edge, innocent wobbly lines, warm and touching: the same girl with two short pigtails searching under a desk lamp at night, holding a flashlight, papers everywhere. Full image, no text.
```

### 58. Halaman Ketujuh

File: `halaman_laci.png` · Ukuran: 1024x1024 (persegi) · Referensi: `halaman_gurun`

```text
Match the attached reference drawing in style.

Illustration in the style of a child's crayon and colored-pencil drawing on cream sketchbook paper with one torn edge, innocent wobbly lines, warm and touching: a 'lost drawing' style poster without any text, showing the gray scribble with a big heart around it, taped inside a drawer. Full image, no text.
```

### 59. Gambar tamat

File: `tamat_art.png` · Ukuran: 1024x1536 (tegak) · Referensi: `title_art`

```text
Cute 2D mobile game art, hand-painted cartoon style, thick uniform dark brown outline (#3A2418), soft cel shading, warm slightly muted colors, rounded chunky shapes, small expressive faces. Match the attached reference images exactly in style.

Ending illustration: on top of a sunlit open sketchbook, Raut (yellow sharpener), Hapus (blue-pink-cream eraser) and Pustaka (teal book) hug Kusut, now a finished smiling cloud-like creature colored in soft rainbow crayon. Behind them a tall window at sunrise and colorful drawings flying. Leave calm space in the top quarter for a title. Full image, no text.
```

### 60. Gambar judul baru

File: `title_menara.png` · Ukuran: 1024x1536 (tegak) · Referensi: `title_art`

```text
Cute 2D mobile game art, hand-painted cartoon style, thick uniform dark brown outline (#3A2418), soft cel shading, warm slightly muted colors, rounded chunky shapes, small expressive faces. Match the attached reference images exactly in style.

Key art for a climbing game: Raut (yellow sharpener), Hapus (blue-pink-cream eraser) and Pustaka (teal book) leaping up a dizzy tall tower of books, drawers and desk lamps, Hapus bouncing Pustaka upward with a golden ribbon linking them, a huge gray scribble monster flooding up from below. Dynamic upward view, sunset light. Leave calm space in the top quarter for the title and in the bottom fifth for buttons. Full image, no text.
```
