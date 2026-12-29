# Review UI • fase 03
Flutter 3.50.4 • Ubuntu 24.04 • Geist lokal • skala teks 1.0 • DPR 1 • clock demo 2026-12-30T10:25+07:00 • animasi dimatikan

| ID acuan | Screenshot aktual | Hierarki, jarak, warna | Interaksi dan aksesibilitas | Selisih dan tindakan | Hasil |
|---|---|---|---|---|---|
| 07C | [Golden 390](../apps/devdock/test/goldens/settings_390.png) | Tiga grup, tujuh baris, ikon, sakelar hijau dan footer sesuai urutan | Seluruh baris jadi satu target minimal 48 dp | Penanda Demo di header. Jarak di bawah logo sedikit lebih longgar, sama dengan halaman lain. Lekuk ikon sidik jari berbeda | Sudah ditinjau, jadi baseline |
| 07C, kondisi awal | [390](visual/phase-03/settings-390.png) | Biometric lock mati, Auto-lock menulis Off | Auto-lock menjelaskan bahwa kunci harus menyala dulu | PNG hanya memuat kondisi menyala | Sudah ditinjau |
| Turunan 01B | [Restore](visual/phase-03/settings-390-restore.png), [tema](visual/phase-03/settings-390-appearance.png), [workspace baru](visual/phase-03/create-390.png) | Sheet yang sama dengan pemilih workspace | Fokus awal di Cancel saat restore | – | Sudah ditinjau |
| Tidak ada acuan | [Terkunci](visual/phase-03/unlock-390.png), [vault gagal](visual/phase-03/unlock-vault-390.png) | Memakai pola layar Set up | Pesan gagal dibacakan | – | Sudah ditinjau |
| Tidak ada acuan | [Pesan hasil](visual/phase-03/settings-390-exported.png) | Warna dan garis dari token | – | – | Sudah ditinjau |
| Tidak ada acuan | [768](visual/phase-03/settings-768.png), [1440](visual/phase-03/settings-1440.png) | Lebar isi dibatasi 720 agar label dan nilai tidak berjauhan | – | Belum ada PNG desktop untuk Settings | Sudah ditinjau |
| Tidak ada acuan | [Light](visual/phase-03/settings-390-light.png) | Struktur sama dengan dark | Kontras diuji di fase 02 | Palet menunggu persetujuan pemilik (D17) | Sudah ditinjau |

Ditinjau oleh agent, bukan pemilik. Settings juga lulus uji overflow di 360–1728 dengan skala teks sampai 2.0. TalkBack, perangkat fisik dan dialog biometrik sistem **belum dilihat**.

Golden dibandingkan di Linux saja, karena render font berbeda antar-OS.
