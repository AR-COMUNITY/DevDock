# Fase 00 • Discovery dan keputusan teknis
Status **PASS** • 2026-12-30 WIB • revisi dasar `9726e03` • Ubuntu 24.04.5 x64, container cloud, 4 CPU, 15 GB RAM

Semua pekerjaan fase selesai. Fondasi demo dapat dimulai tanpa akun. Windows, macOS dan perangkat Android belum diuji karena host tidak tersedia. API provider diperiksa dari dokumentasi, bukan akun nyata.

## Perubahan dan keputusan
| Path | Isi |
|---|---|
| `docs/DECISIONS.md` | 13 keputusan, batas akses, aturan saat PNG dan fixture berbeda, urutan deliverable |
| `docs/COMPATIBILITY.md` | Versi yang dipin, dukungan OS, gap tiap host, paket dan checksum font |
| `docs/providers/*.md` | Matriks GitHub, Vercel, Cloudflare dan Supabase |
| `STATUS.md` | Baris fase 00 |

Tidak ada scaffold, kode runtime, kontrak atau migrasi di repo. Desain dan referensi tidak diubah.

Temuan yang mengubah rencana:
1. Vault Linux bawaan `flutter_secure_storage` mematikan aplikasi bila keyring tidak ada. Implementasi Secret Service pure-Dart memberi error yang bisa ditangani, jadi itu yang dipilih.
2. `flutter_web_auth_2` menggagalkan build Linux di Ubuntu 24.04, jadi tidak dipakai.
3. Flutter 3.50 memisahkan Material ke paket `material_ui`.
4. Supabase OAuth meminta client secret, jadi hanya scoped PAT yang dipakai.

## Hasil
Inventaris awal: 48 berkas panduan, tanpa kode Flutter. Seluruh checksum `SHA256SUMS.txt` cocok sebelum pekerjaan dimulai. Uji paket memakai proyek percobaan di luar repo.

| Perintah atau skenario | Host | Exit atau hasil | Bukti aman |
|---|---|---|---|
| Cari `flutter`, `dart`, Android SDK | Container awal | Tidak ada | Dipasang sementara di luar repo |
| Checksum arsip Flutter | Container | Cocok | SHA-256 di COMPATIBILITY.md |
| `flutter --version`, `dart --version` | Container | 0 | 3.50.4 dan 3.14.4 |
| `flutter doctor -v` awal | Container | 0, 2 masalah | Android SDK dan GTK 3 tidak ada |
| `flutter doctor -v` setelah pemulihan | Container | Android dan Linux ✓ | SDK 36.0.0, Java 21 |
| `flutter pub get` dengan pub workspace | Container | 0 | App dan satu paket Dart |
| `flutter analyze` | Container | 0 | No issues found |
| `flutter test` | Container | 0, 2 lulus | Foreign key dan unique Drift, render shell |
| `flutter build linux --debug` dengan `flutter_web_auth_2` | Container | 1 | `webkit2gtk-4.0` tidak ditemukan |
| `flutter build linux --debug` tanpa paket itu | Container | 0, 42 detik | Bundle terbentuk |
| `flutter build apk --debug` pertama | Container | 1 | Maven Central 429, notifikasi meminta compileSdk 37 |
| `flutter build apk --debug` ulang tanpa paket notifikasi | Container | 0 | min 24, target 36, tiga ABI |
| Vault Linux default tanpa keyring | Xvfb | Proses mati | `LibsecretError` |
| Vault Linux pure-Dart tanpa keyring | Xvfb | 0, error tertangkap | `DBusServiceUnknownException` |
| Kedua vault dengan gnome-keyring | Xvfb | Tulis, baca, hapus lulus | Sentinel palsu |
| Build Windows dan macOS | – | Tidak dijalankan | Host tidak ada |

Lisensi Android SDK diterima di container sementara agar build dapat diuji.

## Verifikasi visual dan provider
- **PNG:** kedelapan berkas, 14 layar, sudah dibuka dan dibandingkan dengan UI.md serta fixture. Perbedaannya dan aturan penyelesaiannya tercatat di DECISIONS.md.
- **Hitungan:** rumus grid menghasilkan 3 kolom pada 1440 dan 4 pada 1728. Kontras teks token lulus 4,5:1.
- **Baseline dan golden:** belum ada, karena tidak ada UI yang dibuat. `templates/VISUAL.md` belum diperlukan.
- **Provider:** path, izin dan kuota dicocokkan dengan dokumentasi serta OpenAPI resmi. Tidak ada operasi live, fake atau token.

## Sisa pekerjaan
| Hambatan atau risiko | Mitigasi |
|---|---|
| Windows dan macOS belum diuji | Runner OS terkait, langkah di COMPATIBILITY.md |
| APK belum dijalankan | Uji di HP pada fase 01. Container tidak punya `/dev/kvm` |
| Paket vault Linux pilihan masih 0.1.0 | Interface vault, audit dan uji ulang di fase 03 |
| `xterm` tidak diperbarui sejak Februari 2024 | Evaluasi ulang sebelum fase 10 |
| Redirect OAuth native Vercel dan Cloudflare belum terbukti | Token lebih dahulu |
| `SHA256SUMS.txt` memuat paket awal, jadi `STATUS.md` tidak lagi cocok | Berkas tidak diubah, pemilik menentukan apakah perlu diperbarui |

**Menjalankan ulang:** ikuti pin dan perintah di COMPATIBILITY.md, lalu `flutter doctor -v`.

**Prasyarat fase 01:** Flutter 3.50.4 terpasang. Tidak perlu akun, token atau keputusan pemilik. Package ID debug sementara dapat dipakai.
