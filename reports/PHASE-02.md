# Fase 02 • Design system dan shell
Status **PASS** • 2026-12-30 WIB • revisi dasar `ed469de` • Ubuntu 24.04.5 x64, container cloud

Token, font, komponen bersama dan shell sudah jadi, beserta katalog internal. Halaman bagian masih kosong sampai fase 05.

## Perubahan dan keputusan
| Path di `apps/devdock` | Isi |
|---|---|
| `lib/ui/theme` | `AppColors` dark dan light sebagai ThemeExtension, jarak, radius, ukuran teks, tema Material |
| `lib/ui/widgets` | Kartu, status, ikon provider, avatar, tombol, input, chip, menu, sheet, dialog, skeleton, AsyncPanel, grafik kecil, kartu dan baris project, grid adaptif |
| `lib/app/shell` | Sidebar lipat, rail, bottom bar, header, pemilih workspace, pencarian Ctrl+K dan Cmd+K |
| `lib/catalog`, `lib/main_catalog.dart` | Katalog semua state dengan pilihan tema dan skala teks. Entry point terpisah, tidak dipakai aplikasi rilis |
| `assets/fonts` | Geist dan Geist Mono, 8 berkas cocok dengan checksum, plus lisensi OFL |
| `test_visual` | Alat render untuk review. Tidak dijalankan di CI |

- **Logo:** Cloudflare mensyaratkan izin tertulis, jadi memakai ikon awan netral (D16).
- **Light mode:** palet dibuat sendiri karena `tokens.json` hanya memuat dark (D17). Belum ada tombolnya di aplikasi.
- **AsyncPanel:** isi error tidak pernah ditampilkan, karena bisa memuat data jarak jauh.
- **Bell** membuka daftar notifikasi kosong. Isinya datang di fase 15.
- `ResourceRow`, `ActivityTimeline`, `LogViewer`, `ConfirmDiff` dan `EnvironmentPicker` tidak diminta prompt fase ini. Komponen itu dibuat bersama layarnya mulai fase 05.
- Tidak ada migrasi. Paket baru hanya `package_config` untuk alat render.

Tes menemukan dua bug yang sudah diperbaiki: target sentuh rail hanya 47 dp, dan Enter cepat di pencarian memakai hasil lama.

## Hasil
| Perintah atau skenario | Host | Exit atau hasil | Bukti aman |
|---|---|---|---|
| `tool/check.sh`: format, analyze, test | Linux | 0 | 2 tes core dan 54 tes aplikasi lulus |
| Token dark sama dengan `fixtures/tokens.json` | Unit test | Lulus | – |
| Kontras dark dan light | Unit test | Lulus | Teks dan merah 4.5:1, penanda status 3:1 |
| Katalog di 6 lebar, 360–1728, skala 1.0, 1.3, 2.0 | Widget test | Lulus | Tidak ada overflow |
| Target sentuh 48 dp dan label, katalog dark dan light serta shell | Widget test | Lulus | Pedoman aksesibilitas Flutter |
| Back menutup sheet, Escape menutup dialog dan mengembalikan fokus | Widget test | Lulus | – |
| Sheet tetap di atas keyboard | Widget test | Lulus | – |
| Pin dan menu tidak membuka kartu | Widget test | Lulus | – |
| Lipat sidebar, Ctrl+K, Cmd+K, ganti workspace | Widget test | Lulus | – |
| `flutter build apk --debug` arm64 | Linux | 0 | – |
| `flutter build linux --debug`, live dan katalog | Linux | 0 | Katalog dibuka di Xvfb |
| CI: check dan build debug apk, linux, windows, macos | GitHub Actions | Lulus | [Run 52635796553](https://github.com/AR-COMUNITY/DevDock/actions/runs/52635796553), commit `d3042e0`. Aplikasi belum dibuka di Windows dan macOS |

## Verifikasi visual dan provider
- Tinjauan dan selisihnya ada di [PHASE-02-VISUAL.md](PHASE-02-VISUAL.md). Baseline golden belum dibuat.
- Tidak ada provider, jaringan atau token yang dipakai.

## Sisa pekerjaan
| Hambatan atau risiko | Mitigasi |
|---|---|
| Garis kontrol dari token berkontras rendah, 1.4:1 | Token dari spesifikasi, jadi tidak diubah. Putuskan saat perapian UI. Fokus keyboard memakai garis putih |
| Lipatan sidebar belum tersimpan setelah aplikasi ditutup | Fase 03 |
| Belum diuji di perangkat Android dan TalkBack | Uji manual dengan APK |
| Perapian UI akhir | Dicatat di ROADMAP sesuai permintaan pemilik |

**Menjalankan ulang:** `tool/check.sh`. Untuk render: `cd apps/devdock && flutter test --update-goldens test_visual`.

**Prasyarat fase 03:** terpenuhi.
