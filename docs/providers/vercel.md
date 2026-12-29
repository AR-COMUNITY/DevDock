# Vercel • versi dan validasi
- **Tanggal cek:** 2026-12-30 WIB. Dari dokumentasi dan [spesifikasi OpenAPI resmi](https://openapi.vercel.sh), tanpa panggilan ke akun.
- **Versi API:** per endpoint, tertulis di path. Pin tiap path dan tinjau ulang di fase 07.
- **Auth native:** [access token](https://vercel.com/docs/accounts/access-tokens) buatan pengguna, dengan scope tim atau project dan masa berlaku. OAuth tersedia untuk [klien publik tanpa secret](https://vercel.com/docs/sign-in-with-vercel/manage-from-dashboard) dengan PKCE, tetapi izin untuk memanggil API masih [private beta](https://vercel.com/docs/sign-in-with-vercel/scopes-and-permissions).
- **Origin:** `https://api.vercel.com`.
- **Model akun:** user, tim, project. Token full account memerlukan `teamId`. Token tim atau project tidak.
- **Lifecycle:** nilai token hanya tampil sekali dan masa berlaku dipilih saat dibuat. Token OAuth berlaku 1 jam, refresh token 30 hari dan berganti setiap dipakai.
- **Pencabutan:** pengguna menghapus token di Account Tokens.

| Operasi | Metode dan path | Scope minimum | ID dan paging | Kuota | Respons dan status | Test atau bukti |
|---|---|---|---|---|---|---|
| Identitas | GET `/v2/user` | Full account | `id` | Header | 200, 401, 403 | Spesifikasi |
| Daftar tim | GET `/v2/teams` | Full account | `id`, `until` | Header | 200, 401, 403 | Spesifikasi |
| Daftar project | GET `/v10/projects` | Tim atau project | `id`, `from` dan `limit` | Header | 200, 401, 403 | Spesifikasi |
| Detail dan target live | GET `/v9/projects/{idOrName}` | Project | `id` | Header | 200, 404 | Spesifikasi, field `targets` |
| Riwayat deployment | GET `/v7/deployments` | Project | ID deployment, `until` dan `limit` | 500 per menit | 200, 401, 403, 404, 422 | Spesifikasi |
| Detail deployment | GET `/v13/deployments/{idOrUrl}` | Project | ID deployment | Header | 200, 404, 410, 429 | Spesifikasi |
| Log build | GET `/v3/deployments/{idOrUrl}/events` | Project | `since`, `until`, `follow` | Header | 200, 404, 410 | Spesifikasi |
| Domain project | GET `/v9/projects/{idOrName}/domains` | Project | nama, `until` | Header | 200, 404 | Spesifikasi |
| Metadata env | GET `/v10/projects/{idOrName}/env` | Project | `id` | 500 per menit | 200, 404 | Spesifikasi |
| Ubah env | PATCH `/v9/projects/{idOrName}/env/{id}` | Project, hak tulis | `id` | 120 per menit | 200, 403, 404, 409, 429 | Spesifikasi |
| Redeploy | POST `/v13/deployments` dengan `deploymentId` | Project, hak tulis | ID baru pada respons | Free 100 per jam | 200, 402, 403, 409, 429 | Spesifikasi |

"Scope minimum" adalah jangkauan token. Halaman token tidak menyediakan pembatasan khusus baca, jadi mode read-only DevDock menjadi pengaman utama. Endpoint identitas dengan token tim atau project diperkirakan ditolak (asumsi, uji di fase 07) dan akun dikenali lewat daftar project.

- **Kuota:** [tabel batas resmi](https://vercel.com/docs/limits). "Header" berarti memakai `X-RateLimit-*` dan `Retry-After` dari respons.
- **Live dan terakhir:** `READY` hanya berarti build selesai. Status live diambil dari `targets` project atau `readySubstate` bernilai `PROMOTED`. Bila keduanya tidak ada, tampilkan Unknown.
- **Pemetaan status:** `READY` → Ready. `BUILDING`, `INITIALIZING`, `QUEUED` → Building. `ERROR` → Failed. `CANCELED` → Canceled. Nilai lain → Unknown.
- **Fallback:** tanpa streaming log, polling saat foreground sampai status akhir.
- **Idempotensi:** redeploy membuat deployment baru. Setelah timeout, tandai Unknown lalu cari di riwayat, jangan kirim ulang.
- **Konflik:** baca ulang env sebelum menulis karena tidak ada ETag pada spesifikasi yang diperiksa.
- **Redaksi:** hanya simpan nama, target dan tipe env. Buang field nilai di mapper, karena tipe config dapat dibaca kembali.
- **Keterbatasan:** log runtime dibatasi sekitar 5 menit per koneksi dan kuota paket, di luar MVP.
- **Status platform:** Android, Windows, Linux dan macOS belum diuji live.
