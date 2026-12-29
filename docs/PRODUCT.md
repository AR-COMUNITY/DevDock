# Produk dan perilaku
DevDock menggabungkan resource lintas provider di perangkat pengguna. Contoh alur inti dalam bahasa UI Inggris berikut menjadi kontrak produk. Satu instalasi dapat dipakai tanpa akun DevDock. Workspace merupakan pengelompokan lokal, tidak memberikan akses baru ke provider dan tidak menyinkronkan perangkat.

## Dari instalasi sampai penggunaan harian
1. Pada database kosong tawarkan Create workspace, Import backup atau Try demo. Demo memakai database dan adapter sendiri, label Demo terlihat, keluar demo tidak menyentuh data utama. Buat workspace lokal lalu pilih Connect service atau New project.
2. Services → Connect service → provider → label akun → otorisasi → uji baca → ringkasan identitas dan izin → simpan. Jika akun sudah ada, tawarkan relink. Cancel membuang kredensial sementara. Koneksi terputus tidak menghapus project.
3. Projects → Import → pilih akun dan cakupan tim → cari dengan pagination → centang resource → preview mapping → pilih project baru/yang ada dan environment → confirm. Cocokkan ID tetap dulu. Domain dan nama hanya saran. Import berulang harus idempoten. Konflik wajib diselesaikan sebelum commit lokal. Tampilkan hasil per item, retry hanya yang gagal.
4. Projects → New project → nama wajib, ikon, domain opsional, workspace → buat Production dan tawarkan Preview, Staging, Development atau Custom. Project tanpa provider tetap valid. Add resource dapat memilih resource lama. Satu VPS boleh tertaut ke Aoyami dan AR API. Sebelum aksi restart, tampilkan seluruh project terdampak yang diketahui.
5. Home menonjolkan pinned dan kejadian terbaru. Projects adalah inventaris semua project. Buka Youra dari filter Failed. Current production tetap Ready saat build baru gagal. Buka log, tinjau variabel, minta konfirmasi redeploy. Cek ulang status server sebelum menyatakan berhasil.
6. Archive menyembunyikan kartu dari daftar aktif dan bisa dibatalkan. Unlink hanya melepas relasi lokal. Disconnect menunjukkan semua relasi terdampak, membuang token lokal dan menawarkan petunjuk pencabutan di provider. Hapus lokal tidak pernah menghapus resource cloud. Workspace terakhir boleh dihapus setelah konfirmasi nama, kembali ke onboarding.
7. Pindah workspace membatalkan request lama dan mereset detail terpilih. Simpan filter serta posisi scroll per workspace. Saat offline, tampilkan waktu pembaruan terakhir, nonaktifkan mutasi, jangan antrekan tindakan produksi. Setelah online lakukan refresh baca.

## Kontrak navigasi
| Lokasi | Tujuan dan state |
|---|---|
| /start dan /unlock | Setup atau buka kunci sebelum memuat detail |
| /w/:wid/home | Ringkasan, pinned, aktivitas |
| /w/:wid/projects | q, status, provider, sort, view, archived |
| /w/:wid/projects/:pid/e/:eid/:tab | overview, deployments, activity, resources, domains, storage, databases, logs, analytics, environment, settings |
| /w/:wid/projects/:pid/e/:eid/deployments/:did | Detail build berdasarkan ID, bukan urutan |
| /w/:wid/services/:cid | Koneksi dan daftar resource |
| /w/:wid/services/:cid/dns/:zone | Record dan editor |
| /w/:wid/activity dan /settings | Timeline workspace dan preferensi lokal |
| /w/:wid/tools/:tool | Terminal, SQL Editor, API Client dan tools tambahan |
Gunakan ID lokal opaque. Validasi keanggotaan setiap rute, termasuk deep link dan setelah unlock. Tab tanpa kapabilitas disembunyikan. Di mobile, detail setiap project menampilkan Overview, Deployments, Activity dalam urutan itu dan baris tab dapat digeser. Di desktop, susunan tab mengikuti PNG 04 dan 06, sedangkan aktivitas project tampil sebagai panel Recent activity di Overview. Jika izin hilang ketika tab terbuka, tampilkan alasan dan kembali ke Overview. Android Back menutup sheet sebelum pop detail. Desktop Escape menutup overlay dan mengembalikan fokus.

## Tahap rilis
Demo visual setelah 05. Kandidat MVP internal setelah 09 dengan GitHub, Vercel, Cloudflare dan Supabase memakai data nyata sesuai izin teruji. Modul lanjutan 10–19 dapat dinonaktifkan per kapabilitas. Audit dan paket rilis publik ada di 20–21. Status teruji ditentukan per platform dan operasi. iOS dan web di luar target awal. Lisensi Apache-2.0 hanya usulan sampai pemilik menentukan lisensi.
