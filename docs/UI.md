# Kontrak visual Flutter
Buka references/index.html lokal. Pertahankan gaya Vercel pada tata letak dengan identitas DevDock, simbol dua belah ketupat putih bertumpuk, ikon line Lucide, aksen logo provider. PNG 01–04 menentukan halaman multi-project. PNG 05–08 melengkapi halaman lain. Setiap lembar Android berisi tiga layar terpisah, jangan salin bingkai, status bar palsu, gutter atau skala piksel PNG ke aplikasi. Gunakan SafeArea. Nilai dp berikut merupakan titik awal kalibrasi visual. Font harus tersedia lokal dengan lisensi dan bobot yang benar.

## Sistem
Gunakan ThemeExtension dari fixtures/tokens.json, MaterialApp.router dan komponen bersama. Background #0A0A0C, panel #141416, elevasi #1C1C1F, garis 1 dp #2A2A2E, teks putih dan #A1A1AA. Tombol utama putih teks hitam. Hindari gradient, glass, glow, shadow besar, kartu berwarna penuh dan warna aksen global. Warna hanya untuk identitas, indikator, grafik dan feedback. Geist 400/500/600/700, Geist Mono untuk hash, IP dan log. Judul 24/28 tebal, judul kartu 16–18 semibold, body 14–16, metadata 12–14. Tinggi baris 1.3–1.5. Padding halaman 16 mobile, 24–32 desktop. Gap 12–16. Radius kartu 12, kontrol 8, sheet 20 atas. Ikon 18–24, area sentuh minimum 48 dp di Android. Status dot 8 disertai teks. Fokus keyboard kontras. Dark default. Light memakai struktur yang sama dengan pasangan warna semantik tersendiri setelah dark lolos.

## Layout berdasarkan lebar tersedia
- Di bawah 600 dp gunakan satu kolom, AppBar ringkas, NavigationBar 5 tujuan dengan ikon di atas label. Slot aksi detail tetap bisa dijangkau saat keyboard muncul. Sheet dapat digulir dan ditutup dengan Back.
- 600–959 gunakan rail 72 dan grid 1–2 kolom. Mulai 960 gunakan sidebar 232–248, bisa dilipat. Header tinggi 56–64 dengan breadcrumb, Ctrl+K, bell dan avatar AR. Grid memakai lebar konten setelah sidebar, padding dan gap. Rumus clamp(floor((available + 16) / 336), 1, 4). Target 3 kolom pada lebar viewport 1440, 4 pada 1728. Hindari rasio kartu tetap saat skala teks naik. Jika panel detail menyisakan < 600 dp untuk tabel, buka detail sebagai halaman.
- Persistensi view dipisah per kelas lebar. Gunakan LayoutBuilder, SliverList dan grid adaptif. Jangan menginisialisasi ulang request saat resize. Pada 200% teks izinkan wrap, kartu bertambah tinggi, status tetap terlihat, hindari ellipsis pada aksi penting. Log bisa digulir horizontal dengan opsi wrap.

## Peta 14 layar acuan
| ID | Susunan dari atas atau kiri | Interaksi wajib |
|---|---|---|
| 01A | DevDock, bell, AR Projects, Projects +, pencarian, chips All 6 / Ready 4 / Building 1 / Failed 1, kartu vertikal | Tekan kartu membuka project, bintang pin, menu aksi terpisah |
| 01B | Scrim gelap, handle, Switch workspace, empat baris dengan hitungan, centang, Create workspace | Pilih Personal menampilkan dua project dan menutup sheet |
| 01C | Search dan toggle grid/list, enam baris ikon + domain + status + waktu + menu, Import project | Simpan preferensi dan kembalikan posisi |
| 02 | Sidebar, heading Projects, Import dan New project, strip angka 6/4/1/1, filter, grid 3×2 | Klik status memfilter, clear memulihkan semua |
| 03A | Youra, Production, Overview, Current production Ready, Latest deployment Failed, Connected resources | Visit site membuka versi live, View logs memilih build gagal |
| 03B | Switch environment, empat opsi dan Manage environments | Ganti environment tanpa bocor cache |
| 03C | Build logs, ringkasan build, monospaced log, Edit variables, Redeploy | Error terbaca dan nilai rahasia disensor |
| 04 | Youra, Deployments, timeline kiri, detail dan log kanan | Sorotan pilihan dan badge Live independen |
| 05A | Overview, dua statistik, pinned, recent activity, Add project | Statistik dihitung per workspace |
| 05B | Aoyami, resources, latest deployment | Ketuk DNS menuju 08 versi sempit |
| 05C | Deployment Ready, branch, commit, durasi, log berhasil, Visit site dan Redeploy | Aksi berdasarkan izin |
| 06 | Aoyami, selector Production, tab, resources dan grafik kiri, deployment dan activity kanan | Ubah rentang waktu dan akses log |
| 07A | Services, search, lima koneksi, Connect service | Pilih akun dan lihat sumber daya |
| 07B | Activity, filter All / Deployments / Alerts, Today, Yesterday | Ketuk item membuka objek terkait |
| 07C | Settings, Security, Preferences, Data | Lock, read-only, appearance, backup |
| 08 | Cloudflare, DNS, search, Add record, tabel, edit panel kanan | Pilih api lalu Review changes sebelum menulis |

## Resolusi perbedaan mockup
Gunakan fixtures/demo.json untuk identitas, waktu, domain dan repository. Contoh Home lama menampilkan empat project, gunakan enam untuk AR Projects. Gunakan urutan fixture untuk golden mode Default. Saat Last updated aktif urutkan 2, 3, 6, 11, 14, 18 menit. Angka status menghitung project menurut build terakhir di environment default, satu per project. Jika belum ada deployment, tampilkan No deployment. Bedakan Unknown, Stale dan Failed. Grafik kartu menggambarkan tren durasi build dengan tooltip satuan dan rentang. Jika riwayat kurang dari dua sampel tampilkan No history. Data grafik demo dibuat deterministik, tidak digunakan saat live.

## Komponen dan state
Buat AppShell, WorkspacePicker, ProjectCard/Row, StatusBadge, ProviderMark, ResourceRow, ActivityTimeline, LogViewer, ConfirmDiff, AsyncPanel dan EnvironmentPicker. Skeleton mengikuti geometri konten, error per panel dengan Retry, hasil kosong punya Clear filters, izin terbatas menyebut operasi yang hilang, offline menampilkan Last synced. Menu overflow tidak memicu tap parent. Label pembaca layar menyebut nama, status dan tindakan. Gunakan satu controller untuk view kartu dan daftar. Ikuti docs/QA.md sebelum menyetujui baseline.
