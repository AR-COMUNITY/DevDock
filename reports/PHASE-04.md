# Fase 04 • Provider SDK dan transport
Status **PASS** • 2026-12-30 WIB • revisi dasar `38095e4` • Ubuntu 24.04 x64, container cloud

Kontrak provider, transport dan jalur aksi bersama sudah ada dan teruji dengan provider palsu serta soket lokal. Belum ada provider nyata, dan belum ada layar yang memakainya. Tampilan aplikasi tidak berubah.

## Perubahan dan keputusan
| Path | Isi |
|---|---|
| `packages/core` | Kapabilitas, kode error, masa hidup permintaan, `ActionRunner` |
| `packages/provider_sdk` | Kontrak, registry, transport Dio, provider palsu dan injeksi gangguan |
| `packages/provider_testing` | Suite kontrak yang wajib dilalui setiap adapter |
| `packages/storage` | Riwayat aksi, pemeriksaan target, daftar project terdampak |
| `apps/devdock/lib/features/actions` | Menghubungkan aksi dengan kunci, read-only, workspace dan vault |
| `apps/devdock/windows/CMakeLists.txt` | Perbaikan build Windows dari fase 03 |

- **Transport:** token hanya dibaca di sini dan hanya dikirim di header ke satu origin. Error hanya membawa kode, tanpa URL, header atau pesan provider.
- **Baca:** maksimal 2 ulangan untuk timeout dan 5xx, antre 4 permintaan per akun, permintaan sama dikirim sekali, ikut `Retry-After`. Menunggu kuota paling lama 30 detik, selebihnya langsung melapor.
- **Tulis:** review, lalu konfirmasi, lalu baca ulang, lalu kirim sekali. Kunci, read-only, konteks dan masa berlaku diperiksa lagi tepat sebelum dikirim.
- **Riwayat aksi:** hanya ID dan hasil, disimpan 30 hari. Aksi yang terputus karena aplikasi mati menjadi Unknown. Tanpa migrasi, tabelnya sudah ada sejak fase 03.
- Keputusan baru: D22–D25. Satu penyimpangan kecil dari kontrak konseptual dicatat di D25.

## Hasil
| Perintah atau skenario | Host | Exit atau hasil | Bukti aman |
|---|---|---|---|
| Format dan analyze | Linux | 0 | – |
| Test | Linux | 0 | 33 core, 76 provider SDK, 33 storage, 80 aplikasi |
| 401, 403, 404, 409, 429, 5xx pada baca dan tulis | Fake | Lulus | `contract_suite.dart` |
| Token diperbarui sekali, 401 paralel berbagi satu pembaruan | Fake | Lulus | `transport_test.dart` |
| Cursor berulang, cursor tanpa akhir, halaman gagal di tengah | Fake | Lulus | `contract_suite.dart`, `transport_test.dart` |
| Redirect ke origin, port atau skema lain | Fake | Diblokir, satu permintaan | `transport_test.dart` |
| Field asing, ID berulang, 7 bentuk respons rusak | Fake | Lulus | `contract_suite.dart` |
| B: respons lama setelah pindah workspace | Aplikasi, widget test | Dibuang | `actions_test.dart` |
| Tulis saat read-only, terkunci, bukan anggota, terputus atau pindah workspace | Database, Settings dan kunci asli dengan server palsu | Nol permintaan tulis | `actions_test.dart`, `contract_suite.dart` |
| F: ketuk dua kali dan timeout | Fake | Satu permintaan, Unknown sampai baca ulang | `contract_suite.dart` |
| Koneksi putus setelah tulis terkirim | Soket lokal | Satu permintaan, Unknown | `transport_test.dart` |
| H: sentinel token palsu | Fake dan SQLite | Lulus | Hanya ada di header permintaan |
| I: data remote berubah sebelum konfirmasi | Fake | Ditolak, wajib review baru | `core/test/actions_test.dart` |
| Build APK, Linux, Windows dan macOS | GitHub Actions | Lulus | [Run 52644263700](https://github.com/AR-COMUNITY/DevDock/actions/runs/52644263700) |
| Uji ketajaman: 12 penjaga dirusak satu per satu | Linux | 12 tertangkap | Dijalankan di salinan repo |

## Verifikasi visual dan provider
- Tidak ada perubahan tampilan, jadi PNG 07 tidak dibandingkan ulang. Golden 07C tetap lulus.
- Semua hasil di atas berasal dari provider palsu. Tidak ada akun, token asli atau panggilan ke internet.

## Sisa pekerjaan
| Hambatan atau risiko | Mitigasi |
|---|---|
| HTTPS ke server provider belum pernah dicoba | Fase 06, dengan akun uji milik pemilik |
| Android rilis belum punya izin `INTERNET`, macOS belum punya izin jaringan | Tambahkan bersama adapter GitHub di fase 06 |
| Log Actions GitHub ada di origin lain, sedangkan transport memblokirnya | Tambahkan unduhan khusus tanpa token di fase 06 |
| Pembaruan token otomatis belum dipakai, karena token dibuat manual oleh pengguna | Perlu bila OAuth atau device flow dipilih |
| Celah kecil antara baca ulang dan tulis tetap ada bila provider tidak punya `If-Match` | Disampaikan di layar review, fase 07 dan 08 |
| Isi demo belum lewat provider palsu | Fase 05 |

**Menjalankan ulang:** `tool/check.sh`.

**Prasyarat fase 05:** terpenuhi.
