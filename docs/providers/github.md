# GitHub • versi dan validasi
- **Tanggal cek:** 2026-12-30 WIB. Dari dokumentasi dan [spesifikasi OpenAPI resmi](https://github.com/github/rest-api-description), tanpa panggilan ke akun.
- **Versi API:** header `X-GitHub-Api-Version: 2026-03-10`. Tanpa header dipakai 2022-11-28, yang didukung sampai 10 Maret 2028. [Sumber](https://docs.github.com/en/rest/about-the-rest-api/api-versions)
- **Auth native:** fine-grained PAT dahulu. Berikutnya [device flow](https://docs.github.com/en/apps/creating-github-apps/authenticating-with-a-github-app/generating-a-user-access-token-for-a-github-app) GitHub App, tanpa client secret. Pemilik harus mendaftarkan App dan mengaktifkan device flow.
- **Origin:** `https://api.github.com`. Device flow juga memakai `https://github.com/login/`.
- **Model akun:** user, organisasi, repository. Simpan ID numerik, bukan nama. PAT hanya menjangkau repo yang dipilih pengguna.
- **Lifecycle:** token App berlaku 8 jam, refresh token 6 bulan. Refresh tanpa secret diizinkan bila token dibuat lewat device flow. [Sumber](https://docs.github.com/en/apps/creating-github-apps/authenticating-with-a-github-app/refreshing-user-access-tokens)
- **Pencabutan:** pengguna mencabutnya di pengaturan akun GitHub.

| Operasi | Metode dan path | Scope minimum (fine-grained) | ID dan paging | Kuota | Respons dan status | Test atau bukti |
|---|---|---|---|---|---|---|
| Identitas | GET `/user` | Token valid | `id` | Umum | 200, 401, 403 | Spesifikasi |
| Daftar repo | GET `/user/repos` | Metadata read | `id`, `page` + `per_page`, header Link | Umum | 200, 401, 403, 422 | Spesifikasi |
| Detail repo | GET `/repos/{owner}/{repo}` | Metadata read | `id` | Umum | 200, 301, 403, 404 | Spesifikasi |
| Branch | GET `/repos/{owner}/{repo}/branches` | Contents read | nama, Link | Umum | 200, 404 | Spesifikasi |
| Commit | GET `/repos/{owner}/{repo}/commits` | Contents read | `sha`, Link | Umum | 200, 404, 409, 422, 429 | Spesifikasi |
| Pull request | GET `/repos/{owner}/{repo}/pulls` | Pull requests read | `id` dan `number`, Link | Umum | 200, 304, 422 | Spesifikasi |
| Riwayat Actions | GET `/repos/{owner}/{repo}/actions/runs` | Actions read | `id`, Link, maks 1.000 hasil dengan filter | Umum | 200, 304 | Spesifikasi |
| Job | GET `/repos/{owner}/{repo}/actions/runs/{run_id}/jobs` | Actions read | `id`, Link | Umum | 200 | Spesifikasi |
| Log job | GET `/repos/{owner}/{repo}/actions/jobs/{job_id}/logs` | Actions read | – | Umum | 302, tautan berlaku 1 menit | Spesifikasi |
| Jalankan ulang | POST `/repos/{owner}/{repo}/actions/runs/{run_id}/rerun` atau `…/rerun-failed-jobs` | Actions write | `run_id` | Umum dan batas tulis | 201 | Spesifikasi |
| Batalkan | POST `/repos/{owner}/{repo}/actions/runs/{run_id}/cancel` | Actions write | `run_id` | Umum dan batas tulis | 202, 409 | Spesifikasi |

Izin berasal dari [daftar izin fine-grained PAT](https://docs.github.com/en/rest/authentication/permissions-required-for-fine-grained-personal-access-tokens).

- **Kuota:** 5.000 permintaan per jam per user, maksimum 100 bersamaan. Batas sekunder dapat berupa 403 atau 429, jadi baca `retry-after` dan `x-ratelimit-*`. [Sumber](https://docs.github.com/en/rest/using-the-rest-api/rate-limits-for-the-rest-api)
- **Fallback:** tanpa izin Actions, sembunyikan run dan log. 404 dapat berarti token tidak punya akses, jadi cek scope sebelum menandai hilang.
- **Idempotensi:** rerun dan cancel tidak punya kunci idempotensi. Jangan retry otomatis, baca ulang status run.
- **Konflik:** 409 pada cancel berarti muat ulang status.
- **Redaksi:** log diunduh dari origin lain. Ikuti redirect tanpa header authorization, jangan simpan URL-nya.
- **Keterbatasan:** Actions bukan bukti situs live. Status live tetap Unknown bila hanya GitHub yang terhubung.
- **Status platform:** Android, Windows, Linux dan macOS belum diuji live.
