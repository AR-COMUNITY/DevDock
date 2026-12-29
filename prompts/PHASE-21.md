# Fase 21 • Release candidate
Kerjakan fase 21 DevDock di repo aktif sebagai engineer Flutter. Periksa reports/PHASE-20.md, STATUS.md dan implementasi yang tersedia. Jika ada gap, perbaiki prasyarat langsung yang aman atau lanjutkan bagian independen dan dokumentasikan sisanya.
Baca AGENTS.md, README.md, docs/PRODUCT.md, docs/ARCHITECTURE.md, docs/UI.md, docs/SECURITY.md, docs/PROVIDERS.md dan docs/QA.md. Buka acuan references/01-mobile-projects.png, references/02-desktop-projects.png, references/03-mobile-youra.png, references/04-desktop-youra.png, references/05-mobile-home.png, references/06-desktop-aoyami.png, references/07-mobile-services.png, references/08-desktop-dns.png. Untuk layar baru turunkan pola dari acuan, jangan mengubah identitas visual. Data acuan ada di fixtures/demo.json dan fixtures/tokens.json.

## Pekerjaan
1. Tinjau audit, scope teruji dan keputusan nama paket serta lisensi. Buat README publik, CONTRIBUTING, SECURITY, CHANGELOG, panduan backup, uninstall dan rollback. Pindahkan panduan awal secara aman dan perbarui rujukan.
2. Siapkan CI build per host, artifact staging Android dan desktop, checksum, dependency inventory serta prosedur signing tanpa kunci di repo.
3. Uji fresh install dan upgrade pada host siap. Buat matriks fitur tersedia, eksperimental, dinonaktifkan dan keterbatasan pengguna.

## Bukti penerimaan
Laporkan lokasi artifact, hasil uji dan keputusan GO atau NO-GO per platform. Jangan tag, publish, upload, push atau memakai kunci produksi tanpa instruksi eksplisit.

## Cara menutup fase
Implementasikan perubahan langsung, sertakan tes konkret dan jalankan format, analyze dan test untuk bagian terdampak. Jangan berhenti pada rencana.
Gunakan fake atau sandbox lokal. Jangan mengubah akun nyata, mengunggah rahasia atau mempublikasikan apa pun. Bila UI berubah, simpan hasil review sesuai templates/VISUAL.md. Simpan reports/PHASE-21.md sesuai templates/REPORT.md, perbarui STATUS.md dan rangkum bukti, keterbatasan serta langkah berikutnya dalam bahasa Indonesia. Jangan mulai fase lain pada permintaan ini.
