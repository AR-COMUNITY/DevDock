# Fase 16 • Automation
Kerjakan fase 16 DevDock di repo aktif sebagai engineer Flutter. Periksa reports/PHASE-15.md, STATUS.md dan implementasi yang tersedia. Jika ada gap, perbaiki prasyarat langsung yang aman atau lanjutkan bagian independen dan dokumentasikan sisanya.
Baca AGENTS.md, README.md, docs/PRODUCT.md, docs/ARCHITECTURE.md, docs/UI.md, docs/SECURITY.md, docs/PROVIDERS.md dan docs/QA.md. Buka acuan references/03-mobile-youra.png, references/04-desktop-youra.png, references/07-mobile-services.png. Untuk layar baru turunkan pola dari acuan, jangan mengubah identitas visual. Data acuan ada di fixtures/demo.json dan fixtures/tokens.json.

## Pekerjaan
1. Definisikan workflow lokal versioned berisi trigger, condition dan action bertipe. Bangun editor langkah, dry run, pause dan history aman.
2. Contoh Vercel Ready → rencana purge Cloudflare → review manual → notifikasi. Gunakan dedupe event, batas langkah, timeout, cancel dan deteksi loop.
3. Mutasi tetap membutuhkan persetujuan. Saat perangkat terkunci simpan intent pending tanpa secret, validasi ulang dan batalkan intent kadaluwarsa.

## Bukti penerimaan
Uji event berulang, target berubah, loop, kegagalan parsial, pemulihan restart dan read-only. Buktikan zero write pada dry run.

## Cara menutup fase
Implementasikan perubahan langsung, sertakan tes konkret dan jalankan format, analyze dan test untuk bagian terdampak. Jangan berhenti pada rencana.
Gunakan fake atau sandbox lokal. Jangan mengubah akun nyata, mengunggah rahasia atau mempublikasikan apa pun. Bila UI berubah, simpan hasil review sesuai templates/VISUAL.md. Simpan reports/PHASE-16.md sesuai templates/REPORT.md, perbarui STATUS.md dan rangkum bukti, keterbatasan serta langkah berikutnya dalam bahasa Indonesia. Jangan mulai fase lain pada permintaan ini.
