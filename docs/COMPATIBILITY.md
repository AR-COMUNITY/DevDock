# Kompatibilitas dan toolchain
Dicek 2026-12-30 WIB. **Diuji** berarti dijalankan di container Ubuntu 24.04 x64. **Klaim** berarti tercantum di dokumentasi resmi atau metadata pub.dev dan belum dijalankan di sini.

## Toolchain yang dipin
| Komponen | Versi | Sumber |
|---|---|---|
| Flutter stable | 3.50.4, revisi `fd84ba6db81a704a5cc59ea539c3ecc244c930b3` | [arsip rilis](https://storage.googleapis.com/flutter_infra_release/releases/releases_linux.json) |
| Dart | 3.14.4 | Bawaan Flutter |
| SHA-256 arsip Linux | `42e2c5ae1fb14b1653570b17d5f7b30d11cc3fb412d03e695ef8150bb8abf468` | Dicocokkan setelah unduh |
| Gradle, AGP, Kotlin | 9.5.0, 9.3.1, 2.4.20 | Template Flutter 3.50.4 |
| Android SDK | compile dan target 36, min 24, build-tools 36.0.0 | Template Flutter |
| Android NDK, CMake | 28.2.13676358, 3.22.1 | Template Flutter, sdkmanager |
| Java | OpenJDK 21 host, target bytecode 17 | Diuji |

## Dukungan OS
Sumber: [platform yang didukung Flutter 3.50](https://docs.flutter.dev/reference/supported-platforms).

| Target | Didukung Flutter | Host build | Status |
|---|---|---|---|
| Android | API 24–37 | Linux, Windows, macOS | Diuji: APK debug terbentuk. Belum dijalankan di perangkat |
| Linux | Ubuntu 20.04–24.04 LTS, Debian 10–13 | Linux | Diuji: bundle debug terbentuk dan proses berjalan di Xvfb |
| Windows | 10 dan 11 | Windows | Build debug lulus di CI fase 01. Belum dibuka |
| macOS | 12–27, dukungan Intel sedang dihentikan | macOS | Build debug lulus di CI fase 01 (Arm64). Belum dibuka |

## Gap toolchain per host
| Host | Gap | Pemulihan |
|---|---|---|
| Container ini, kondisi awal | Flutter, Dart, Android SDK, GTK 3 dan libsecret tidak ada | Dipasang sementara di luar repo. Hilang saat container diganti |
| Container ini, sekarang | Tidak ada `/dev/kvm` dan perangkat Android | Uji APK di HP atau emulator pada host lain |
| VPS atau CI Linux | Perlu paket sistem | Perintah di bawah |
| Windows | Host tidak tersedia | Runner Windows, Visual Studio dengan workload [Desktop development with C++](https://docs.flutter.dev/platform-integration/windows/setup), lalu `flutter doctor -v` dan `flutter build windows` |
| macOS | Host tidak tersedia | Runner macOS, [Xcode](https://docs.flutter.dev/platform-integration/macos/setup), lalu `flutter doctor -v` dan `flutter build macos` |

Host Linux:
```sh
sudo apt-get install -y clang cmake ninja-build pkg-config libgtk-3-dev mesa-utils xvfb
sdkmanager "platform-tools" "platforms;android-36" "build-tools;36.0.0" "ndk;28.2.13676358" "cmake;3.22.1"
flutter doctor -v
```
Maven Central sempat membalas 429 pada build Android pertama. Ulangi build, batasi dengan `org.gradle.workers.max=2` dan simpan cache Gradle di CI.

## Paket
Versi adalah hasil resolusi bersama pada Flutter 3.50.4. Tautan paket: `https://pub.dev/packages/<nama>`.

| Paket | Versi | Fase | A | W | L | M | Status |
|---|---|---|---|---|---|---|---|
| material_ui | 1.14.0 | 01 | ✓ | ✓ | ✓ | ✓ | Diuji |
| flutter_riverpod | 3.5.0 | 01 | ✓ | ✓ | ✓ | ✓ | Diuji |
| go_router | 18.2.1 | 01 | ✓ | ✓ | ✓ | ✓ | Diuji |
| flutter_lints | 6.0.0 | 01 | – | – | – | – | Diuji |
| test, lints | 1.32.0, 6.1.0 | 01 | – | – | – | – | Diuji, untuk paket Dart murni |
| lucide_icons_flutter | 4.0.5 | 01 | ✓ | ✓ | ✓ | ✓ | Diuji |
| flutter_svg | 2.6.0 | 02 | ✓ | ✓ | ✓ | ✓ | Resolusi saja |
| fl_chart | 1.3.2 | 05 | ✓ | ✓ | ✓ | ✓ | Diuji |
| drift, drift_dev | 2.36.0 | 03 | ✓ | ✓ | ✓ | ✓ | Diuji, termasuk migrasi berkas |
| sqlite3 | 3.9.4 | 03 | ✓ | ✓ | ✓ | ✓ | Diuji |
| build_runner | 2.17.2 | 03 | – | – | – | – | Diuji |
| flutter_secure_storage | 11.2.0 | 03 | ✓ | ✓ | ✓ | ✓ | Runtime diuji di Linux saja |
| flutter_secure_storage_linux_secret_service | 0.1.0 | 03 | – | – | ✓ | – | Diuji dan diaudit, lihat D06 |
| local_auth | 3.0.4 | 03 | ✓ | ✓ | ✗ | ✓ | Kompilasi saja, belum dicoba di perangkat |
| path_provider, file_selector | 2.1.7, 1.1.0 | 03 | ✓ | ✓ | ✓ | ✓ | path_provider diuji di Linux, dialog berkas belum dicoba |
| dio | 5.12.0 | 04 | ✓ | ✓ | ✓ | ✓ | Diuji di Linux dengan soket lokal, tanpa HTTPS ke provider |
| url_launcher | 6.3.3 | 06 | ✓ | ✓ | ✓ | ✓ | Kompilasi saja, belum dicoba di perangkat |
| app_links | 7.2.2 | 06+ | ✓ | ✓ | ✓ | ✓ | Kompilasi saja |
| dartssh2 | 4.6.0 | 10 | ✓ | ✓ | ✓ | ✓ | Kompilasi saja, **belum pasti** |
| xterm | 4.0.0 | 10 | ✓ | ✓ | ✓ | ✓ | Render diuji, **belum pasti** |
| flutter_local_notifications | 23.2.0 | 15 | ✓ | ✓ | ✓ | ✓ | **Belum pasti**, butuh compileSdk 37 |
| freezed, json_serializable | 4.0.3, 6.15.2 | Opsional | – | – | – | – | Resolusi saja |
| mocktail, intl | 1.0.5, 0.20.3 | Opsional | ✓ | ✓ | ✓ | ✓ | Resolusi saja |

A Android, W Windows, L Linux, M macOS. Tanda ✓ berasal dari metadata pub.dev.

### Tidak dipakai
| Paket | Alasan |
|---|---|
| flutter_web_auth_2 6.1.0 | Build Linux gagal, meminta `webkit2gtk-4.0` |
| flutter_appauth 13.3.0 | Tidak mendukung Windows dan Linux |
| sqlite3_flutter_libs, sqlcipher_flutter_libs | EOL |
| drift_flutter 0.3.1 | Tidak perlu. `openAppDatabase` membuka berkas sendiri agar bisa membuat salinan sebelum migrasi |
| google_fonts 9.0.0 | Font harus lokal |
| simple_icons 16.23.0 | Lisensi paket tidak terdeteksi pub.dev |

### Belum diputuskan
- `minio` 3.5.8 untuk fase 13: tidak punya publisher terverifikasi.
- `workmanager` 0.10.11 untuk fase 15: tidak mendukung Windows dan Linux.
- Kriptografi untuk backup terenkripsi. Backup awal hanya metadata nonrahasia.
- Pengelolaan jendela desktop untuk fase 18.

## Catatan konfigurasi
- Android memakai `FlutterFragmentActivity`, izin `USE_BIOMETRIC` dan tema AppCompat, sesuai [dokumentasi local_auth](https://pub.dev/packages/local_auth_android).
- `file_selector` tidak bisa menyimpan berkas di Android. `MainActivity.kt` memakai dialog sistem lewat `ACTION_CREATE_DOCUMENT`, tanpa izin penyimpanan.
- Build Windows membutuhkan komponen C++ ATL menurut [dokumentasi flutter_secure_storage](https://pub.dev/packages/flutter_secure_storage).
- `local_auth_windows` 2.0.2 masih memakai `/await`, yang ditolak MSVC 14.52 (Visual Studio 2026) dengan error STL1011. `windows/CMakeLists.txt` mendefinisikan `_SILENCE_EXPERIMENTAL_COROUTINE_DEPRECATION_WARNINGS` hanya untuk plugin itu. Hapus setelah plugin diperbarui.
- Izin jaringan belum lengkap: manifest utama Android belum punya `INTERNET` dan macOS belum punya `network.client`. Tambahkan bersama adapter live pertama.
- Build Linux default yang memakai `flutter_secure_storage_linux` membutuhkan `libsecret-1-dev`. Implementasi pilihan D06 tidak membutuhkannya.
- macOS punya entitlement baca tulis berkas pilihan pengguna untuk backup. Keychain dan entitlement jaringan belum diuji di host macOS.

## Font
Sumber: [npm `geist` 1.10.0](https://www.npmjs.com/package/geist), lisensi OFL-1.1. Integritas tarball cocok dengan registry:
`sha512-se//HRh8eqvCv5jtWppNgmtAegg9tDHEfLJJcd7uJTDD0PLNwD3HcLQISGXzksmKGEEqSOK2mAxU3foHLI1fjQ==`

| Berkas di `dist/fonts` | SHA-256 |
|---|---|
| geist-sans/Geist-Regular.ttf | `bcfc822b25d278866568521de92385dc99b40bd2c3e99db954683d54bf600e70` |
| geist-sans/Geist-Medium.ttf | `a611cc6c46d5d4276a0a48eaa74515770ef05370ed532110a3e555e1840fdc05` |
| geist-sans/Geist-SemiBold.ttf | `a79334bea16e53922ead1025dc56417df7a01870f07727189f85c57a7ecd8fd1` |
| geist-sans/Geist-Bold.ttf | `f911b9088a14bbc90214a8c0c69fed11320f6976fb9445a90029b2196879b2f8` |
| geist-mono/GeistMono-Regular.ttf | `73abdbd4a4ec5fbe687fe01a6dd4e6113d8586cf70fa8b1649c954241db5a880` |
| geist-mono/GeistMono-Medium.ttf | `dabddae108229b0e8e7602d27039bd86dd44ac051f920d76d71143399562e3b0` |
| geist-mono/GeistMono-SemiBold.ttf | `f061eca506048a12d272697e1f0d8e30a249d0b79a5f444ac542c8a69d4ca885` |
| geist-mono/GeistMono-Bold.ttf | `0381234671fc047617773f1f26e6543cf39bf87045dccd6a91c7782251305b1b` |

Berkas di atas dibundel di `apps/devdock/assets/fonts` sejak fase 02 bersama `OFL.txt`. Lisensinya juga tampil di halaman lisensi Flutter.

## Logo provider
Bentuknya dikonversi menjadi path vektor di `apps/devdock/lib/ui/widgets/provider_logos.dart`.

| Logo | Sumber | Catatan |
|---|---|---|
| GitHub | simple-icons 16.42.0, `icons/github.svg` | Halaman logo resmi menolak akses otomatis. Cocokkan dengan berkas resmi sebelum rilis |
| Vercel | simple-icons 16.42.0, `icons/vercel.svg` | Pedoman: [vercel.com/geist/brands](https://vercel.com/geist/brands) |
| Supabase | [Berkas resmi](https://supabase.com/brand-assets) `supabase-icon-green-transparent.svg` | Kedua gradasi mengikuti berkas resmi |
| Cloudflare | Ikon Lucide | Lihat D16 |
