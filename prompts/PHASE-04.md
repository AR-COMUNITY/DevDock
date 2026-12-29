# Fase 04 • Provider SDK dan transport
Kerjakan fase 04 DevDock di repo aktif sebagai engineer Flutter. Periksa reports/PHASE-03.md, STATUS.md dan implementasi yang tersedia. Jika ada gap, perbaiki prasyarat langsung yang aman atau lanjutkan bagian independen dan dokumentasikan sisanya.
Baca AGENTS.md, README.md, docs/PRODUCT.md, docs/ARCHITECTURE.md, docs/UI.md, docs/SECURITY.md, docs/PROVIDERS.md dan docs/QA.md. Buka acuan references/07-mobile-services.png. Untuk layar baru turunkan pola dari acuan, jangan mengubah identitas visual. Data acuan ada di fixtures/demo.json dan fixtures/tokens.json.

## Pekerjaan
1. Implementasikan kontrak docs/PROVIDERS.md sebagai paket Dart dan registry adapter. Pisahkan SessionRef dari secret resolver. Tambahkan fake provider, capability dan fault injection.
2. Implementasikan client Dio per origin, cancel, pagination, rate limit, retry baca terbatas, deduplikasi dan refresh context. Tulis action policy bersama dengan audit aman dan diff.
3. Tambahkan contract suite reusable untuk seluruh adapter, termasuk unknown fields dan ID berulang.

## Bukti penerimaan
Uji 401/403/404/409/429/5xx, cursor loop, redirect lintas origin, race workspace dan mutasi timeout. Buktikan nol write tanpa izin serta H dan I.

## Cara menutup fase
Implementasikan perubahan langsung, sertakan tes konkret dan jalankan format, analyze dan test untuk bagian terdampak. Jangan berhenti pada rencana.
Gunakan fake atau sandbox lokal. Jangan mengubah akun nyata, mengunggah rahasia atau mempublikasikan apa pun. Bila UI berubah, simpan hasil review sesuai templates/VISUAL.md. Simpan reports/PHASE-04.md sesuai templates/REPORT.md, perbarui STATUS.md dan rangkum bukti, keterbatasan serta langkah berikutnya dalam bahasa Indonesia. Jangan mulai fase lain pada permintaan ini.
