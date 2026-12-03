# Mustaqbal Browser

Browser ujian berbasis kunci layar (lockdown) untuk Murid PKBM Mustaqbal Vocational School di laptop Windows 10/11
(64-bit). Aplikasi ini dibuat dari source code **Safe Exam Browser for Windows** versi 3.10.3 (ETH Zürich), yang
dirilis dengan lisensi [Mozilla Public License 2.0](LICENSE.txt).

## Asal kode dan lisensi

- Upstream: [SafeExamBrowser/seb-win-refactoring](https://github.com/SafeExamBrowser/seb-win-refactoring), tag
  `v3.10.3` (commit `ebe28a2`). Seluruh riwayat commit upstream disimpan di repositori ini.
- Semua perubahan PKBM Mustaqbal ada di commit setelah `v3.10.3`. Daftar lengkap file yang diubah:
  `git diff v3.10.3..main --stat`.
- Lisensi tetap MPL 2.0. Header lisensi di setiap file sumber tidak diubah. Source code untuk setiap build yang
  dibagikan ke Murid tersedia di repositori ini.
- Mustaqbal Browser bukan produk resmi ETH Zürich dan tidak didukung oleh tim Safe Exam Browser.

## Perubahan terhadap upstream

- Build dijalankan di GitHub Actions (`.github/workflows/build.yml`): Release x64, unit test upstream, MSI, dan setup
  bundle. Workflow CodeQL dan pemeliharaan issue milik upstream dihapus.
- Penandatanganan kode (code signing) dengan sertifikat ETH Zürich dicabut. Signing hanya berjalan bila thumbprint
  sertifikat diberikan lewat `/p:SigningCertThumbprint=...`.
- Setup bundle hanya berisi MSI x64 (laptop Murid 64-bit).

## Build

Lihat `.github/workflows/build.yml`. Kebutuhan: Visual Studio 2022 (workload .NET desktop, .NET Framework 4.8
targeting pack), WiX Toolset 3.14.1, dan NuGet.

## Catatan keamanan

Installer dan aplikasi belum ditandatangani secara digital. Windows SmartScreen akan menampilkan peringatan, dan
Smart App Control (bila aktif) akan memblokir aplikasi sepenuhnya.
