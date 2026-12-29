# Fase 11 • Operasi server
Kerjakan fase 11 DevDock di repo aktif sebagai engineer Flutter. Periksa reports/PHASE-10.md, STATUS.md dan implementasi yang tersedia. Jika ada gap, perbaiki prasyarat langsung yang aman atau lanjutkan bagian independen dan dokumentasikan sisanya.
Baca AGENTS.md, README.md, docs/PRODUCT.md, docs/ARCHITECTURE.md, docs/UI.md, docs/SECURITY.md, docs/PROVIDERS.md dan docs/QA.md. Buka acuan references/05-mobile-home.png, references/06-desktop-aoyami.png. Untuk layar baru turunkan pola dari acuan, jangan mengubah identitas visual. Data acuan ada di fixtures/demo.json dan fixtures/tokens.json.

## Pekerjaan
1. Bangun fitur monitoring CPU, RAM, disk dan uptime dari sesi SSH yang disetujui. Deteksi kemampuan Docker, PM2 dan systemd secara terpisah.
2. Buat daftar service, log terbatas dan start/stop/restart melalui operasi typed dengan ID tervalidasi, tanpa interpolasi shell bebas atau sudo otomatis.
3. Tampilkan semua binding terdampak, konfirmasi production dan cek status sesudah tindakan.

## Bukti penerimaan
Tes service tidak tersedia, denied, ID tidak valid, resource dipakai bersama, log berlebih dan timeout. Simulasikan restart tanpa eksekusi ke host nyata.

## Cara menutup fase
Implementasikan perubahan langsung, sertakan tes konkret dan jalankan format, analyze dan test untuk bagian terdampak. Jangan berhenti pada rencana.
Gunakan fake atau sandbox lokal. Jangan mengubah akun nyata, mengunggah rahasia atau mempublikasikan apa pun. Bila UI berubah, simpan hasil review sesuai templates/VISUAL.md. Simpan reports/PHASE-11.md sesuai templates/REPORT.md, perbarui STATUS.md dan rangkum bukti, keterbatasan serta langkah berikutnya dalam bahasa Indonesia. Jangan mulai fase lain pada permintaan ini.
