# Fase 09 • Supabase dan evaluasi MVP
Kerjakan fase 09 DevDock di repo aktif sebagai engineer Flutter. Periksa reports/PHASE-08.md, STATUS.md dan implementasi yang tersedia. Jika ada gap, perbaiki prasyarat langsung yang aman atau lanjutkan bagian independen dan dokumentasikan sisanya.
Baca AGENTS.md, README.md, docs/PRODUCT.md, docs/ARCHITECTURE.md, docs/UI.md, docs/SECURITY.md, docs/PROVIDERS.md dan docs/QA.md. Buka acuan references/05-mobile-home.png, references/06-desktop-aoyami.png, references/07-mobile-services.png. Untuk layar baru turunkan pola dari acuan, jangan mengubah identitas visual. Data acuan ada di fixtures/demo.json dan fixtures/tokens.json.

## Pekerjaan
1. Bangun discovery organisasi, project ref, status, metadata dan link ke resource. Pisahkan API manajemen, storage dan data. Tentukan capability per kredensial.
2. Bangun tampilan ringkas database, auth dan bucket bila tersedia. Hindari cache data pengguna, tampilkan No access dengan langkah pemulihan. Jangan menyematkan service key.
3. Satukan Aoyami dengan adapter fase 06–09 dalam fixture lintas provider. Tulis docs/MVP.md dengan coverage per operasi dan backlog.

## Bukti penerimaan
Uji pergantian organisasi, ID bentrok, scope kurang, revoked, rate limit dan partial outage. Jalankan A–J dengan fake dan pisahkan status live. Audit visual MVP.

## Cara menutup fase
Implementasikan perubahan langsung, sertakan tes konkret dan jalankan format, analyze dan test untuk bagian terdampak. Jangan berhenti pada rencana.
Gunakan fake atau sandbox lokal. Jangan mengubah akun nyata, mengunggah rahasia atau mempublikasikan apa pun. Bila UI berubah, simpan hasil review sesuai templates/VISUAL.md. Simpan reports/PHASE-09.md sesuai templates/REPORT.md, perbarui STATUS.md dan rangkum bukti, keterbatasan serta langkah berikutnya dalam bahasa Indonesia. Jangan mulai fase lain pada permintaan ini.
