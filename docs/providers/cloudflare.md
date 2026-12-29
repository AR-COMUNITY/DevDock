# Cloudflare • versi dan validasi
- **Tanggal cek:** 2026-12-30 WIB. Dari dokumentasi dan [spesifikasi OpenAPI resmi](https://github.com/cloudflare/api-schemas), tanpa panggilan ke akun.
- **Versi API:** v4.
- **Auth native:** [API token](https://developers.cloudflare.com/fundamentals/api/get-started/create-token/) dengan izin dan zone terbatas. Jangan menerima Global API Key. [OAuth PKCE](https://developers.cloudflare.com/fundamentals/oauth/create-an-oauth-client/) mendukung aplikasi mobile dan desktop tanpa secret, tetapi klien untuk umum butuh verifikasi domain dan perubahan ke publik bersifat permanen.
- **Origin:** `https://api.cloudflare.com`. OAuth juga memakai `https://dash.cloudflare.com/oauth2/`.
- **Model akun:** account, zone, record. Izin melekat pada zone atau account.
- **Lifecycle:** masa berlaku dipilih pengguna saat membuat token.
- **Pencabutan:** pengguna menghapus token di dashboard Cloudflare.

| Operasi | Metode dan path | Scope minimum | ID dan paging | Kuota | Respons dan status | Test atau bukti |
|---|---|---|---|---|---|---|
| Cek token user | GET `/client/v4/user/tokens/verify` | Token valid | `id` | Umum | 200, 4XX | Spesifikasi |
| Cek token account | GET `/client/v4/accounts/{account_id}/tokens/verify` | Token valid | `id` | Umum | 200, 4XX | Spesifikasi |
| Daftar zone | GET `/client/v4/zones` | Zone Read | `id`, `page` + `per_page` | Umum | 200, 4XX | Spesifikasi |
| Daftar DNS | GET `/client/v4/zones/{zone_id}/dns_records` | DNS Read | `id`, `page` + `per_page`, default 100 | Umum | 200, 4XX | Spesifikasi |
| Detail DNS | GET `/client/v4/zones/{zone_id}/dns_records/{dns_record_id}` | DNS Read | `id` | Umum | 200, 4XX | Spesifikasi |
| Tambah DNS | POST `/client/v4/zones/{zone_id}/dns_records` | DNS Write | `id` baru | Umum | 200, 4XX | Spesifikasi |
| Ubah DNS | PATCH `/client/v4/zones/{zone_id}/dns_records/{dns_record_id}` | DNS Write | `id` | Umum | 200, 4XX | Spesifikasi |
| Hapus DNS | DELETE `/client/v4/zones/{zone_id}/dns_records/{dns_record_id}` | DNS Write | `id` | Umum | 200, 4XX | Spesifikasi |
| Purge terpilih | POST `/client/v4/zones/{zone_id}/purge_cache` | Cache Purge | – | Per paket, Free 5 per menit | 200, 4XX | Spesifikasi |
| Workers | GET `/client/v4/accounts/{account_id}/workers/scripts` | Workers Scripts Read | `id` | Umum | 200, 4XX | Spesifikasi |
| Pages | GET `/client/v4/accounts/{account_id}/pages/projects` | Pages Read | `id`, `page` | Umum | 200, 4XX | Spesifikasi |
| Tunnel | GET `/client/v4/accounts/{account_id}/cfd_tunnel` | Cloudflare Tunnel Read | `id`, `page` | Umum | 200, 4XX | Spesifikasi |

- **Kuota:** 1.200 permintaan per 5 menit per user, gabungan dengan dashboard. Bila terlampaui, semua panggilan ditolak 5 menit. Baca `Ratelimit` dan `retry-after`. [Sumber](https://developers.cloudflare.com/fundamentals/api/reference/limits/)
- **Purge:** gunakan `files`, `tags`, `hosts` atau `prefixes`. `purge_everything` tidak ditawarkan pada MVP. Respons 200 hanya berarti permintaan diterima. [Batas paket](https://developers.cloudflare.com/cache/how-to/purge-cache/)
- **Atribut DNS:** `ttl` 1 berarti Auto, selain itu 60–86400 detik (minimum 30 di Enterprise). MX wajib `priority`, yang akan dipindah ke `data`. Pertahankan `comment`, `tags` dan `settings`.
- **Tulis aman:** pakai PATCH hanya untuk field yang berubah. PUT menimpa record dan tidak dipakai.
- **Fallback:** tipe record yang tidak dikenal ditampilkan sebagai baca saja.
- **Idempotensi:** jangan retry POST otomatis. Setelah timeout, baca daftar berdasarkan nama dan tipe.
- **Konflik:** spesifikasi yang diperiksa tidak menunjukkan If-Match. Baca ulang record tepat sebelum PATCH dan bandingkan dengan snapshot. Celah balapan kecil tetap ada dan harus disampaikan saat review.
- **Redaksi:** isi TXT bisa berupa token verifikasi, jadi jangan masuk log atau ekspor.
- **Status platform:** Android, Windows, Linux dan macOS belum diuji live.
