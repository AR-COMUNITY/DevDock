# Fase 05 • Demo multi-project lengkap
Status PASS • 2026-12-30 • revisi dasar `a30f0c9` • host Ubuntu 24.04

Demo bisa dipakai penuh tanpa akun. Semua data palsu dan semua aksi berjalan di memori.

## Perubahan dan keputusan
| Path | Isi |
|---|---|
| `packages/core` | Status remote, deployment, data demo dari fixture |
| `packages/provider_sdk` | Kontrak DNS, variabel dan waktu respons. Server palsu yang bisa membangun ulang dan mengubah record |
| `packages/storage` | Aktivitas, deployment, preferensi tampilan, salinan offline, pengisian demo |
| `apps/devdock/lib/app` | Route bertingkat, breadcrumb, pencarian project, kelola workspace |
| `apps/devdock/lib/features` | Home, projects, deployments, services, DNS, activity dan layar review |

- Demo memakai transport, runner dan database yang sama dengan mode live. Servernya palsu dan alamatnya `*.devdock.invalid`, yang tidak pernah terselesaikan oleh DNS.
- Isi tambahan demo (hash, aktivitas, grafik, domain environment) dibuat deterministik dari `fixtures/demo.json`.
- Log build tidak disimpan. Teksnya dibersihkan dan nilai mirip rahasia disensor.
- Tanpa migrasi database. Dependensi baru di aplikasi: `fl_chart`. `dio` kini juga dipakai langsung untuk server demo.
- Keputusan baru: D26 dan D27.

**Bug yang ditemukan tes dan diperbaiki**
- Membuka layar yang membaca provider mengulang permintaan tanpa henti, karena `Connection` dibandingkan menurut identitas objek.
- Menyimpan record DNS di demo selalu berakhir Unknown, karena salah tipe di server palsu.

## Hasil
| Perintah atau skenario | Host | Exit atau hasil | Bukti aman |
|---|---|---|---|
| Format dan analyze | Linux | 0 | – |
| Test | Linux | 0 | 33 core, 76 provider SDK, 36 storage, 148 aplikasi |
| APK debug arm64 | Linux | 0 | Belum dijalankan di perangkat |
| A: Failed → Youra → View logs | Demo | Satu project, live 2bd9e81, galat API_URL dari 7fe91da | `demo_test.dart` |
| B: pindah saat refresh | Demo | Dua lalu enam project | `demo_test.dart` |
| C: impor dua kali | Demo | Tidak ada project ganda | `demo_test.dart` |
| D: unlink VPS bersama | Demo | Project lain tetap tertaut, nol permintaan tulis | `demo_test.dart` |
| E: Cancel, lalu read-only | Demo | Nol permintaan tulis pada keduanya | `demo_test.dart` |
| F: jawaban hilang | Demo | Satu permintaan tulis, Unknown, lalu terkonfirmasi setelah dicek | `demo_test.dart` |
| G: offline, restart, online | Demo | Umur data tampil, Retry memulihkan | `demo_test.dart` |
| Hitungan 6/4/1/1, filter, sort, preferensi setelah restart | Demo | Lulus | `demo_test.dart` |
| Ganti environment dan Back | Demo | Build tidak tercampur, Back naik satu halaman | `demo_test.dart`, `router_test.dart` |
| Redeploy gagal, isi variabel, redeploy berhasil | Demo | Badge Live berpindah, nilai rahasia tidak ada di database | `demo_test.dart` |
| 8 ukuran × 3 skala teks | Linux | Tanpa overflow | `layout_test.dart` |
| CI `1d53c88` | GitHub Actions | Check, APK, Linux dan Windows lulus. Build macOS tidak berjalan karena GitHub tidak menyediakan runner | [Run](https://github.com/AR-COMUNITY/DevDock/actions/runs/52651653002) |
| 16 golden | Linux | Lulus | [Review visual](PHASE-05-VISUAL.md) |

## Verifikasi visual dan provider
- Matriks dan selisih ada di [PHASE-05-VISUAL.md](PHASE-05-VISUAL.md).
- Seluruh hasil berasal dari provider palsu. Tidak ada akun, token asli atau HTTP nyata.

## Sisa pekerjaan
| Hambatan atau risiko | Mitigasi |
|---|---|
| Belum ada penyedia nyata. Di mode live, Connect service menampilkan "No services available yet" | Fase 06 |
| Visit site menampilkan alamat dan Copy link, belum membuka browser | Fase 06 |
| Kembali online belum terdeteksi sendiri. Data diperbarui lewat Retry, tarik ke bawah atau membuka ulang | Fase 15 |
| Prioritas MX belum ada di form | Fase 08 |
| Saat provider error 5xx, panel DNS tidak memakai salinan tersimpan. Hanya saat offline | Fase 08 |
| Terminal, SQL Editor dan API Client masih kosong | Fase 10, 12 dan 14 |
| Belum dicoba di perangkat, Windows, macOS dan TalkBack | APK dikirim ke pemilik, sisanya fase 18 |

**Menjalankan ulang:** `tool/check.sh`. Demo: `cd apps/devdock && flutter run -t lib/main_demo.dart`.

**Prasyarat fase 06:** terpenuhi untuk pengembangan. Uji ke GitHub asli butuh akun uji dan token milik pemilik.
