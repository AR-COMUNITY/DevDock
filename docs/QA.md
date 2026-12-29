# Verifikasi dan rilis
## Siklus lokal
Dari apps/devdock jalankan flutter pub get, dart format --output=none --set-exit-if-changed lib test, flutter analyze dan flutter test setelah proyek dibuat. Jalankan pula analyze dan test di setiap paket berubah dengan dart atau flutter sesuai jenisnya. Jika generator digunakan jalankan dart run build_runner build di paket pemilik. Periksa diff hasil generator sebelum mengganti berkas. Catat perintah, exit code dan durasi. Jalankan flutter test integration_test -d DEVICE_ID pada emulator/perangkat yang tersedia. Jalankan flutter build apk --debug sebagai smoke Android jika SDK siap. Verifikasi rilis melalui build appbundle atau apk bertanda tangan setelah konfigurasi pemilik. Gunakan flutter build linux, flutter build windows, flutter build macos di host masing-masing. Jangan menganggap cross-build berhasil dari VPS Linux.

## Kalibrasi visual
1. Kunci versi Flutter, OS runner, font lokal, locale en, timezone dan clock fixture. Matikan animasi dalam tes. Gunakan viewport logical 390×844 dan 1440×900 untuk baseline, DPR 1 pada widget test. Tambahkan 360×800, 412×915, 768×1024, 1024×768, 1728×1080 dan skala teks 1.0, 1.3, 2.0 untuk uji overflow. Uji Android fisik dengan inset nyata.
2. Buat 14 golden dari widget yang dirender. Cocokkan setiap ID di docs/UI.md dengan panel referensi yang benar, bandingkan berdampingan pada lebar setara. Nilai hierarki, padding, warna, tipografi, navigasi, status dan aksi. Jangan gunakan lembar PNG multilayar sebagai expected pixels.
3. Isi templates/VISUAL.md dengan bukti sebelum/sesudah. Koreksi drift. Hanya baseline yang sudah direview boleh dibuat via flutter test --update-goldens pada test terpilih. CI menjalankan perbandingan dengan baseline Flutter stabil dan menyimpan diff. Jangan regenerate untuk menutupi regresi.
4. Kontrol keyboard Tab, Shift+Tab, Enter, Escape, Ctrl+K dan Cmd+K, TalkBack, contrast, hover, pointer, back Android dan rotasi. Uji nama repo sangat panjang, koneksi hilang, loading sebagian, dark/light dan keyboard menutup input.

## Skenario lintas fitur
| ID | Tindakan | Bukti lulus |
|---|---|---|
| A | Demo → AR Projects → Failed → Youra → View logs | Satu hasil, live 2bd9e81, error API_URL build 7fe91da |
| B | Saat refresh pindah ke Personal dan kembali | Dua lalu enam project, tidak ada respons basi |
| C | Hubungkan dua akun bernama repo sama, impor dua kali | ID terpisah dan tak ada duplikat |
| D | Unlink VPS dari satu project | Project lain tetap tertaut, nol permintaan hapus cloud |
| E | Ubah DNS api lalu Cancel, ulang saat read-only | Nol write pada kedua percobaan |
| F | Simulasi timeout setelah submit dan double tap | Satu request, Unknown sampai refresh |
| G | Putus jaringan lalu restart dan sambungkan | Cache berlabel usia, refresh setelah online |
| H | Masukkan sentinel token palsu, ekspor, cek log, database dan report | Tidak ada sentinel |
| I | Ubah konfigurasi remote sebelum confirm | Konflik mengharuskan review baru |
| J | Backup metadata, impor ulang, versi tak dikenal | Restore aman atau penolakan tanpa kerusakan |
| K | 500 project, scroll, filter, resize | Catat frame profile dan request, tidak ada fetch per rebuild |

## CI dan release
PR menjalankan format, analisis, unit/widget, contract fixtures, migration, golden Linux, secret scan dan audit lisensi. Pisahkan job build OS, live sandbox opt-in tanpa token di PR fork, signing di lingkungan rilis terlindungi. Laporan status menyebut platform, capability dan bukti. Tidak boleh menandai operasi live lulus dari mock. Blok publikasi jika ada kebocoran, kehilangan data, salah target akun, mutasi tanpa persetujuan atau crash jalur utama. Uji clean install dan upgrade dari versi sebelumnya, backup metadata, rollback installer kompatibel dengan schema. Dokumentasikan keterbatasan, channel isu dan pelaporan keamanan privat. Rilis memerlukan keputusan final nama paket, lisensi, hak font/logo dan signing.
