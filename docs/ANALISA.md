# Analisa: Skyscraper Simulator → Dark Tower

## 1. Sumber referensi

Referensi: **Skyscraper Simulator** (SayGames, paket `com.alexb.skyscraper`), game idle-tycoon membangun gedung pencakar langit.

Analisa ini disusun dari **deskripsi publik** game (halaman toko/listing). File APK **tidak diunduh atau dibongkar**, dan **tidak ada aset, kode, nama, atau teks** milik game asli yang disalin. Yang diambil hanya *ide mekanik umum* (genre tower-builder), lalu semua implementasinya ditulis ulang dari nol dengan tema dark fantasy.

## 2. Mekanik inti referensi → padanan Dark Tower

| Skyscraper Simulator (deskripsi publik) | Dark Tower (implementasi orisinal) | Di kode |
|---|---|---|
| Membangun di lahan kosong, menambah lantai ke atas dengan kecepatan sendiri | **Lantai +**: membangun lantai baru di atas, biaya naik ×1.32 per lantai | `build_floor()` |
| Menggali ke bawah tanah (basement) | **Gali Kripta**: menggali B1, B2, B3... biaya ×1.6 per kedalaman | `dig_crypt()` |
| Crane & pekerja yang diarahkan untuk membangun | **Pekerja Gargoyle**: tiap gargoyle mengerjakan 1 proyek, sisanya antre. Bisa direkrut atau dari *Sarang Gargoyle* | `jobs`, `_advance_jobs()`, `hire_worker()` |
| 50+ tipe ruangan: hunian, kantor/komersial, rekreasi | **30 tipe ruangan** dalam 5 kategori: Hunian, Toko & Usaha, Hiburan, Utilitas, Landmark | `data/rooms.json` |
| Ruangan dapat bonus bila bersebelahan dengan ruangan yang cocok | **Bonus tetangga**: +25% per pasangan cocok (kiri-kanan & atas-bawah) | `synergy_count()` |
| Listrik & air dari generator/pompa di basement, semua ruangan butuh keduanya | **Mana** (dari Sumur Mana / Tungku Jiwa) & **Darah** (dari Tangki Darah / Pompa Osuarium), hanya di bawah tanah. Kekurangan = semua pendapatan turun proporsional | `recompute()`, `utility_efficiency()` |
| Lift dengan halte & ekspres untuk perjalanan vertikal | **Lift Tulang** level 1–5. Lantai di luar jangkauan lift membuat penghuni kurang bahagia | `lift_reach()`, `upgrade_lift()` |
| Penghuni dengan rutinitas, perlu perbaikan agar tetap senang | **Kebahagiaan penghuni** (0–100) & **kondisi ruangan** yang menurun (kutukan). "Sucikan" = perbaikan | `step()`, `repair_room()` |
| Keadaan darurat yang harus ditangani | **Darurat**: Wabah Ghoul, Api Neraka, Poltergeist, Kebocoran Darah. 25 detik untuk ditangani; gagal = ruangan rusak parah & tetangga ikut terdampak | `trigger_emergency()`, `respond_emergency()` |
| Mini-quest dari penghuni | **16 misi berantai** + misi tak berujung | `QUESTS`, `_check_quest()` |
| Landmark unik (kolam atap, restoran tinggi, stasiun subway bawah tanah, museum) untuk pendapatan ekstra | **5 Landmark** lebar 3 slot: Kolam Kripta Langit (atap), Singgasana Tulang, Gerbang Katakomba (jalur bawah tanah), Aula Relik Kuno (museum), Altar Bulan Darah | `rooms.json` cat `landmark` |
| Pendapatan berjalan saat offline | **Pendapatan offline** 50% hingga maks 8 jam, proyek juga tetap jalan | `apply_offline()` |
| Laporan untuk memutuskan upgrade | **Laporan Menara**: pendapatan per kategori, utilitas, penghuni, rating | HUD `_render_report()` |
| — | **Tambahan Dark Tower**: siklus siang/malam (vampir bayar +50% di malam hari), rating bintang 1–5, Pecahan Jiwa untuk mempercepat proyek, upgrade ruangan Lv1–3 | |

## 3. Logika & rumus

Simulasi berjalan tiap **0,5 detik** (`SIM_STEP`).

- **Efisiensi utilitas** `E = min(Mana_supply/Mana_demand, Darah_supply/Darah_demand)` (maks 1).
- **Hunian**: `penghuni × sewa × (0.5 + bahagia/100) × (1 + 0.25·sinergi)`; vampir ×1.5 di malam hari.
- **Toko**: `income × faktor_pelanggan × (1 + 0.25·sinergi)`; `faktor_pelanggan = clamp(0.25 + (penghuni+pengunjung)/(jumlah_toko×6), 0.25, 1.6)`.
- **Semua ruangan** lalu dikali `level_mult (1 + 0.6·(lv−1)) × kondisi (<40% = ½) × E × (1 + bonus_global landmark)`. Ruangan yang sedang darurat menghasilkan 0.
- **Target kebahagiaan hunian**: `50 + bonus hiburan tetangga + 10·sinergi + bonus global − 4·(lantai di luar jangkauan lift) − 30 (bila terkutuk) − 45·(1−E) − 25 (bila darurat)`; nilai bergerak 2 poin/detik ke target.
- **Kondisi** turun 0,06%/detik × (1 − penangkal). Lingkaran Penangkal −25% (maks −75%).
- **Darurat**: peluang 0,6%/detik × (1 − penangkal), hanya bila ≥3 ruangan aktif.
- **Rating**: skor = `lantai×3 + kedalaman×2 + penghuni×0.6 + rata-rata bahagia×0.4 + landmark×20`; ambang ★2/★3/★4/★5 = 40/110/250/500.
- **Save**: JSON di `user://dark_tower_save.json`, autosave 30 detik + saat aplikasi dijeda/ditutup, rotasi 2 backup.

