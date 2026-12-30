# GitHub • versi dan validasi
- **Tanggal cek:** 2026-12-30 WIB, dicek ulang di fase 06. Dari dokumentasi dan [spesifikasi OpenAPI resmi](https://github.com/github/rest-api-description), tanpa panggilan ke akun.
- **Implementasi:** `providers/github`, baca saja. Diuji dengan server GitHub palsu, belum dengan akun nyata.
- **Versi API:** header `X-GitHub-Api-Version: 2026-03-10`. Tanpa header dipakai 2022-11-28, yang didukung sampai 10 Maret 2028. [Sumber](https://docs.github.com/en/rest/about-the-rest-api/api-versions)
- **Auth native:** fine-grained PAT dahulu. Berikutnya [device flow](https://docs.github.com/en/apps/creating-github-apps/authenticating-with-a-github-app/generating-a-user-access-token-for-a-github-app) GitHub App, tanpa client secret. Pemilik harus mendaftarkan App dan mengaktifkan device flow.
- **Origin:** `https://api.github.com`. Device flow juga memakai `https://github.com/login/`.
- **Model akun:** user, organisasi, repository. Simpan ID numerik, bukan nama. Satu fine-grained PAT hanya berlaku untuk satu pemilik repo (pribadi atau satu organisasi) dan repo yang dipilih pengguna. Karena itu satu orang bisa punya beberapa koneksi, dibedakan oleh ID pemilik.
- **Halaman pembuatan token:** `https://github.com/settings/personal-access-tokens/new` dengan `contents`, `actions` dan `pull_requests` bernilai `read`. Izin Metadata selalu ikut.
- **Lifecycle:** token App berlaku 8 jam, refresh token 6 bulan. Refresh tanpa secret diizinkan bila token dibuat lewat device flow. [Sumber](https://docs.github.com/en/apps/creating-github-apps/authenticating-with-a-github-app/refreshing-user-access-tokens)
- **Pencabutan:** pengguna mencabutnya di pengaturan akun GitHub.

| Operasi | Metode dan path | Scope minimum (fine-grained) | ID dan paging | Kuota | Respons dan status | Test atau bukti |
|---|---|---|---|---|---|---|
| Identitas | GET `/user` | Token valid | `id` | Umum | 200, 401, 403 | `github_test.dart` |
| Daftar repo | GET `/user/repos` | Metadata read | `id`, `page` + `per_page`, header Link | Umum | 200, 401, 403, 422 | `github_test.dart`, paging |
| Detail repo | GET `/repos/{owner}/{repo}` | Metadata read | `id` | Umum | 200, 301, 403, 404 | `github_test.dart`, rename |
| Branch | GET `/repos/{owner}/{repo}/branches` | Contents read | nama, Link | Umum | 200, 404 | Tidak dipakai. Branch default ada di detail repo |
| Commit | GET `/repos/{owner}/{repo}/commits` | Contents read | `sha`, Link | Umum | 200, 404, 409, 422, 429 | `github_test.dart`, repo kosong 409 |
| Push | GET `/repos/{owner}/{repo}/activity` | Contents read | `id`, cursor lewat Link | Umum | 200, 422 | `github_test.dart` |
| Pull request | GET `/repos/{owner}/{repo}/pulls` | Pull requests read | `id` dan `number`, Link | Umum | 200, 304, 422 | `github_test.dart` |
| Riwayat Actions | GET `/repos/{owner}/{repo}/actions/runs` | Actions read | `id`, Link, maks 1.000 hasil dengan filter | Umum | 200, 304 | `github_test.dart` |
| Job | GET `/repos/{owner}/{repo}/actions/runs/{run_id}/jobs` | Actions read | `id`, Link | Umum | 200 | `github_test.dart` |
| Log job | GET `/repos/{owner}/{repo}/actions/jobs/{job_id}/logs` | Actions read | – | Umum | 302, tautan berlaku 1 menit | `github_test.dart`, `transport_test.dart` |
| Jalankan ulang | POST `/repos/{owner}/{repo}/actions/runs/{run_id}/rerun` atau `…/rerun-failed-jobs` | Actions write | `run_id` | Umum dan batas tulis | 201 | Belum dibuat |
| Batalkan | POST `/repos/{owner}/{repo}/actions/runs/{run_id}/cancel` | Actions write | `run_id` | Umum dan batas tulis | 202, 409 | Belum dibuat |

Izin berasal dari [daftar izin fine-grained PAT](https://docs.github.com/en/rest/authentication/permissions-required-for-fine-grained-personal-access-tokens).

- **Kuota:** 5.000 permintaan per jam per user, maksimum 100 bersamaan. Batas sekunder dapat berupa 403 atau 429, jadi baca `retry-after` dan `x-ratelimit-*`. [Sumber](https://docs.github.com/en/rest/using-the-rest-api/rate-limits-for-the-rest-api)
- **Rename:** permintaan ke nama lama dijawab 301 dan diikuti dalam origin yang sama. ID pada jawaban dicocokkan, jadi repo lain yang memakai nama lama ditolak. Mencari repo berdasarkan ID tidak terdokumentasi, jadi tidak dipakai.
- **Fallback:** tanpa izin Actions, kartu menampilkan No access dan bagian lain tetap terbaca. Izin pull request atau commit yang kurang tampil sebagai No permission. 404 dapat berarti token tidak punya akses, jadi labelnya Not found dan project tidak dihapus.
- **Idempotensi:** rerun dan cancel tidak punya kunci idempotensi. Jangan retry otomatis, baca ulang status run.
- **Konflik:** 409 pada cancel berarti muat ulang status.
- **Redaksi:** log diunduh dari `*.blob.core.windows.net` atau `*.actions.githubusercontent.com` ([daftar host resmi](https://docs.github.com/en/actions/reference/runners/self-hosted-runners)). Token dan header GitHub tidak ikut, tautan lain ditolak, URL tidak disimpan.
- **Keterbatasan:**
  - Actions bukan bukti situs live. Run yang berhasil berstatus CI passed, tidak pernah Ready atau Live.
  - Hanya run di branch default. Run dari fork tidak dihitung.
  - Izin fine-grained PAT tidak bisa dibaca lewat API, jadi izin yang kurang baru diketahui saat permintaan ditolak.
  - Batas sekunder berupa 403 tanpa `retry-after` terbaca sebagai izin ditolak.
- **Status platform:** Android, Windows, Linux dan macOS belum diuji live.
