# Fase 10 • SSH dan SFTP
Kerjakan fase 10 DevDock di repo aktif sebagai engineer Flutter. Periksa reports/PHASE-09.md, STATUS.md dan implementasi yang tersedia. Jika ada gap, perbaiki prasyarat langsung yang aman atau lanjutkan bagian independen dan dokumentasikan sisanya.
Baca AGENTS.md, README.md, docs/PRODUCT.md, docs/ARCHITECTURE.md, docs/UI.md, docs/SECURITY.md, docs/PROVIDERS.md dan docs/QA.md. Buka acuan references/06-desktop-aoyami.png, references/07-mobile-services.png. Untuk layar baru turunkan pola dari acuan, jangan mengubah identitas visual. Data acuan ada di fixtures/demo.json dan fixtures/tokens.json.

## Pekerjaan
1. Validasi dartssh2 dan xterm per target. Buat profile host, verify fingerprint manual, vault untuk key atau password, timeout dan disconnect saat lock.
2. Implementasikan terminal responsif dengan resize, paste confirmation dan tombol Ctrl/Esc/Tab Android. SFTP list, transfer progres, cancel, konfirmasi overwrite dan validasi path.
3. Jangan menyimpan command history sensitif atau membuka sesi otomatis. Read-only menolak interactive shell dan upload.

## Bukti penerimaan
Uji server lokal disposable atau fake, host key berubah, reconnect, traversal path, file parsial, background lock dan resize. Jangan gunakan VPS produksi.

## Cara menutup fase
Implementasikan perubahan langsung, sertakan tes konkret dan jalankan format, analyze dan test untuk bagian terdampak. Jangan berhenti pada rencana.
Gunakan fake atau sandbox lokal. Jangan mengubah akun nyata, mengunggah rahasia atau mempublikasikan apa pun. Bila UI berubah, simpan hasil review sesuai templates/VISUAL.md. Simpan reports/PHASE-10.md sesuai templates/REPORT.md, perbarui STATUS.md dan rangkum bukti, keterbatasan serta langkah berikutnya dalam bahasa Indonesia. Jangan mulai fase lain pada permintaan ini.