## 4. Daftar aset

Semua aset **dibuat lewat kode** (tidak ada file gambar/suara pihak ketiga), sehingga bebas hak cipta dan setiap ruangan punya desain sendiri.

**Gambar (`scripts/art.gd`, 40 "prop" + karakter):** bed, candle, banner, cauldron, potion_shelf, coffin, candelabra, window_arch, bookshelf, skull, desk, chains, ghost, throne, crystal, counter, barrel, table, anvil, fire, weapon_rack, bones, cage, raven, vault, plant, statue, altar, pool, lute, well, furnace, tank, pump, rune_circle, gargoyle, gate, torch, relic_case, moon; plus penghuni berjubah, kelelawar, gargoyle pembangun, dan efek darurat (api, ghoul, poltergeist, darah).

**Lingkungan (`scripts/tower_view.gd`):** langit gradasi siang/malam, bintang, bulan darah, siluet menara jauh (parallax), tanah & batu, kuburan, pohon mati, kabut, kelelawar, atap gotik 3 menara dengan bendera, lift tulang beranimasi, perancah konstruksi, retakan & arwah pada ruangan terkutuk.

**Desain ruangan:** setiap entri di `data/rooms.json` punya `wall` (warna dinding), `accent` (warna cahaya/aksen) dan `props` (`[nama, x, y]`) sendiri. Desain ini bisa diubah per ruangan tanpa menyentuh kode. Audit statis memastikan tidak ada dua ruangan dengan desain yang sama.

**Suara (`scripts/sfx.gd`):** klik, bangun, selesai, koin, alarm, error, dan dengung ambient, semuanya disintesis dari gelombang sinus/kotak saat game dibuka.

**Ikon:** `icon.svg` (menara gotik dengan bulan darah).

## 5. Daftar ruangan

| Kategori | Ruangan |
|---|---|
| Hunian | Sel Kultis, Loteng Penyihir, Suite Peti Vampir, Ruang Ahli Nujum (L4+), Aula Para Arwah (L6+), Penthouse Lich (L10+) |
| Toko & Usaha | Apotek Racun, Kedai Jiwa Tersesat, Pandai Besi Terkutuk, Pasar Tulang, Pos Gagak, Toko Grimoire, Lab Alkimia (L3+), Bank Jiwa (L8+) |
| Hiburan | Taman Bayangan, Kapel Abu, Pemandian Darah, Arena Tulang, Aula Penyair Ratapan |
| Utilitas (bawah tanah) | Sumur Mana, Tangki Darah, Tungku Jiwa (B2+), Pompa Osuarium (B2+), Lingkaran Penangkal, Sarang Gargoyle |
| Landmark | Gerbang Katakomba (B3+), Aula Relik Kuno (L4+), Singgasana Tulang (L8+), Kolam Kripta Langit (L12+), Altar Bulan Darah (L18+) |

## 6. Pengembangan lanjutan (permintaan tambahan)

| Permintaan | Implementasi |
|---|---|
| Bahasa Inggris semua | Semua teks game, data, NPC, misi dalam bahasa Inggris. Audit statis menolak teks UI berbahasa Indonesia. |
| Loading page | `scenes/boot.tscn`: menara pixel di bawah bulan darah, progress bar, tips; memuat scene utama di background. |
| Wajib pixel art, UI compact | Dunia dirender di SubViewport 1/3 resolusi (nearest), preview ruangan/kebun/dungeon juga. UI: kotak bevel pixel 9-slice, ikon bitmap 10x10, font Nunito ExtraBold yang mudah dibaca + Grenze Gotisch untuk judul (OFL). |
| Ukuran ruangan berbeda | Lantai 6 unit; ruangan lebar 1, 2, 3 unit; landmark 6 unit. |
| Lantai unlimited + bangunan baru tiap level | Biaya lantai ×1.2/lantai; Level Menara (XP dari bangun, misi, dungeon, alkimia, panen). 30 arketipe × 5 tier = 150 bangunan yang terbuka bertahap di level 1–34, plus bangunan Blueprint tak terbatas. |
| Misi unlimited & immersive | 3 misi aktif dari 8 NPC dengan dialog; prolog 4 misi lalu generator tak berujung (14 jenis tujuan, skala per level). |
| Alkimia + kelangkaan | Gabungkan 2 item apa saja → hasil deterministik per pasangan: Reagen, Elixir (buff), Relik (pasif, slot), Blueprint (bangunan baru). 5 kelangkaan: Common, Rare, Epic, Legendary, Mythic. Alchemy Lab menambah luck. |
| Farming | Kebun kuburan 2–8 petak; 6 jenis benih; Shadow Garden mempercepat. |
| Hunting | Dungeon katakomba: obor, pilih pintu, combat timing, bos, trofi & benih. |
| Collecting | Buku Kolektor 5 set kelangkaan dengan hadiah; codex penemuan. |
| Jual-beli | Black Market: stok bergilir tiap 10 menit, permintaan "HOT" ×1.4–2.5, Bone Market/Soul Bank menaikkan harga jual. |
| Tanpa iklan | Tidak ada iklan maupun pembelian; semua sumber daya dari dalam menara. |
