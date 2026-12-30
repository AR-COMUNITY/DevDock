# Provider SDK dan matriks validasi
Ini target adapter. Sebelum menulis client, isi templates/PROVIDER.md dari dokumentasi resmi terkini. Tautan di bawah adalah titik awal pengecekan. Scope, versi dan endpoint belum dikunci. Dukungan baca tidak mengimplikasikan dukungan tulis.

## Kontrak konseptual Dart
```dart
abstract interface class ProviderAdapter {
  String get providerId;
  Future<AccountInfo> identify(SessionRef session);
  Future<Capabilities> capabilities(RequestContext context);
  Future<Page<RemoteResource>> discover(RequestContext context, PageQuery query);
  Future<ResourceSnapshot> refresh(RequestContext context, ResourceRef target);
}
abstract interface class DeploymentReader {
  Future<Page<Build>> history(RequestContext context, PageQuery query);
  Stream<LogChunk> logs(RequestContext context, BuildRef build);
}
abstract interface class MutationPort {
  Future<ActionReceipt> execute(ApprovedIntent intent);
}
```
SessionRef hanya handle. RequestContext mengikat akun, scope, workspace, environment, deadline dan pembatalan. PageQuery menyimpan cursor opaque dan limit. Page membawa nextCursor dan fetchedAt. Capabilities adalah irisan kemampuan adapter, plan, izin user, OS dan kebijakan lokal. Pisahkan reader dan writer tiap fitur. ApprovedIntent dibuat oleh policy setelah review, diverifikasi ulang saat eksekusi. Jangan mengekspos raw transport melalui SDK UI.

| Adapter | Identitas dan penemuan | Target baca dan aksi | Referensi awal |
|---|---|---|---|
| GitHub | user, owner, repo ID | repo, branch, commit, PR, Actions, log tersensor | https://docs.github.com/en/rest |
| Vercel | user, team, project ID | project, deployment, domain, build events, env metadata dan redeploy | https://vercel.com/docs/rest-api |
| Cloudflare | account, zone, record ID | DNS A/AAAA/CNAME/MX/TXT, proxy, TTL, purge terpilih, inventaris Workers/Pages/Tunnel | https://developers.cloudflare.com/api/ |
| Supabase | organization dan project ref | metadata, health bila ada, storage berdasarkan akses terpisah | https://supabase.com/docs/reference/api/introduction |
| SSH | host, port, username, fingerprint | shell, SFTP, statistik, service melalui adapter terpisah | dokumentasi library yang divalidasi |
| S3 compatible | endpoint, region, bucket, key | list, upload, download, delete terkonfirmasi | https://docs.aws.amazon.com/AmazonS3/latest/API/ |

Pisahkan kredensial manajemen Supabase dari akses data dan database. Jangan menyimpulkan akses SQL dari token manajemen. Label build terbaru dan live harus bersumber dari data terverifikasi, gunakan Unknown bila alias live tidak tersedia. Untuk DNS, dukung atribut berbeda tiap tipe, termasuk priority MX. Pertahankan field tak diedit. Tolak edit bila atribut wajib tak bisa dipertahankan.

### Menulis adapter
Kontrak yang berlaku ada di `packages/provider_sdk`. Semua adapter baru:
1. Menerima `TransportDeps` dan membuat `ProviderTransport` dengan satu origin HTTPS. Path ditulis per segmen.
2. Memetakan JSON lewat `Json`. Field wajib yang hilang menjadi `invalidResponse`, status asing menjadi Unknown.
3. Mengimplementasikan `DeploymentReader` atau `MutationPort` hanya bila didukung. Tulis hanya lewat `ProviderTransport.write`, yang meminta `ApprovedIntent`.
4. Lulus `runProviderContract` dari `packages/provider_testing` dengan fixture miliknya. Contoh: `packages/provider_sdk/test/fake_contract_test.dart`, dan `providers/github` untuk adapter nyata.
5. Mengimplementasikan `RepositoryReader` bila punya kode sumber. Bagian yang tidak boleh dibaca dicatat di `denied`, bukan menggagalkan semuanya.

## Kesalahan dan refresh
| Kondisi | Perilaku |
|---|---|
| 401 | refresh sekali jika diizinkan lalu Reconnect |
| 403 | jelaskan keterbatasan scope/plan atau kuota sesuai payload |
| 404 | cek ulang scope sebelum menandai hilang |
| 409/412 | muat ulang dan ulangi review |
| 429 | ikuti Retry-After, antrekan baca per akun |
| Timeout/5xx | retry baca terbatas dengan backoff dan jitter, mutasi Unknown |
| Payload berubah | mapping defensif, status Unknown, diagnostik aman |
Gunakan ETag jika tersedia. Streaming hanya jika didukung, jika tidak polling saat foreground dan hentikan setelah status terminal. Batasi halaman dan deteksi cursor berulang. Per provider siapkan fixtures sukses, kosong, pagination, denied, rate limit dan payload parsial.

## Perluasan setelah adapter inti
Gunakan template modul fase 19 untuk Railway, Netlify, Render, Fly.io, DigitalOcean, Neon, Turso, MongoDB Atlas, Upstash, PlanetScale, GitLab, Bitbucket, Porkbun, Namecheap, Firebase, AWS, R2 dan B2. Tiap provider punya matriks izin dan bukti sebelum disebut didukung. Provider AI dipisahkan dari akun infrastruktur. OpenAI-compatible BYOK merupakan target awal.
