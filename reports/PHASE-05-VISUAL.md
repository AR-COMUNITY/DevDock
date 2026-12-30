# Review UI • fase 05
Flutter 3.50.4 • Ubuntu 24.04 • Geist lokal • DPR 1 • teks 1.0 • dark • clock demo 2026-12-30T10:25+07:00 • animasi dimatikan

Mobile 390×844 dengan kontrol 48 dp, desktop 1440×900 dengan kontrol 40 dp. Judul UI.md menyebut 14 layar, tetapi tabelnya memuat 16 ID. Semua 16 dibuat goldennya.

| ID acuan | Screenshot aktual | Hierarki, jarak, warna | Interaksi dan aksesibilitas | Selisih dan tindakan | Hasil |
|---|---|---|---|---|---|
| 01A | [Golden](../apps/devdock/test/goldens/01A_projects.png) | Urutan sama dengan PNG. Bintang terisi berarti dipin | Kartu, pin dan menu punya target sendiri | Label Demo, tombol grid/list dan pil More tidak ada di PNG. Ketiganya diminta UI.md. Kontrol 48 dp, jadi chip Failed tergeser sedikit | Sudah ditinjau |
| 01B | [Golden](../apps/devdock/test/goldens/01B_workspaces.png) | Scrim, handle, empat baris, centang | Memilih Personal menampilkan dua project dan menutup sheet | Manage workspaces ditambahkan untuk rename dan hapus | Sudah ditinjau |
| 01C | [Golden](../apps/devdock/test/goldens/01C_project_list.png) | Enam baris dengan ikon, domain, status, waktu dan menu | Pilihan disimpan per kelas lebar, posisi gulir kembali | Chip filter tetap tampil. Import project ada di bawah daftar, perlu digulir | Sudah ditinjau |
| 02 | [Golden](../apps/devdock/test/goldens/02_projects.png) | Sidebar, strip 6/4/1/1, grid 3×2 | Klik angka memfilter, Clear filters memulihkan | Default order, sesuai UI.md untuk golden. Grafik Youra hanya 4 titik karena riwayatnya 4 build | Sudah ditinjau |
| 03A | [Golden](../apps/devdock/test/goldens/03A_youra.png) | Live 2bd9e81 dan build gagal 7fe91da terpisah | View logs membuka build yang gagal | Tab Activity ditambahkan (D14). Durasi menyatu dengan baris metadata. Jarak atas lebih longgar, jadi resources perlu digulir | Sudah ditinjau |
| 03B | [Golden](../apps/devdock/test/goldens/03B_environments.png) | Empat pilihan dan Manage environments | Berpindah mempertahankan tab, build tidak tercampur | Penanda terpilih sedikit lebih kecil | Sudah ditinjau |
| 03C | [Golden](../apps/devdock/test/goldens/03C_build_logs.png) | Ringkasan, log monospace, dua aksi | Bungkus baris dan salin. Nilai mirip rahasia disensor | Isi log mengikuti fixture, 5 baris | Sudah ditinjau |
| 04 | [Golden](../apps/devdock/test/goldens/04_youra_deployments.png) | Daftar kiri, detail kanan | Pilihan dan badge Live independen | Panel setinggi isi. Pemisah tegak antar metadata tidak dibuat. Judul lebih kecil daripada PNG. Isi log dan repo mengikuti fixture | Sudah ditinjau |
| 05A | [Golden](../apps/devdock/test/goldens/05A_home.png) | Statistik, pinned, aktivitas, Add project | Statistik dihitung per workspace | 6 dan 5, bukan 4 dan 12 seperti mockup lama. Aktivitas mengikuti fixture | Sudah ditinjau |
| 05B | [Golden](../apps/devdock/test/goldens/05B_aoyami.png) | Lima resource dan build terakhir | DNS membuka halaman zona versi sempit | Tab Deployments (D14). Status Ready dan Online mengikuti fixture dan PNG 06 | Sudah ditinjau |
| 05C | [Golden](../apps/devdock/test/goldens/05C_deployment.png) | Ringkasan, log, dua aksi | Redeploy melalui review | Jam log dihitung dari fixture | Sudah ditinjau |
| 06 | [Golden](../apps/devdock/test/goldens/06_aoyami.png) | Resources dan grafik kiri, build dan aktivitas kanan | Rentang 1h, 24h, 7d. Tooltip pada grafik | Sumbu grafik tepat di bawah batas layar 900 dp. Tab Resources ditambahkan. Ikon VPS memakai terminal | Sudah ditinjau |
| 07A | [Golden](../apps/devdock/test/goldens/07A_services.png) | Lima koneksi dan Connect service | Tiap baris membuka resource akunnya | Subjudul adalah nama akun, karena satu akun memegang banyak resource | Sudah ditinjau |
| 07B | [Golden](../apps/devdock/test/goldens/07B_activity.png) | Filter dan kelompok hari | Item membuka objek terkait | Semua build fixture tampil, jadi Yesterday perlu digulir. Ikon filter tiga garis | Sudah ditinjau |
| 07C | [Golden](../apps/devdock/test/goldens/07C_settings.png) | Tidak berubah sejak fase 03 | Tidak berubah | Baseline lama lulus tanpa diperbarui, hanya ganti nama | Sudah ditinjau |
| 08 | [Golden](../apps/devdock/test/goldens/08_dns.png) | Tabel kiri, panel edit kanan, baris api tersorot | Review dahulu, baru tulis | Tab Analytics dan Settings, serta dropdown Active, tidak dibuat karena belum ada fungsinya | Sudah ditinjau |

Berlaku di semua layar: logo Cloudflare memakai ikon awan (D16), dan garis kontrol lebih redup daripada PNG karena mengikuti token.

## Layar tanpa acuan
| Layar | Screenshot |
|---|---|
| Review DNS, DNS 390, DNS 360 teks 200% | [1](visual/phase-05/dns-review-390.png) • [2](visual/phase-05/dns-390.png) • [3](visual/phase-05/dns-360-200.png) |
| Sort dan filter, Connect service, halaman service | [1](visual/phase-05/sort-filter-390.png) • [2](visual/phase-05/connect-390.png) • [3](visual/phase-05/service-390.png) • [4](visual/phase-05/service-1440.png) |
| Import, Home, Project settings di 1440 | [1](visual/phase-05/import-1440.png) • [2](visual/phase-05/home-1440.png) • [3](visual/phase-05/project-settings-1440.png) |
| Rail 768, Youra 360 teks 200% | [1](visual/phase-05/projects-768.png) • [2](visual/phase-05/deployments-768.png) • [3](visual/phase-05/youra-360-200.png) |

## Status
- **Sudah ditinjau** oleh agent, berdampingan dengan PNG: 16 ID di atas dan layar tanpa acuan. Persetujuan pemilik belum ada.
- **Diperbaiki saat peninjauan:** jarak ganda di dalam kartu, status yang turun ke baris baru, kolom tabel DNS yang tidak sejajar, urutan provider, gaya sakelar di form DNS, dan nama DevDock yang patah pada teks 200%.
- **Perlu revisi:** tidak ada yang menghambat. Untuk perapian UI akhir: jarak atas layar mobile, ukuran judul kartu desktop, pemisah metadata di 04, tinggi grafik di 06.
- **Belum dilihat:** perangkat fisik, TalkBack, DPR lain, light di layar baru, Windows dan macOS.

Tidak ada overflow pada 14 layar dan sejumlah dialog, di 8 ukuran dari 360×800 sampai 1728×1080 dengan teks 1.0, 1.3 dan 2.0.
