# Fase 01 • Fondasi Flutter
Status **PASS** • 2026-12-30 WIB • revisi dasar `f3b4e67` • Ubuntu 24.04.5 x64, container cloud

Aplikasi berjalan sebagai demo tanpa akun dan sebagai live yang mulai dari setup. Build debug keempat platform berhasil. Aplikasi baru dibuka di Linux, belum di Windows, macOS dan perangkat Android.

## Perubahan dan keputusan
| Path | Isi |
|---|---|
| `pubspec.yaml`, `pubspec.lock` | Pub workspace untuk `apps/*` dan `packages/*`, satu lockfile |
| `packages/core` | Dart murni: `Clock`, `SystemClock`, `FixedClock`, `WorkspaceId` |
| `apps/devdock/lib/app` | Bootstrap, environment demo dan live, provider, router, tema minimum, shell |
| `apps/devdock/lib/features` | Setup, halaman error, not found, layar bagian yang masih kosong |
| `apps/devdock/{android,linux,windows,macos}` | Runner dari `flutter create` di folder baru |
| `tool/`, `.github/workflows/ci.yml` | Pemeriksaan lokal, instalasi SDK terkunci dan CI |
| `README.md`, `docs/` | Cara menjalankan, keputusan D15, versi paket |

- **Runner:** nama tampilan DevDock, ID debug `io.github.arcomunity.devdock.debug`, auto backup Android dimatikan sesuai D06.
- **Navigasi:** bottom bar di bawah 600 dp, rail 72 sampai 959, sidebar 240 mulai 960. Keanggotaan workspace diperiksa di setiap rute.
- **Back:** dari bagian lain kembali ke Home, lalu keluar aplikasi. Dokumen tidak mengatur hal ini, jadi saya memakai kebiasaan Android.
- **Error:** detail error tidak tampil di layar. Pada mode release, log hanya memuat jenis error.
- Belum ada database, jadi tidak ada migrasi.

Tes menemukan tiga bug yang sudah diperbaiki: Back pada link tak dikenal, tombol Retry saat gagal mulai, dan fokus keyboard yang terjebak di halaman kosong.

## Hasil
| Perintah atau skenario | Host | Exit atau hasil | Bukti aman |
|---|---|---|---|
| `tool/check.sh`: format, analyze, test | Linux | 0 | 2 tes core dan 29 tes aplikasi lulus |
| Start live, demo, pindah dan kembali | Widget test | Lulus | Scope berbeda, live tetap kosong |
| Gagal mulai lalu Retry | Widget test | Lulus | Sentinel palsu tidak tampil |
| Deep link: 5 bentuk tidak valid, link valid, link saat berjalan | Widget test | Lulus | Not found, tombol menuju Home |
| Back dari bagian, halaman detail dan not found | Widget test | Lulus | – |
| Resize 390 → 768 → 1440 | Widget test | Lulus | State navigator tetap sama |
| Overflow di 8 ukuran, skala teks 1.0, 1.3, 2.0 | Widget test | Lulus | – |
| `flutter build apk --debug` | Linux | 0 | APK terbentuk |
| `flutter build linux --debug`, demo dan live | Linux | 0 | Keduanya dibuka di Xvfb dan tetap berjalan |
| CI: check, build apk dan linux | ubuntu-24.04 | Lulus | [Run 52625819269](https://github.com/AR-COMUNITY/DevDock/actions/runs/52625819269), commit `73ce9c5` |
| CI: `flutter build windows --debug` | windows-2025-vs2026 | Lulus | Run yang sama. Aplikasi belum dibuka |
| CI: `flutter build macos --debug` | macos-26-arm64 | Lulus | Run yang sama. Aplikasi belum dibuka |

## Verifikasi visual dan provider
- Tinjauan ada di [PHASE-01-VISUAL.md](PHASE-01-VISUAL.md). Desain tidak diubah. Golden belum dibuat.
- Tidak ada provider, jaringan atau token. Demo memakai data lokal tetap.

## Sisa pekerjaan
| Hambatan atau risiko | Mitigasi |
|---|---|
| Aplikasi belum dibuka di Windows dan macOS | Uji manual di host terkait |
| APK belum dibuka di perangkat | Uji di HP dengan perintah di README |
| Create workspace dan Import backup nonaktif | Fase 03, membutuhkan penyimpanan lokal |
| Deep link dari luar aplikasi belum didaftarkan di OS | Fase yang memerlukan callback. Rute internalnya sudah diuji |
| Rute `/unlock` belum ada | Fase 03 bersama kunci aplikasi |
| Tools belum punya jalan masuk di mobile | PNG mobile tidak menampilkannya, putuskan sebelum fase 10 |
| Ikon aplikasi masih bawaan Flutter | Sebelum rilis |

**Menjalankan ulang:** `tool/check.sh` dari root.

**Prasyarat fase 02:** terpenuhi. Font dan checksum ada di COMPATIBILITY.md.
