# Model ancaman dan tindakan
Asumsi perangkat milik pengguna tetapi bisa hilang, akun dapat kedaluwarsa, respons jarak jauh dan log tidak tepercaya. Batas utama adalah proses aplikasi, vault OS, endpoint provider dan artefak ekspor. Mode lokal tidak melindungi dari perangkat yang sudah dikompromikan.

## Kredensial dan transport
- Prefer token user terbatas atau OAuth untuk native public client yang didukung provider. Jangan menanam client secret di APK, binary, .env atau repo. Untuk alur browser gunakan browser sistem, state, PKCE bila didukung, callback ketat, sekali pakai dan timeout. Jika provider membutuhkan secret server, pilih alternatif resmi lain atau nonaktifkan integrasi itu.
- Uji flutter_secure_storage per OS, termasuk saat keychain terkunci dan backend penyimpanan tidak tersedia. Drift hanya menyimpan opaque secretRef. Fail closed untuk koneksi baru saat vault gagal. Bersihkan orphan jika penyimpanan metadata gagal. Pisahkan kunci per akun. Lock menutup terminal, membersihkan tampilan dan membatalkan request. Biometrik hanya bila platform mendukung. Auto-lock saat idle dan cek ulang saat resume.
- Gunakan HTTPS dan verifikasi sertifikat bawaan. Tetapkan origin tiap adapter, jangan meneruskan token lewat redirect lintas origin. Pisahkan client alat API dan AI dari client provider. Pada SSH cocokkan fingerprint host yang diverifikasi pengguna. Blok jika berubah sampai diverifikasi ulang.
- Rahasiakan authorization, cookie, URL bertanda tangan, password, private key, URL database, nilai env, query dan badan data. Gunakan allowlist metadata untuk telemetry lokal. Sanitasi sebelum log, clipboard, crash report, cache, ekspor, fixture dan prompt AI. Jangan tampilkan ulang secret setelah save. Gunakan sentinel palsu dalam tes kebocoran.
- Backup awal hanya metadata nonrahasia. Untuk backup terenkripsi gunakan library mapan dengan format versioned dan authenticated encryption, tanpa merancang kriptografi sendiri. Verifikasi integritas sebelum restore. Uji password salah dan file rusak. Jangan mengekspor token atau SSH key.

## Pipeline aksi bersama
1. Bangun ActionIntent berisi ID koneksi, workspace, project, environment, target, operasi, diff yang disensor dan waktu kedaluwarsa.
2. Validasi lock, online, membership, capability terbaru, read-only dan identitas remote. Validasi ulang di use case walaupun tombol terlihat disabled. Read-only memblokir juga terminal interaktif, SQL bebas, API Client bebas dan automation yang bisa menulis.
3. Baca kondisi terbaru, deteksi konflik dengan snapshot dan tunjukkan blast radius termasuk binding bersama. Review perubahan, lingkungan dan akun. Minta konfirmasi eksplisit untuk mutasi. Minta nama target untuk hapus atau operasi berisiko di Production. Batalkan intent setelah ganti konteks.
4. Cegah double tap, eksekusi sekali. Jangan retry otomatis pada perubahan dengan hasil ambigu. Tandai Unknown, refresh status dari sumber dan tawarkan pemeriksaan manual. Jika gagal sebagian, jelaskan item berhasil dan gagal. Rollback hanya lewat operasi provider yang tersedia dengan konfirmasi baru.
5. Rekam tipe tindakan, waktu, target nonrahasia dan hasil. Uji jalur dari menu, shortcut, deep link, automation, AI dan plugin. Mode demo hanya mengubah state sementara.

## Batas tambahan
Tampilkan log sebagai teks biasa. Sanitasi kontrol terminal berbahaya dan cegah clipboard otomatis. Batasi ukuran file dan response. Jangan jalankan instruksi dari log atau output AI. Custom provider deklaratif menggunakan origin yang disetujui, binding rahasia khusus, path relatif tervalidasi, tanpa eval atau kode dinamis. Jangan menaruh token asli dalam chat coding agent atau menjalankan uji tulis terhadap production.
