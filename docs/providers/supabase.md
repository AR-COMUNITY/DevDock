# Supabase • versi dan validasi
- **Tanggal cek:** 2026-12-30 WIB. Dari dokumentasi dan [spesifikasi OpenAPI resmi](https://api.supabase.com/api/v1-json), tanpa panggilan ke akun.
- **Versi API:** Management API v1.
- **Auth native:** [scoped personal access token](https://supabase.com/docs/guides/platform/personal-access-tokens) yang dibatasi organisasi, project dan izin. Beri peringatan untuk token Legacy karena memberi akses penuh. OAuth tidak dipakai: [dokumentasinya](https://supabase.com/docs/guides/integrations/build-a-supabase-oauth-integration) meminta client secret, yang tidak boleh ditanam di aplikasi.
- **Origin:** `https://api.supabase.com`. Origin project `https://<ref>.supabase.co` memakai kredensial terpisah dan di luar MVP.
- **Model akun:** organisasi (`slug`), project (`ref`, 20 huruf kecil). Izin token tidak pernah melebihi peran pengguna.
- **Lifecycle:** masa berlaku dipilih pengguna.
- **Pencabutan:** pengguna menghapus token di dashboard Supabase.

| Operasi | Metode dan path | Scope minimum (PAT) | ID dan paging | Kuota | Respons dan status | Test atau bukti |
|---|---|---|---|---|---|---|
| Daftar organisasi | GET `/v1/organizations` | Organizations read | `slug`, tanpa paging | Per user | 200, 401, 403, 429 | Spesifikasi |
| Daftar project | GET `/v1/projects` | Projects (account-wide) read | `ref`, tanpa paging | Per user | 200, 401, 403, 429 | Spesifikasi |
| Project per organisasi | GET `/v1/organizations/{slug}/projects` | Organization projects read | `ref`, `offset` + `limit` | Per organisasi | 200, 401, 403, 429 | Spesifikasi |
| Detail project | GET `/v1/projects/{ref}` | Project settings read | `ref` | Per project | 200, 401, 403, 429 | Spesifikasi |
| Health | GET `/v1/projects/{ref}/health?services=…` | Project settings read | nama service | Per project | 200, 401, 403, 429, 500 | Spesifikasi, `services` wajib |
| Daftar bucket | GET `/v1/projects/{ref}/storage/buckets` | Storage read | `id`, tanpa paging | Per project | 200, 401, 403, 429 | Spesifikasi |
| Daftar backup | GET `/v1/projects/{ref}/database/backups` | Backups read | – | Per project | 200, 401, 403, 429 | Spesifikasi |

- **Kuota:** 120 permintaan per menit per user, per project atau organisasi, per endpoint. Lewat batas menghasilkan 429. [Sumber](https://supabase.com/docs/reference/api/introduction)
- **Pemetaan health:** `ACTIVE_HEALTHY` → Healthy, `COMING_UP` → Starting, `UNHEALTHY` → Unhealthy. Field `healthy` sudah deprecated. Nilai lain → Unknown.
- **Fallback:** bila izin Projects tidak ada, pengguna dapat memasukkan `ref`, lalu aplikasi memeriksanya lewat detail project.
- **Operasi yang tidak dipakai:** API key (`/api-keys`), SQL (`/database/query`), pause dan restore. Token manajemen tidak boleh dianggap sebagai izin SQL.
- **Idempotensi dan konflik:** MVP hanya membaca, jadi belum berlaku.
- **Redaksi:** jangan simpan host database, connection string, API key atau secret.
- **Keterbatasan:** isi bucket memerlukan kredensial project tersendiri.
- **Status platform:** Android, Windows, Linux dan macOS belum diuji live.
