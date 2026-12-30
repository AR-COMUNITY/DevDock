# Keputusan teknis
Hasil fase 00 • dicek 2026-12-30 WIB • revisi dasar `9726e03`

Penanda: **F** = fakta dari dokumentasi resmi atau uji di sini, **A** = asumsi yang harus dibuktikan pada fase terkait. Versi dan dukungan per OS ada di [COMPATIBILITY.md](COMPATIBILITY.md).

## Ringkasan
| ID | Keputusan | Status | Dasar |
|---|---|---|---|
| D01 | Flutter 3.50.4 stable, Dart 3.14.4 | Ditetapkan | F [rilis resmi](https://storage.googleapis.com/flutter_infra_release/releases/releases_linux.json), checksum cocok, terpasang |
| D02 | Pub workspaces dari root, tanpa Melos | Ditetapkan | F [dart.dev](https://dart.dev/tools/pub/workspaces), glob butuh Dart 3.11+, diuji |
| D03 | Import `package:material_ui/material_ui.dart` | Ditetapkan | F [material_ui](https://pub.dev/packages/material_ui), template Flutter 3.50 memakainya |
| D04 | Riverpod, GoRouter, Dio | Ditetapkan | F kompilasi dan resolusi lulus |
| D05 | Drift + `sqlite3` 3.x, tanpa `sqlite3_flutter_libs` | Ditetapkan | F paket lama berstatus [EOL](https://pub.dev/packages/sqlite3_flutter_libs), uji FK dan unique lulus |
| D06 | `flutter_secure_storage`, implementasi Secret Service pure-Dart di Linux | Ditetapkan, diaudit di fase 03 | F uji di sini, lihat bawah |
| D07 | Tidak memakai `flutter_web_auth_2` | Ditetapkan | F build Linux gagal, lihat bawah |
| D08 | Token terbatas buatan pengguna sebagai jalur auth pertama untuk empat provider inti | Ditetapkan | F [matriks provider](providers/) |
| D09 | Geist dan Geist Mono dibundel dari paket npm resmi `geist` 1.10.0 | Ditetapkan, dipakai sejak fase 02 | F [OFL-1.1](https://github.com/vercel/geist-font), checksum di COMPATIBILITY |
| D10 | Ikon `lucide_icons_flutter`, logo provider sebagai SVG terpisah | Ditetapkan, hak merek belum | F semua ikon acuan ada kecuali GitHub |
| D11 | `fl_chart` untuk grafik | Ditetapkan | F kompilasi dan render lulus |
| D12 | `xterm` + `dartssh2` untuk fase 10 | Belum pasti | xterm rilis terakhir 2024-02-27 |
| D13 | Package ID debug `io.github.arcomunity.devdock.debug` | Sementara | Belum disetujui pemilik |
| D14 | Tab mobile Overview, Deployments, Activity untuk semua project | Ditetapkan | Disetujui pemilik 2026-12-30 |
| D15 | Demo dan live memakai entry point serta `ProviderScope` terpisah | Ditetapkan | F diuji di fase 01 |
| D16 | Logo GitHub, Vercel dan Supabase dipakai utuh, Cloudflare memakai ikon awan netral | Ditetapkan | F aturan merek tiap provider |
| D17 | Warna light mode ditentukan sendiri karena tokens.json hanya memuat dark | Usulan, menunggu persetujuan pemilik | F kontras diuji, bisa dicoba di Settings |
| D18 | Tanpa kunci aplikasi di Linux | Ditetapkan | F `local_auth` tidak mendukung Linux |
| D19 | Vault gagal mengunci data live | Ditetapkan | F diuji di Linux |
| D20 | Restore menambah, tidak menimpa | Ditetapkan | F diuji |
| D21 | Pengaturan perangkat tidak ikut backup | Ditetapkan | F diuji |
| D22 | Token dan HTTP hanya ada di `ProviderTransport`, satu origin HTTPS per adapter. Redirect ke origin lain diblokir | Ditetapkan | F diuji |
| D23 | Tulis hanya lewat `ActionRunner`. Izinnya sekali pakai dan diperiksa lagi tepat sebelum dikirim | Ditetapkan | F diuji |
| D24 | Tulis yang tidak terbukti ditolak berstatus Unknown, tidak pernah diulang otomatis | Ditetapkan | F sumber Dio 5.12.0: `connectionError` juga muncul setelah permintaan terkirim. Diuji dengan soket |
| D25 | `identify` menerima `RequestContext`, bukan `SessionRef` saja seperti di PROVIDERS.md, agar punya batas waktu dan bisa dibatalkan | Ditetapkan | F diuji |
| D26 | Mode read-only menahan perubahan di provider saja. Menata data lokal seperti rename, pin dan arsip tetap boleh | Ditetapkan | F diuji |
| D27 | Entitas `Connection` dibandingkan menurut nilai, agar membaca ulang database tidak memicu permintaan baru | Ditetapkan | F diuji |
| D28 | Transport boleh mengikuti satu tautan ke host lain yang terdaftar (`readLinked`), tanpa token dan tanpa header provider. Dipakai untuk log GitHub. Redirect lain ke origin asing tetap diblokir (D22) | Ditetapkan | Diuji |
| D29 | Status `passed` untuk pemeriksaan kode, terpisah dari `ready`. CI yang berhasil tidak pernah menjadi live dan tidak masuk hitungan Ready | Ditetapkan | Diuji |
| D30 | `scopeId` koneksi GitHub berisi ID pemilik repo. Satu orang bisa menyambungkan token pribadi dan token organisasi sekaligus | Ditetapkan | Diuji |
| D31 | Repo dibaca lewat nama terakhir, lalu ID-nya dicocokkan. Repo yang sama dari dua akun dihitung satu saat impor | Ditetapkan | Diuji |
| D32 | Token yang ditempel hanya ada di memori sampai Connect ditekan, lalu pindah ke vault. Jawaban 401 mengubah koneksi menjadi needs relink dan menghentikan permintaan | Ditetapkan | Diuji |
| D33 | Tautan dibuka di browser lewat `url_launcher`. Demo tetap menampilkan alamat saja karena situsnya tidak ada | Ditetapkan | Kompilasi, belum di perangkat |

## Penjelasan
### D01–D02 Versi dan dependency
- Toolchain dipin persis di CI dan dicatat di repo. Upgrade Flutter dilakukan sebagai perubahan tersendiri dengan analyze, test, golden dan build ulang.
- Root memuat `pubspec.yaml` dengan `workspace: [apps/*, packages/*, providers/*]`. Setiap anggota memakai `resolution: workspace`. Tambahkan pola glob saat folder pertama kali dipakai.
- Satu `pubspec.lock` di root. Rentang memakai caret, sedangkan lockfile menjadi sumber versi persis. CI memakai `flutter pub get --enforce-lockfile`. Lockfile di-commit setelah review pemilik sesuai ARCHITECTURE.md.
- Tambahkan package hanya pada fase yang memakainya. Paket tanpa publisher terverifikasi perlu alasan tertulis.
- Fallback bila workspace bermasalah: path dependency biasa.

### D03 Material terpisah dari framework
Sejak 3.50 proyek baru memakai `material_ui`. Import lama `package:flutter/material.dart` masih ada, tetapi jangan dicampur. Paket pihak ketiga yang masih memakai import lama dapat dijembatani dengan `MaterialUiCompatibilityBridge`. Kebutuhan bridge untuk `fl_chart` dan `xterm` diperiksa saat dipakai (A).

### D05 SQLite
`sqlite3` 3.x membawa binary melalui build hook. Build pertama mengunduh aset prebuilt, jadi runner tanpa internet perlu cache. Enkripsi database (`sqlite3mc` atau SQLCipher) tersedia, tetapi tidak dipilih: rahasia tidak pernah masuk Drift.

### D06 Vault
| Uji di Ubuntu 24.04 | Tanpa keyring | Dengan gnome-keyring |
|---|---|---|
| `flutter_secure_storage_linux` 3.0.3 (default) | Proses mati, `terminate … LibsecretError` | Tulis, baca, hapus lulus |
| `flutter_secure_storage_linux_secret_service` 0.1.0 | Exception Dart yang bisa ditangkap, exit 0 | Tulis, baca, hapus lulus |

- SECURITY.md meminta fail closed. Implementasi default tidak memungkinkannya, karena proses mati sebelum kode Dart berjalan.
- Risiko pilihan ini: paket masih 0.1.0 dan pemakaiannya kecil. Vault dibungkus interface sendiri.
- Audit fase 03 atas kode paket menemukan dua cacat. Keduanya ditangani di `OsVault`:
  - Start yang gagal diingat selamanya, jadi mencoba lagi percuma. `OsVault` membuat instance baru setelah gagal.
  - Semua rahasia disimpan dalam satu item yang ditulis ulang, jadi tulis paralel saling menimpa. `OsVault` menjalankan satu panggilan dalam satu waktu.
- Rahasia lewat D-Bus sesi tanpa enkripsi tambahan (algoritma `plain`). Itu perilaku Secret Service yang umum, dan proses lain milik pengguna yang sama memang di luar model ancaman.
- Fallback: implementasi default dengan pemeriksaan D-Bus sebelum plugin dipanggil.
- Android: matikan auto backup, karena [dokumentasi paket](https://pub.dev/packages/flutter_secure_storage) memperingatkan kegagalan membuka kunci setelah restore.
- Tidak pernah memakai fallback plaintext. Tanpa vault, koneksi baru ditolak dan mode demo tetap berjalan.
- Android: `resetOnError` dimatikan. Bawaannya menghapus semua rahasia setelah satu kali gagal baca.
- macOS memakai Keychain biasa (`usesDataProtectionKeychain: false`), karena varian data protection butuh provisioning profile.
- Kunci aplikasi memakai `local_auth` di Android, Windows dan macOS. Untuk Linux lihat D18.

### D07–D08 Autentikasi native
- `flutter_web_auth_2` menarik `desktop_webview_window`, yang meminta `webkit2gtk-4.0`. Ubuntu 24.04 hanya menyediakan 4.1, sehingga CMake gagal.
- Tidak ada client secret dalam aplikasi. Tidak ada backend DevDock.

| Provider | Jalur pertama | Jalur berikutnya |
|---|---|---|
| GitHub | Fine-grained PAT | Device flow, tidak butuh client secret |
| Vercel | Access token dengan scope tim atau project | OAuth PKCE tanpa secret, menunggu izin API keluar dari private beta |
| Cloudflare | API token dengan izin per zone | OAuth PKCE, butuh client publik dan verifikasi domain |
| Supabase | Scoped PAT | Tidak ada. Dokumentasi OAuth meminta client secret |

Jalur OAuth berikutnya memakai browser sistem lewat `url_launcher`. Callback memakai loopback di desktop dan `app_links` di Android. Penerimaan redirect loopback atau custom scheme oleh Vercel dan Cloudflare belum terbukti (A).

### D09–D10 Font dan ikon
- Bundel hanya bobot 400, 500, 600 dan 700 serta berkas lisensi OFL. Jangan memakai `google_fonts`, karena paket itu dapat mengunduh font saat runtime.
- Lucide tidak punya logo GitHub. Logo GitHub, Vercel, Cloudflare dan Supabase tersedia di [simple-icons](https://github.com/simple-icons/simple-icons) 16.42.0 (CC0, satu warna). Lisensi berkas tidak memberi hak merek. Pedoman merek tiap provider diperiksa di fase 02, termasuk versi berwarna Cloudflare dan Supabase pada PNG.

### D13 Identitas debug
- Release memakai basis `io.github.arcomunity.devdock`, debug menambah `.debug` agar keduanya bisa terpasang berdampingan.
- Tanda hubung pada nama organisasi dihapus karena tidak sah di Android. ID final harus dipilih pemilik sebelum rilis, karena tidak bisa diganti setelah terbit di Play Store.

### D14 Tab detail project
- Di mobile semua project memakai urutan Overview, Deployments, Activity. Baris tab dapat digeser bila tidak muat. Ini menambah Activity pada 03A dan Deployments pada 05B. Gaya visual tidak berubah.
- Di desktop susunan tab mengikuti PNG 04 dan 06. Aktivitas tampil sebagai panel Recent activity di Overview.
- Activity memakai `ActivityTimeline` dengan data yang disaring per project. Golden 03A dan 05B dinilai terhadap keputusan ini, bukan terhadap jumlah tab di PNG.

### D15 Demo dan live
- `lib/main.dart` membuka live, `lib/main_demo.dart` membuka demo. Berpindah lewat Try demo atau Exit demo membuat scope baru, jadi state tidak terbawa.
- Sejak fase 03 demo diisi dari `assets/demo.json` ke database di memori. Berkas itu salinan `fixtures/demo.json`, dan sebuah tes membandingkan keduanya. Dokumen dan PNG tetap di luar bundle.
- Setiap halaman harus punya minimal satu node fokus. Tanpa itu Tab terjebak di navigator bersarang dan sidebar tidak bisa dicapai.
- Link tak dikenal ditangani rute penampung. `errorBuilder` saja membuat `go_router` 18.2.1 melempar error saat Back ditekan.

### D16 Logo provider
- GitHub, Vercel dan Supabase melarang logonya diubah, jadi bentuk dan warnanya dibiarkan. Sumbernya ada di COMPATIBILITY.md.
- [Cloudflare](https://www.cloudflare.com/trademark/) mensyaratkan izin tertulis untuk memakai logonya. PNG memuat logo itu, tetapi aplikasi memakai ikon awan Lucide sampai pemilik mendapat izin.

### D17 Light mode
- `AppColors.light` memakai peran warna yang sama dengan dark. Teks utama dan sekunder minimal 4.5:1, penanda status minimal 3:1.
- Dark tetap default. Pilihan tema ada di Settings sejak fase 03.

### D18 Kunci aplikasi di Linux
- Biometric lock dan Auto-lock disembunyikan di Linux. Pengguna memakai kunci layar OS.
- PIN buatan sendiri tidak dipilih. Metadata lokal tidak dienkripsi, jadi PIN hanya menutup tampilan dan memberi rasa aman yang keliru.

### D19 Vault tidak tersedia
- Bila ada koneksi tersimpan dan vault tidak menjawab saat start, aplikasi terkunci di `/unlock`. Pilihannya Retry, lanjut tanpa akses tersimpan setelah konfirmasi, atau demo.
- Bila belum ada koneksi, aplikasi tetap terbuka dan keychain tidak disentuh.
- Menyambung akun selalu menulis vault dahulu, baru metadata. Sisa rahasia tanpa pemilik dibersihkan saat start berikutnya.

### D20 Backup
- Format JSON `devdock-backup` versi 1 dengan SHA-256. Checksum menemukan kerusakan, bukan bukti siapa pembuatnya.
- Setiap kolom yang diekspor ditulis satu per satu, jadi kolom baru tidak ikut sebelum ditinjau. `secretRef`, aktivitas, deployment, cache dan pengaturan perangkat tidak ikut.
- Restore memeriksa seluruh berkas, meminta konfirmasi, lalu menulis dalam satu transaksi. Nama yang sudah dipakai diberi angka. Akun yang sudah dikenal dipakai bersama dan statusnya tidak berubah, akun lain kembali sebagai needs relink.

### D21 Pengaturan perangkat
Kunci, auto-lock, read-only, tema dan lipatan sidebar tersimpan di tabel `device_settings`. Tabel ini tidak diekspor, jadi berkas backup tidak bisa mematikan perlindungan.

## Batas akses
- Agent dan CI: tanpa token, akun nyata, perubahan DNS, deploy atau publikasi. Hanya fake dan fixture.
- Aplikasi: semua koneksi mulai dari izin baca. Izin tulis diminta terpisah pada fase yang memerlukannya dan melewati ActionIntent.
- Setiap adapter memakai daftar origin tetap. Header authorization tidak ikut pada redirect ke origin lain, misalnya log GitHub.
- Nilai environment variable Vercel, API key Supabase dan SQL tidak dibaca pada MVP.
- Uji live hanya opt-in oleh pemilik melalui layar koneksi aplikasi.

## Pola visual
Desain tidak diubah. Token, UI.md dan PNG dipakai apa adanya. Aturan saat sumber berbeda:

| Temuan pada PNG | Yang dipakai |
|---|---|
| Waktu dan pesan 01 berbeda dari 02 | Fixture |
| Repo SnapVolt di 02, repo Youra di 04, `aoyami-web` sebagai repo di 01 | Fixture `repository` |
| Domain `aoyami.com` di 05 dan 07 | Fixture `aoyami.dev` |
| Home 05A berisi 4 project | 6, sesuai UI.md |
| Log Youra berbeda antara 03C, 04 dan fixture | Isi dari fixture. Jam 03C selaras dengan clock fixture, jam 04 tidak |
| 02 berlabel Last updated tetapi urutannya fixture | Golden memakai mode Default sesuai UI.md. Last updated diurutkan 2, 3, 6, 11, 14, 18 menit |
| Biru Building pada 02 sedikit lebih muda | Token `#3B82F6` |
| Ikon Projects dan Services berbeda antara mobile dan desktop | Ikuti PNG masing-masing: folder dan layers di mobile, layers dan box di desktop |

Pemeriksaan hitung (F): rumus grid memberi 3 kolom pada 1440 dan 4 pada 1728. Teks sekunder, error dan building memenuhi kontras 4,5:1 pada ketiga latar. Garis `#2A2A2E` hanya 1,2–1,4:1, jadi fokus keyboard memakai ring putih dan status tidak boleh bergantung pada garis.

### Celah spesifikasi
Tidak menghambat fase 01.

| Celah | Diselesaikan |
|---|---|
| Fixture belum memuat data grafik, daftar aktivitas, status resource, koneksi service dan domain tiap environment | Selesai di fase 05, deterministik |
| Hash commit hanya ada untuk Aoyami dan Youra | Selesai di fase 05 |

## Urutan deliverable
1. **01**: workspace, runner empat OS, shell kosong, bootstrap demo dan live terpisah, CI dasar.
2. **02**: token bertipe, font, logo, komponen dan katalog.
3. **03**: Drift, vault, backup metadata.
4. **04**: SDK provider, transport dan fake.
5. **05**: demo 14 layar tanpa akun.
6. **06–09**: GitHub, Vercel, Cloudflare, Supabase. Baca dahulu, tulis setelah kebijakan aksi teruji.
7. **10–19** modul lanjutan, **20–21** audit dan release candidate.

Fase 01–05 tidak membutuhkan akun, token, OAuth client atau vault yang berfungsi.

## Menunggu keputusan pemilik
| Keputusan | Batas waktu |
|---|---|
| Package ID final | Sebelum fase 21 |
| Lisensi proyek, Apache-2.0 masih usulan | Sebelum rilis publik |
| Pendaftaran GitHub App untuk device flow | Opsional, fase 06 |
