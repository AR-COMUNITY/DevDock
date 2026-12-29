# DevDock • Flutter development kit
Panduan membangun aplikasi pengelola infrastruktur multi-project open source untuk Android, Windows, Linux dan macOS. Direct API, data lokal dan tanpa akun DevDock. Dokumen berbahasa Indonesia, label produk berbahasa Inggris. Paket ini berisi spesifikasi dan prompt, belum ada implementasi Flutter atau kredensial.

## Mulai di HP atau VPS
1. Ekstrak ke direktori baru. Contoh dari terminal dengan unzip tersedia.
```sh
unzip DevDock-Flutter-Kit.zip
cd DevDock
cat START-HERE.txt
```
2. Jalankan coding agent di folder ini. Tempel prompt pertama dari [START-HERE.txt](START-HERE.txt). Jika agent tidak bisa membaca berkas lokal, lampirkan dokumen inti, prompt dan gambar acuan fase secara manual.
3. Ikuti [ROADMAP.md](ROADMAP.md) dan [STATUS.md](STATUS.md). Jangan menempel semua fase sekaligus. Untuk agent terminal gunakan misalnya `cat prompts/PHASE-05.md`. Fase 05 menghasilkan demo yang ditargetkan bekerja tanpa akun, 09 mengevaluasi MVP, 21 menyiapkan release candidate.
4. Untuk VPS headless, jalankan tes unit, widget dan golden yang tersedia. Pindahkan build serta verifikasi platform ke runner OS yang tepat. Uji APK di HP sendiri. Jangan kirim token ke agent. Gunakan layar koneksi aplikasi setelah diimplementasikan.

## Peta paket
- [Produk dan alur](docs/PRODUCT.md) • [Kontrak desain](docs/UI.md) • [Galeri offline](references/index.html)
- [Arsitektur dan model data](docs/ARCHITECTURE.md) • [Adapter](docs/PROVIDERS.md) • [Keamanan](docs/SECURITY.md) • [Tes dan rilis](docs/QA.md)
- [Aturan coding agent](AGENTS.md) • [Laporan](templates/REPORT.md) • [Review visual](templates/VISUAL.md) • [Validasi provider](templates/PROVIDER.md)
- [Data demo](fixtures/demo.json) • [Token desain](fixtures/tokens.json) • [Prompt pertama](prompts/PHASE-00.md)

## Bagaimana menilai hasil
Buka references/index.html di browser setelah ekstraksi. Delapan PNG asli mewakili 14 layar. Bandingkan implementasi mengikuti docs/UI.md. Ketika mockup lama dan baru berbeda, prioritaskan desain 01–04 dan nilai fixture. Grafik, akun, URL dan build simulasi bukan data operasional. Package dan izin API harus diverifikasi pada fase 00 dan sebelum tiap integrasi. Fitur lanjutan dapat dipisahkan melalui capability flags. Nama paket, lisensi final dan penandatanganan rilis belum ditentukan.
