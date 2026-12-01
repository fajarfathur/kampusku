# KampusKu (Flutter)

Fitur: login/registrasi lokal, dashboard, jadwal kuliah (deteksi bentrok), tugas (filter, cari, prioritas),
Pomodoro + statistik, kalkulator IP/IPK/target, Kanban kelompok + laporan kontribusi, mode gelap.
State management: Provider. Penyimpanan: shared_preferences (offline-first).

## Build APK
1. Pasang Flutter SDK (>= 3.19) dan Android SDK.
2. `flutter create --org id.kampusku --project-name kampusku kampusku_app`
3. Salin `lib/`, `test/`, dan `pubspec.yaml` dari folder ini ke `kampusku_app/` (timpa file yang ada).
4. `cd kampusku_app && flutter pub get`
5. `flutter test` lalu `flutter run` (uji di emulator/HP).
6. `flutter build apk --release` -> hasil: `build/app/outputs/flutter-apk/app-release.apk`

Catatan: Kode belum pernah dikompilasi di lingkungan pembuatnya. Jika `flutter analyze` memunculkan
peringatan (mis. `value` pada DropdownButtonFormField yang deprecated di Flutter terbaru), aplikasi tetap berjalan.

## Tabel Blackbox Testing (isi Pass/Fail setelah benar-benar diuji)
| No | Fitur | Skenario | Hasil diharapkan | Status |
|----|-------|----------|------------------|--------|
| 1 | Validasi form tugas | Simpan dengan judul kosong | Muncul pesan validasi, data tidak disimpan | belum diuji |
| 2 | Logika bisnis IP | A 3 SKS + B 3 SKS | IP = 3,50 | belum diuji |
| 3 | Navigasi | Ketuk tugas di daftar | Masuk detail dengan data benar | belum diuji |
| 4 | Input tidak valid | Email "abc" saat login | Pesan format email tidak valid | belum diuji |
| 5 | Pengelolaan data | Tambah, edit, hapus jadwal | Data berubah sesuai tindakan | belum diuji |
| 6 | Jadwal bentrok | Tambah kuliah jam bertabrakan | Ditolak dengan pesan bentrok | belum diuji |
