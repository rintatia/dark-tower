# Dark Tower

Game simulasi idle membangun menara bertema **dark fantasy** untuk Android (Godot 4.7.2). Bangun lantai ke atas, gali kripta ke bawah, isi dengan hunian vampir, toko grimoire, tungku jiwa, dan landmark terkutuk, lalu jaga penghuninya tetap bahagia.

Terinspirasi dari mekanik genre *tower builder* seperti Skyscraper Simulator. Semua kode, aset gambar, dan suara di repo ini **orisinal** dan dibuat lewat kode. Lihat [docs/ANALISA.md](docs/ANALISA.md) untuk analisa mekanik, rumus, dan daftar aset.

| Menara | Kripta | Menu bangun |
|---|---|---|
| ![](screenshots/mid.png) | ![](screenshots/crypt.png) | ![](screenshots/build_menu.png) |

## Cara main

- **Ketuk slot kosong** (+) untuk membangun ruangan. Tiap ruangan punya desain dan efek sendiri.
- **Lantai +** / ketuk langit: bangun lantai baru. **Gali Kripta** / ketuk tanah: gali ruang bawah tanah.
- **Mana & Darah** (pengganti listrik & air) hanya diproduksi di bawah tanah. Kalau kurang, semua pendapatan turun.
- Taruh ruangan yang **cocok** bersebelahan atau atas-bawah: +25% per pasangan.
- **Hiburan** menaikkan kebahagiaan hunian di sekitarnya. **Lift Tulang** harus di-upgrade saat menara makin tinggi.
- **Sucikan** ruangan yang terkutuk (kondisi < 40%), dan **tangani darurat** sebelum 25 detik habis.
- **Gargoyle** = pekerja. Rekrut lebih banyak supaya proyek berjalan bersamaan.
- Pendapatan tetap berjalan saat offline (50%, maks 8 jam).

## Build APK (GitHub Actions, gratis)

Setiap push ke `main` yang mengubah file game menjalankan workflow **Dark Tower Android debug APK**.

1. Buka tab **Actions** → *Dark Tower Android debug APK* (atau jalankan manual lewat **Run workflow**).
2. Setelah selesai, unduh artifact **Dark-Tower-Android-Debug-APK** → `DarkTower-debug.apk`.
3. Pasang di HP Android (ARM64, izinkan "instal dari sumber tidak dikenal").

Workflow **Dark Tower validation** menjalankan audit statis, impor proyek Godot, dan smoke test gameplay (113 pemeriksaan).

## Struktur

```
data/rooms.json         30 tipe ruangan: statistik, aturan, desain (warna + properti)
scripts/game_state.gd   simulasi: ekonomi, utilitas, kebahagiaan, darurat, misi, save/offline
scripts/art.gd          pustaka aset prosedural (40 properti + karakter + efek)
scripts/tower_view.gd   gambar menara, lingkungan, kamera geser, input ketuk
scripts/hud.gd          UI: bar sumber daya, panel bangun/info/lift/pekerja/misi/laporan
scripts/sfx.gd          suara sintetis
tests/                  audit statis, smoke test, pengambil screenshot
```

## Jalankan lokal

```
godot --path .                                                    # main
godot --headless --path . --script res://tests/gameplay_smoke.gd  # test
python tests/static_audit.py
```

## Mengubah desain ruangan

Edit entri ruangan di `data/rooms.json`:
`"wall"` warna dinding, `"accent"` warna cahaya, `"props"` daftar `[nama_properti, x 0–1, y 0–1]`. Nama properti yang tersedia ada di `DarkArt.prop()` (`scripts/art.gd`).
