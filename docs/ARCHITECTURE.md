# Arsitektur dan keputusan
Pilih monorepo Dart dengan apps/devdock, packages/design_system, packages/core, packages/provider_sdk, packages/storage dan providers/<id>. Tambahkan paket saat pertama dipakai. Gunakan pub workspaces jika versi yang dipilih mendukung, Melos opsional. Satu aplikasi Flutter dengan runner Android, Windows, Linux, macOS. Hindari duplikasi shell per OS. Pin toolchain yang lulus dan commit lockfile aplikasi setelah review pemilik.

## Aliran data
Widget membaca AsyncValue dari Riverpod family dengan kunci (workspaceId, connectionId, projectId, environmentId, resourceId, query). Controller menjalankan use case melalui repository. Repository membaca Drift untuk snapshot, kemudian adapter merefresh melalui Dio. Provider SDK hanya memuat kontrak dan tipe Dart. Tidak boleh mengimpor Flutter, database atau singleton token. Pemetaan JSON dilakukan pada batas adapter. Freezed dan json_serializable opsional setelah validasi generator. GoRouter mengelola redirect lock dan rute bertingkat. Composition root menginjeksi clock, vault, transport dan adapter fake/live.

| Lokasi | Tanggung jawab | Batas |
|---|---|---|
| apps/devdock/lib/app | bootstrap, router, DI, lifecycle | tidak berisi endpoint |
| features/<fitur>/presentation | widget, controller dan state | tak menyentuh Dio |
| features/<fitur>/application | use case, validasi, kebijakan tindakan | tanpa BuildContext |
| packages/core | ID bertipe, error, clock, policy | tanpa Flutter |
| packages/storage | database, migrasi, vault abstraction | tanpa UI |
| providers/<id> | client, DTO, mapper, kapabilitas | tanpa state global |

## Konsistensi
Setiap refresh memperoleh generation ID. Tampilkan snapshot cache berlabel waktu, gabungkan halaman menurut ID, terima respons hanya bila generasi dan konteks masih aktif. Upsert per batch dalam transaksi. Jangan menghapus objek jika salah satu halaman gagal. Tandai hilang setelah refresh lengkap dan validasi ulang sebelum unlink. Hindari polling per kartu. Batasi paralel per koneksi, deduplikasi request identik dan hentikan listener saat background atau lock. Normalisasi waktu ke UTC, tampilkan waktu lokal. Pisahkan latestAttempt dan liveDeployment. Respons tindakan accepted berarti pending sampai pembacaan ulang mengonfirmasi perubahan.

## Model penyimpanan yang disarankan
Semua ID internal immutable. Terapkan foreign keys, unique dan index di Drift. Jangan memakai nama atau domain sebagai primary key.
| Entitas | Field inti dan aturan |
|---|---|
| Workspace | id, name, createdAt, sortOrder |
| Project | id, workspaceId, slug, name, iconKey, domain?, pinned, archivedAt?, defaultEnvId? • unique workspaceId+slug |
| Environment | id, projectId, name, kind, remoteRef? • unique projectId+name |
| Connection | id, provider, externalAccountId, scopeId, label, secretRef, state • unique provider+account+scope |
| WorkspaceConnection | workspaceId, connectionId • membership eksplisit |
| Resource | id, connectionId, kind, remoteId, safeName, fetchedAt • unique connectionId+kind+remoteId |
| Binding | environmentId, resourceId, role • unique triple, banyak resource per role |
| Deployment | resourceId, remoteId, ref, sha, state, isLive, startedAt, durationMs • unique resourceId+remoteId |
| Snapshot | contextKey, fetchedAt, expiresAt, schemaVersion, payloadAllowlist |
| Activity | workspaceId, eventKey, objectId, time, kind, safeSummary • unique workspaceId+eventKey |
| Preference | workspaceId, deviceClass, key, value |
| ActionRecord | requestId, contextKey, operation, startedAt, result, providerRequestId? |

Buat project lalu environment lalu isi defaultEnvId dalam satu transaksi. Validasi env milik project itu. Binding hanya sah jika workspace asal memiliki membership koneksi. Batasi penghapusan resource yang masih tertaut. Tambah index untuk project per workspace, history per resource dan activity per waktu. Buat migrasi bertahap dengan fixture versi lama, backup metadata sebelum migrasi dan pemulihan tanpa reset otomatis. Jangan memuat payload mentah. Simpan maksimal 30 hari aktivitas lokal secara default, dapat dihapus. Ekspor berversi hanya metadata yang diizinkan, remap ID saat konflik, restore sebagai disconnected dan minta relink.
