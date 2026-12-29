# DevDock • aturan kerja repo
Baca README.md, docs/PRODUCT.md, docs/UI.md, docs/SECURITY.md dan prompt aktif. Periksa git status dan struktur yang sudah ada. Jaga perubahan pengguna, hindari scaffold yang menimpa root. Kerjakan satu fase per permintaan. Gunakan bahasa Indonesia dalam laporan dan Inggris pada UI. Simpan dokumen dan PNG ini sebagai referensi pengembangan, jangan masukkan ke bundle aplikasi.

- Flutter stable, Dart, Android lebih dulu, Windows/Linux/macOS sejak fondasi. Tanpa backend DevDock, login wajib, telemetry atau sinkronisasi otomatis. Gunakan fake deterministik di demo dan CI. Jangan mengakses akun nyata, mengubah DNS, deploy, publish, commit atau push tanpa instruksi eksplisit.
- Pisahkan state UI, domain dan adapter. Validasi package dan API lewat dokumentasi resmi sebelum integrasi. Catat bukti, versi, keterbatasan dan fallback. Jangan membuat endpoint, scope, dukungan platform atau hasil uji fiktif.
- Buka PNG terkait sebelum mengubah layar. Jika agent tak bisa melihat PNG, pakai spesifikasi dan beri status visual belum diverifikasi. Jangan mengganti desain, menggunakan gambar sebagai layar atau meloloskan snapshot otomatis.
- Selesaikan bagian yang tidak terhambat. Jangan merusak mode offline karena token atau host build tidak tersedia. Tulis laporan sesuai templates/REPORT.md dan perbarui STATUS.md dengan bukti. Hindari rahasia di seluruh artefak.
