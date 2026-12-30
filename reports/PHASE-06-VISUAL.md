# Review UI • fase 06
Flutter 3.50.4 • Ubuntu 24.04 • Geist lokal • DPR 1 • dark • clock 2026-12-30T10:25+07:00 • animasi dimatikan

Data berasal dari GitHub palsu. Ukuran 390×844, 1440×900, dan 360×1600 dengan teks 200%.

| ID acuan | Screenshot aktual | Hierarki, jarak, warna | Interaksi dan aksesibilitas | Selisih dan tindakan | Hasil |
|---|---|---|---|---|---|
| 01A | [390](visual/phase-06/projects-390.png) | Kartu sama dengan acuan | Kartu membuka project | Label CI passed, No CI runs, No access dan Not found tidak ada di PNG. Subjudul No domain karena GitHub tidak memberi domain | Sudah ditinjau |
| 02 | [1440](visual/phase-06/projects-1440.png) | Strip, filter dan grid sama | Ready tetap 0 walau CI lulus | Grafik kosong bila run kurang dari dua | Sudah ditinjau |
| 07A | [Token](visual/phase-06/token-390.png) • [Akun](visual/phase-06/account-390.png) | Sheet memakai pola fase 05 | Token tersamar. Tombol membuka GitHub | Tidak ada acuan untuk form ini | Sudah ditinjau |
| 07B | [390](visual/phase-06/activity-390.png) | Titik, ikon dan dua baris sesuai acuan | Item membuka project | Subjudul memuat repo dan hash atau nomor PR. PNG menulis nama project dan jumlah commit, yang tidak diberikan API | Sudah ditinjau |

## Layar tanpa acuan
| Layar | Screenshot |
|---|---|
| Import dan preview | [1](visual/phase-06/import-390.png) • [2](visual/phase-06/preview-390.png) • [3](visual/phase-06/import-1440.png) |
| Project dengan panel Repository, pola 05B dan 06 | [1](visual/phase-06/project-390.png) • [2](visual/phase-06/project-1440.png) |
| CI runs dan log, pola 03C dan 04 | [1](visual/phase-06/runs-390.png) • [2](visual/phase-06/failed-390.png) • [3](visual/phase-06/failed-1440.png) |
| Teks 200% | [1](visual/phase-06/token-360-200.png) • [2](visual/phase-06/preview-360-200.png) • [3](visual/phase-06/project-360-200.png) |

## Status
- **Sudah ditinjau** oleh agent terhadap PNG 01, 02 dan 07. Persetujuan pemilik belum ada.
- **Tidak berubah:** 16 golden demo lulus tanpa diperbarui.
- **Perlu revisi:** tidak ada yang menghambat. Untuk perapian UI akhir: tab masih bernama Deployments walau isinya CI runs.
- **Belum dilihat:** perangkat fisik, TalkBack, tema terang di layar baru, Windows dan macOS.

Gambar dibuat ulang dengan `flutter test --update-goldens test_visual/github_render_test.dart`.
