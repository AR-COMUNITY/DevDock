# Fase 18 • Desktop dan aksesibilitas
Kerjakan fase 18 DevDock di repo aktif sebagai engineer Flutter. Periksa reports/PHASE-17.md, STATUS.md dan implementasi yang tersedia. Jika ada gap, perbaiki prasyarat langsung yang aman atau lanjutkan bagian independen dan dokumentasikan sisanya.
Baca AGENTS.md, README.md, docs/PRODUCT.md, docs/ARCHITECTURE.md, docs/UI.md, docs/SECURITY.md, docs/PROVIDERS.md dan docs/QA.md. Buka acuan references/01-mobile-projects.png, references/02-desktop-projects.png, references/03-mobile-youra.png, references/04-desktop-youra.png, references/06-desktop-aoyami.png, references/08-desktop-dns.png. Untuk layar baru turunkan pola dari acuan, jangan mengubah identitas visual. Data acuan ada di fixtures/demo.json dan fixtures/tokens.json.

## Pekerjaan
1. Lengkapi tab project, split view, sidebar collapse, resize, command palette Ctrl/Cmd+K dan keyboard traversal. Tab menyimpan konteks akun dan env independen.
2. Persist ukuran jendela yang aman, validasi saat monitor berganti, cegah shortcut saat input aktif. Optimalkan scroll dan request untuk 500 project.
3. Uji paritas mobile, light theme, DPI tinggi, font scale, screen reader dan fallback platform untuk plugin.

## Bukti penerimaan
Jalankan K, matriks ukuran, golden ulang tanpa overwrite otomatis dan smoke di Windows Linux macOS yang tersedia. Catat profil serta gap tiap host.

## Cara menutup fase
Implementasikan perubahan langsung, sertakan tes konkret dan jalankan format, analyze dan test untuk bagian terdampak. Jangan berhenti pada rencana.
Gunakan fake atau sandbox lokal. Jangan mengubah akun nyata, mengunggah rahasia atau mempublikasikan apa pun. Bila UI berubah, simpan hasil review sesuai templates/VISUAL.md. Simpan reports/PHASE-18.md sesuai templates/REPORT.md, perbarui STATUS.md dan rangkum bukti, keterbatasan serta langkah berikutnya dalam bahasa Indonesia. Jangan mulai fase lain pada permintaan ini.
