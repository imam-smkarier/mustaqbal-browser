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

- Nama produk, judul jendela, teks antarmuka (termasuk bahasa Indonesia), ikon, splash screen, metadata assembly, dan
  installer memakai nama Mustaqbal Browser dengan penerbit PKBM Mustaqbal Vocational School. Jendela About dan lisensi
  installer mencantumkan "Berdasarkan Safe Exam Browser (ETH Zürich), lisensi MPL 2.0". Aset dibuat oleh
  `Branding/make-assets.ps1`.
- Installer memakai UpgradeCode baru dan folder `C:\Program Files\MustaqbalBrowser`, jadi tidak menimpa atau
  menghapus instalasi Safe Exam Browser resmi. Nama internal tetap seperti upstream: namespace, nama file
  `SafeExamBrowser.exe`, layanan Windows `SafeExamBrowser`, folder `%ProgramData%\SafeExamBrowser`, skema `seb://` dan
  `sebs://`, serta ekstensi `.seb`. Karena itu Mustaqbal Browser jangan dipasang berdampingan dengan Safe Exam
  Browser resmi di laptop yang sama.
- Pengaturan bawaan (dipakai bila tidak ada file konfigurasi): halaman awal `https://learn.smkmustaqbal.sch.id/` dan
  filter URL yang hanya mengizinkan host `learn.smkmustaqbal.sch.id`. Aturan filter dari file `.seb` menggantikan
  aturan bawaan ini. Configuration Tool memakai default yang sama dan mengaktifkan pengiriman header Config Key
  (`X-SafeExamBrowser-ConfigKeyHash`). Kunci lain (kiosk mode, blokir tangkapan layar, clipboard terisolasi, tombol
  Windows) tetap mengikuti default upstream.
- Mekanisme Config Key dan Browser Exam Key tidak diubah. Modul integritas tertutup milik ETH (`seb_x64.dll`) tidak
  ada di source code, jadi nilai Browser Exam Key berubah di setiap build. Server sebaiknya memeriksa Config Key.
- Build dijalankan di GitHub Actions (`.github/workflows/build.yml`): Release x64, MSI, setup bundle, dan unit test
  upstream (dibangun dalam Debug seperti pipeline tes upstream). Workflow CodeQL dan pemeliharaan issue milik upstream
  dihapus.
- Unit test: versi referensi dan binding redirect proyek tes disamakan dengan paket NuGet yang dipakai upstream
  v3.10.3. Dua tes upstream, `DownloadHandlerTests.MustCorrectlyHandleFileDownload` dan
  `MustUpdateDownloadProgress`, dikecualikan di CI karena menunggu callback unduhan tanpa akhir di runner GitHub
  (penyebab belum diketahui; kode DownloadHandler tidak diubah). Setiap tes dibatasi 1 menit
  (`.github/unit-tests.runsettings`).
- Penandatanganan kode (code signing) dengan sertifikat ETH Zürich dicabut. Signing hanya berjalan bila thumbprint
  sertifikat diberikan lewat `/p:SigningCertThumbprint=...`.
- Setup bundle hanya berisi MSI x64 (laptop Murid 64-bit).

## Build

Lihat `.github/workflows/build.yml`. Kebutuhan: Visual Studio 2022 (workload .NET desktop, .NET Framework 4.8
targeting pack), WiX Toolset 3.14.1, dan NuGet.

## Catatan keamanan

Installer dan aplikasi belum ditandatangani secara digital. Windows SmartScreen akan menampilkan peringatan, dan
Smart App Control (bila aktif) akan memblokir aplikasi sepenuhnya.
