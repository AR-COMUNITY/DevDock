# Review UI • fase 02
Flutter 3.50.4 • Ubuntu 24.04 • Geist lokal • DPR 1 • clock demo 2026-12-30T10:25+07:00 • animasi dimatikan

Skala teks 1.0, kecuali kolom menyebut lain. Ukuran 1440 memakai kontrol desktop 40 dp, ukuran lain memakai kontrol sentuh 48 dp.

| ID acuan | Screenshot aktual | Hierarki, jarak, warna | Interaksi dan aksesibilitas | Selisih dan tindakan | Hasil |
|---|---|---|---|---|---|
| 01A, bingkai | [390](visual/phase-02/mobile-390.png) | Logo, bell, pemilih workspace, judul dan navigasi sesuai urutan | Target 48 dp, label terbaca | Tombol +, pencarian, chip dan daftar kartu dipasang di fase 05 | Sudah ditinjau |
| 01B | [390 sheet](visual/phase-02/mobile-390-picker.png) | Scrim, handle, empat baris, centang | Back menutup sheet, memilih mengganti workspace | Hitungan project: fase 05. Create workspace nonaktif: fase 03 | Perlu revisi |
| 01A dan 01C, kartu dan baris | [Katalog 390](visual/phase-02/catalog-390-dark.png) | Dua baris metadata dengan pemisah, titik status sejajar | Pin dan menu tidak membuka project | Pesan commit terpotong lebih cepat, karena waktu ditulis "2 min ago" seperti fixture, bukan "42s ago" | Sudah ditinjau |
| 02, bingkai | [1440](visual/phase-02/desktop-1440.png) | Sidebar 240, breadcrumb, Ctrl K, bell, avatar | [Fokus](visual/phase-02/desktop-1440-focus.png), [pencarian](visual/phase-02/desktop-1440-search.png) | Tombol lipat sidebar tidak ada di PNG, tetapi diminta UI.md. Isi halaman: fase 05 | Sudah ditinjau |
| 02, kartu | [Katalog 1440](visual/phase-02/catalog-1440-dark.png) | Susunan sama dengan PNG | Tinggi kartu mengikuti isi | Logo Cloudflare diganti ikon awan (D16). Warna status mengikuti token, sedikit berbeda dari PNG | Sudah ditinjau |
| 05A, 07C, navigasi | [Home 390](visual/phase-02/home-390.png) | Home dan Settings terisi saat terpilih | – | Ikon terisi memakai Material, karena Lucide hanya punya garis | Sudah ditinjau |
| Tidak ada acuan | [Rail 768](visual/phase-02/rail-768.png) | Rail 72 | Tooltip dan label | – | Sudah ditinjau |
| Tidak ada acuan | [Light 1440](visual/phase-02/catalog-1440-light.png) | Struktur sama dengan dark | Kontras diuji | Palet perlu persetujuan pemilik (D17) | Sudah ditinjau |
| Tidak ada acuan | [360, teks 200%](visual/phase-02/catalog-360-dark-200.png) | Kartu bertambah tinggi, status tetap terlihat | Tidak ada overflow | Nama dan domain sangat panjang terpotong di tengah kata | Sudah ditinjau |

Yang ditinjau adalah bingkai dan komponen, oleh agent. Layar 01A, 01C dan 02 secara utuh baru dinilai di fase 05. Gambar dirender dari widget, bukan baseline golden. TalkBack, perangkat fisik dan DPR lain **belum dilihat**.

## Catatan untuk perapian UI akhir
Pemilik meminta UI dirapikan lagi setelah fase lain selesai, lihat ROADMAP.
- Garis kontrol dari token (`#2A2A2E`) lebih redup daripada di PNG.
- Avatar workspace di PNG lebih terang.
- Judul kartu desktop di PNG tampak lebih besar daripada 16 dp.
- Ikon 05A–07C belum dibandingkan satu per satu.
