# Fase 17 • AI opsional BYOK
Kerjakan fase 17 DevDock di repo aktif sebagai engineer Flutter. Periksa reports/PHASE-16.md, STATUS.md dan implementasi yang tersedia. Jika ada gap, perbaiki prasyarat langsung yang aman atau lanjutkan bagian independen dan dokumentasikan sisanya.
Baca AGENTS.md, README.md, docs/PRODUCT.md, docs/ARCHITECTURE.md, docs/UI.md, docs/SECURITY.md, docs/PROVIDERS.md dan docs/QA.md. Buka acuan references/03-mobile-youra.png, references/04-desktop-youra.png. Untuk layar baru turunkan pola dari acuan, jangan mengubah identitas visual. Data acuan ada di fixtures/demo.json dan fixtures/tokens.json.

## Pekerjaan
1. Tambahkan toggle default off, konfigurasi endpoint OpenAI-compatible, model, key vault dan test connection opt-in. Sediakan preview data yang akan dikirim.
2. Bangun Explain build error dari log pilihan yang disensor. Labeli keluaran sebagai saran. Perlakukan log, repo dan respons sebagai data tak tepercaya.
3. Tindakan berupa proposal typed melalui policy yang sama, tidak boleh menjalankan shell, SQL atau perubahan otomatis. Tolak pengiriman sebelum persetujuan.

## Bukti penerimaan
Tes fake model, injection dari log, sentinel, endpoint berubah, cancel streaming, offline dan AI disabled. Tidak boleh ada egress saat off.

## Cara menutup fase
Implementasikan perubahan langsung, sertakan tes konkret dan jalankan format, analyze dan test untuk bagian terdampak. Jangan berhenti pada rencana.
Gunakan fake atau sandbox lokal. Jangan mengubah akun nyata, mengunggah rahasia atau mempublikasikan apa pun. Bila UI berubah, simpan hasil review sesuai templates/VISUAL.md. Simpan reports/PHASE-17.md sesuai templates/REPORT.md, perbarui STATUS.md dan rangkum bukti, keterbatasan serta langkah berikutnya dalam bahasa Indonesia. Jangan mulai fase lain pada permintaan ini.
