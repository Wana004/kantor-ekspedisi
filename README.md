# Kantor Ekspedisi (versi 1)

Game manajemen kantor ekspedisi fiktif, dibuat dengan Godot 4 (GDScript).
Kamu jadi bos: pilih kantor, rekrut karyawan, atur posisi, lalu mainkan hari demi hari.

## Cara main
1. Pilih kantor dan beri nama perusahaan (nama fiktif).
2. Menu **Rekrut**: pasang lowongan, pilih pelamar (lihat statistik dan sifatnya).
3. Menu **Tim**: atur posisi (sortir, kurir, gudang, CS), istirahat, latih, gaji, bonus, pecat.
4. Menu **Kantor**: tekan *Mulai Hari*. Lihat hasilnya di **Laporan**.

Progres tersimpan otomatis di `user://save_v1.json`.

## Menjalankan di komputer
Buka folder ini di Godot 4.3 atau lebih baru, lalu tekan F5.

## Build APK lewat GitHub
1. Push folder ini ke repo GitHub (branch `main`).
2. Buka tab **Actions** > **Build APK**. Workflow jalan otomatis tiap push, atau klik *Run workflow*.
3. Setelah selesai, download APK dari bagian **Artifacts**, lalu pasang di HP.

Catatan: workflow dan `export_presets.cfg` belum diuji di mesin asli. Kalau gagal,
salin log merahnya dan kirim ke Claude untuk diperbaiki. APK ini adalah build *debug*;
build rilis (Play Store) butuh keystore sendiri.

## Struktur
- `scripts/game_data.gd`: angka keseimbangan, kantor, sifat, nama.
- `scripts/game_state.gd`: logika hari kerja, aksi pemain, simpan/muat.
- `scripts/main.gd`: seluruh tampilan (dibuat lewat kode).
