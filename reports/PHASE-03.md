# Fase 03 • Data lokal dan vault
Status **PASS** • 2026-12-30 WIB • revisi dasar `956e230` • Ubuntu 24.04 x64, container cloud

Data live kini tersimpan di perangkat, token masuk vault OS, dan layar Settings 07C berfungsi. Yang belum terbukti: biometrik dan dialog berkas di perangkat asli, serta vault di Android, Windows dan macOS.

## Perubahan dan keputusan
| Path | Isi |
|---|---|
| `packages/storage` | Skema Drift, migrasi, repository, kontrak vault, backup dan isi demo |
| `packages/core` | ID bertipe dan entitas bersama |
| `apps/devdock/lib/platform` | Adapter vault, biometrik dan dialog berkas |
| `apps/devdock/lib/features` | `lock`, `settings`, `backup`, `workspaces` |
| `apps/devdock/android` | Kode Kotlin untuk menyimpan berkas, izin biometrik, tema AppCompat |

- **Migrasi:** skema versi 2. Berkas disalin sebelum migrasi. Bila gagal, berkas asli dikembalikan. Berkas dari versi lebih baru ditolak dan tidak disentuh. Belum ada rilis dengan versi 1; versi itu ada sebagai fixture agar jalur migrasi teruji.
- **Vault:** gagal selalu berarti berhenti, tanpa cadangan teks polos. Data live terkunci bila koneksi tersimpan tidak bisa dibaca (D19).
- **Kunci aplikasi:** aktif setelah idle, saat start dan saat kembali dari latar. Menyalakan dan mematikannya butuh pembuktian yang sama. Di Linux tidak ditawarkan (D18).
- **Backup:** hanya metadata. Restore menambah data, tidak menimpa (D20).
- **Demo:** database, vault dan backup hanya di memori.
- Create workspace, Import backup, pilihan tema dan lipatan sidebar kini berfungsi dan tersimpan.

Audit paket vault Linux menemukan dua cacat, dan keduanya ditangani di adapter (D06).

## Hasil
| Perintah atau skenario | Host | Exit atau hasil | Bukti aman |
|---|---|---|---|
| `tool/check.sh`: format, analyze, test | Linux | 0 | 2 tes core, 29 storage, 74 aplikasi |
| Migrasi versi 1, skema sama dengan baru, gagal lalu kembali | Berkas SQLite | Lulus | `database_test.dart` |
| Restart: data tetap ada | Berkas SQLite dan aplikasi Linux di Xvfb | Lulus | Workspace dibuat lewat UI, lalu muncul lagi |
| Vault gagal: tidak ada koneksi baru, data terkunci | Fake | Lulus | `connections_test.dart`, `lock_test.dart` |
| Rahasia tanpa pemilik dibersihkan | Fake | Lulus | `connections_test.dart` |
| Relasi lintas workspace ditolak | SQLite memori | Lulus | `repositories_test.dart` |
| D: unlink VPS dari satu project | SQLite memori | Lulus | Project lain dan token tetap ada. Aplikasi belum punya kode jaringan |
| H: sentinel token palsu | SQLite, ekspor, log | Lulus | Tidak ada di berkas database, ekspor atau log |
| J: impor ulang, versi baru, 14 jenis berkas rusak | SQLite memori | Lulus | Isi database sama persis setelah penolakan |
| Golden 07C | Linux | Lulus | `golden_test.dart` |
| `OsVault` tanpa D-Bus | Aplikasi Linux | Exception tertangkap | Proses tetap hidup |
| `OsVault`, keyring terisi lalu terkunci | gnome-keyring | Exception, bukan "kosong" | Retry berhasil setelah dibuka |
| `OsVault`, 8 tulis paralel | gnome-keyring | Tidak ada yang hilang | Token palsu tidak ada sebagai teks polos di disk |
| `flutter build apk --debug` arm64 | Linux | 0 | Belum dijalankan di perangkat |
| `flutter build linux --debug` | Linux | 0 | Dibuka di Xvfb |
| CI: check, build apk, linux dan macos | GitHub Actions | Lulus | [Run 52640948821](https://github.com/AR-COMUNITY/DevDock/actions/runs/52640948821), commit `38095e4` |
| CI: build windows | GitHub Actions | Gagal, lalu lulus | Plugin `local_auth_windows` ditolak Visual Studio 2026. Diperbaiki di `9af8c4d`, [run 52642880194](https://github.com/AR-COMUNITY/DevDock/actions/runs/52642880194) |

## Verifikasi visual dan provider
- Tinjauan ada di [PHASE-03-VISUAL.md](PHASE-03-VISUAL.md). Golden 07C adalah baseline pertama.
- Tidak ada akun, token asli atau panggilan provider.

## Sisa pekerjaan
| Hambatan atau risiko | Mitigasi |
|---|---|
| Biometrik, Android Keystore dan simpan berkas belum dicoba di HP | Uji manual dengan APK: nyalakan Biometric lock, tutup lalu buka, ekspor dan impor |
| Vault Windows dan macOS belum dijalankan | Uji manual pada host masing-masing |
| Read-only baru tersimpan. Belum ada aksi yang bisa diblokir | Ditegakkan di pipeline aksi, SECURITY.md |
| Disconnect, unlink, ganti nama dan hapus workspace baru ada di repository | UI dibuat bersama layar Services dan Projects |
| Database berisi metadata tanpa enkripsi | Sesuai D05. Rahasia tidak pernah masuk database |
| Penutup tampilan di app switcher Android bergantung waktu sistem | Pertimbangkan `FLAG_SECURE` di fase 20 |
| Notifications hanya baris Settings | Fase 15 |

**Menjalankan ulang:** `tool/check.sh`. Setelah tabel berubah jalankan `dart run build_runner build` di `packages/storage`.

**Prasyarat fase 04:** terpenuhi.
