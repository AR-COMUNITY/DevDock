# Fase 06 • GitHub
Status PASS • 2026-12-30 • revisi dasar `1d53c88` • host Ubuntu 24.04

Akun GitHub bisa disambungkan dengan fine-grained token, repo bisa diimpor menjadi project, dan commit, pull request serta status Actions tampil di aplikasi. Semuanya baca saja. Pengujian memakai server GitHub palsu, belum dengan akun nyata.

## Perubahan dan keputusan
| Path | Isi |
|---|---|
| `providers/github` | Paket baru: adapter, pembaca log Actions dan server GitHub palsu |
| `packages/provider_sdk` | Kontrak `RepositoryReader`. Unduhan lewat satu tautan ke host terdaftar, tanpa token |
| `packages/storage` | Skema versi 3: nama workflow pada deployment. Run tanpa environment, koneksi yang ditolak, deduplikasi lintas akun |
| `apps/devdock/lib/features/services` | Alur token, pilihan pemilik, pencarian repo, preview impor dengan pilihan workspace dan project |
| `apps/devdock/lib/features/projects`, `deployments`, `activity` | Panel Repository, daftar CI runs, Open on GitHub, event push dan merge |
| `apps/devdock/android`, `macos` | Izin internet untuk rilis Android dan sandbox macOS |

- **Auth:** fine-grained token yang dibuat sendiri oleh pengguna. Tombol di aplikasi membuka halaman GitHub dengan izin baca yang sudah terisi. Device flow menunggu pemilik mendaftarkan GitHub App.
- **Token:** hanya di memori sampai Connect ditekan, lalu di vault. Tidak pernah masuk database.
- **Beberapa akun:** satu orang bisa menyambungkan token pribadi dan token tiap organisasi berdampingan.
- **CI bukan deployment:** run yang berhasil berlabel CI passed. Tidak dihitung sebagai Ready dan tidak pernah Live.
- **Migrasi:** versi 1 dan 2 naik ke versi 3 tanpa kehilangan data.
- Dependensi baru di aplikasi: `url_launcher`. Visit site kini membuka browser di mode live.
- Keputusan baru: D28 sampai D33. Matriks API ada di [github.md](../docs/providers/github.md).

**Bug yang ditemukan tes dan diperbaiki:** project yang baru diimpor tetap berstatus No CI runs sampai refresh berikutnya, karena sinkronisasi memakai data sebelum impor.

## Hasil
| Perintah atau skenario | Host | Exit atau hasil | Bukti aman |
|---|---|---|---|
| Format dan analyze | Linux | 0 | – |
| Test | Linux | 0 | 33 core, 87 provider SDK, 42 storage, 42 GitHub, 167 aplikasi |
| Dua akun, nama repo sama | GitHub palsu | Dua project: Shop dan Shop (aoyami) | `apps/devdock/test/github_test.dart` |
| Repo yang sama lewat dua akun | GitHub palsu | Ditandai Imported, tidak bisa diimpor lagi | Sama |
| C: impor dan refresh dua kali | GitHub palsu | Tidak ada project atau event ganda | Sama |
| Rename | GitHub palsu | Nama baru tampil, project tetap satu | Sama |
| 403 izin Actions dan pull request | GitHub palsu | No access di kartu, sisanya tetap terbaca | Sama |
| Akses repo dicabut (404) | GitHub palsu | Not found, status lama tidak ditampilkan, project tetap ada | Sama |
| Token dicabut (401) | GitHub palsu | Peringatan di Activity, permintaan berhenti. Akun lain ditolak saat Reconnect | Sama |
| Repo kosong | GitHub palsu | No commits yet dan No CI runs | Sama |
| Log lewat host lain | GitHub palsu | Token tidak ikut, host tak terdaftar ditolak | `transport_test.dart`, `providers/github/test` |
| Rahasia | Linux | Token dan tautan log tidak ada di database. Nol permintaan tulis | `github_test.dart` |
| CI `e3bf2f9` | GitHub Actions | Check, APK, Linux dan Windows lulus. Build macOS tidak berjalan karena GitHub tidak menyediakan runner, jadi izin jaringan dan plugin baru belum terbukti di macOS | [Run](https://github.com/AR-COMUNITY/DevDock/actions/runs/52655903333) |
| 16 golden demo | Linux | Lulus tanpa diperbarui | `golden_test.dart` |

## Verifikasi visual dan provider
- Layar 01, 02 dan 07 ditinjau dengan data GitHub: [PHASE-06-VISUAL.md](PHASE-06-VISUAL.md).
- Baca sandbox tidak dijalankan karena belum ada izin dan akun uji. HTTPS ke `api.github.com` jadi belum pernah dicoba.

## Sisa pekerjaan
| Hambatan atau risiko | Mitigasi |
|---|---|
| Belum diuji dengan akun nyata | Pemilik menyambungkan token miliknya di aplikasi, mode live, sebaiknya hanya untuk satu repo uji |
| Token harus dibuat manual | Device flow setelah pemilik mendaftarkan GitHub App |
| Rerun dan cancel run belum ada, pengguna diarahkan ke GitHub | Fase terpisah, perlu izin tulis |
| Izin token tidak bisa dibaca di muka | Izin yang kurang terlihat setelah impor |
| Batas sekunder GitHub berupa 403 tanpa `retry-after` terbaca sebagai No access | Refresh berikutnya memulihkan status |
| Perubahan branch default baru mempengaruhi daftar run setelah refresh berikutnya | Tarik ke bawah |
| Log sangat panjang hanya tampil 400 baris terakhir | Copy logs memuat semua yang diunduh |
| Belum dicoba di perangkat, Windows dan macOS | APK dikirim ke pemilik, sisanya fase 18 |

**Menjalankan ulang:** `tool/check.sh`. Hanya GitHub: `cd providers/github && dart test`, lalu `cd apps/devdock && flutter test test/github_test.dart`.

**Prasyarat fase 07:** terpenuhi. Vercel memakai kontrak dan alur token yang sama.
