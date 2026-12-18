# PC App Store Remover

‎🌐 [العربية](README.md) · [English](README.en.md) · [简体中文](README.zh-CN.md) · [Русский](README.ru.md) · [Français](README.fr.md) · [اردو](README.ur.md) · [Español](README.es.md) · [Português](README.pt.md) · [हिन्दी](README.hi.md) · [বাংলা](README.bn.md) · [Bahasa Indonesia](README.id.md) · [Filipino](README.fil.md) · [Türkçe](README.tr.md) · [Deutsch](README.de.md) · [فارسی](README.fa.md)

Alat defensif yang mendeteksi “PC App Store” (FAST CORPORATION LTD) dan menghapusnya dari Windows.

**Anas Alluhaibi (JABALF15) — Madinah Al-Munawwarah, Arab Saudi**

## Cara pakai

1. Unduh `PCAppStore-Detector-Remover.ps1`.
2. **Hanya deteksi** — hanya membaca, tidak mengubah apa pun:
   ```powershell
   powershell -ExecutionPolicy Bypass -File .\PCAppStore-Detector-Remover.ps1
   ```
3. **Hapus** — buka PowerShell sebagai Administrator (*Run as administrator*), lalu:
   ```powershell
   powershell -ExecutionPolicy Bypass -File .\PCAppStore-Detector-Remover.ps1 -Remove
   ```
4. Setelah penghapusan, alat memeriksa ulang dan menampilkan apa pun yang tersisa.

`-ExecutionPolicy Bypass` hanya berlaku untuk eksekusi ini dan tidak mengubah pengaturan Anda.

Alat ini menampilkan pesannya dalam bahasa Inggris. Kode keluar menunjukkan hasilnya:

| Kode keluar | Arti |
|---|---|
| 0 | tidak ditemukan apa pun, atau penghapusan terverifikasi |
| 1 | ditemukan (mode hanya deteksi, tidak ada yang diubah) |
| 2 | `-Remove` memerlukan hak Administrator |
| 3 | masih ada yang tersisa setelah penghapusan |

## Apa yang dilakukannya

**Deteksi:** folder instalasi, layanan `PcAppStoreSRV`, prosesnya, berkasnya (SHA-256 yang dikenal atau ditandatangani oleh FAST CORPORATION LTD), kunci registri, pengaturan crash dump, entri startup, pintasan `PC App Store.lnk`, dan tugas terjadwal.

**Penghapusan** (dengan `-Remove`, dengan urutan ini):

1. Menghentikan dan menonaktifkan layanan, agar tidak bisa menjalankan bagian lain lagi.
2. Mengakhiri proses, Watchdog lebih dulu (karena ia menjalankan ulang yang lain).
3. Menghapus tugas terjadwal, entri startup, dan pintasan.
4. Menghapus layanan.
5. Menghapus folder instalasi.
6. Menghapus kunci registri.
7. Memeriksa ulang dan melaporkan hasilnya.

- Alat ini tidak pernah menjalankan berkas apa pun milik program itu, bahkan `Uninstaller.exe` sekalipun, yang dengan sendirinya menghubungi server vendor.
- Proses dengan nama umum (seperti `AutoUpdater.exe`) hanya disentuh jika berjalan dari folder PC App Store.
- `-AlsoUnblock` bersama `-Remove` juga menghapus blokir jaringan yang Anda tambahkan untuk mengisolasi program: aturan blokir firewall bernama PCAppStore dan baris berkas hosts untuk domainnya. Tidak ada yang lain.

## YARA

```bash
yara PCAppStore.yar <file-or-folder>
```

## Indikator

- Nomor seri sertifikat: `0EB3C78F7B29D03CD31F438240EAFF3B`
- Layanan: `PcAppStoreSRV`
- Folder: `C:\Program Files (x86)\PCAppStore`

SHA-256, build `fa.2050g`:

```
F4CDB4EF0C27639AC456EB07CD3D13E7CD1BF8EC565AADB2AF38E8F15684E594  PCAppStore.exe
B208EB582DD283592E94799251D0A1C502987E1C1E7428B7F7A10B897438C094  PCAppStoreSRV.exe
348E7F15864E53642CA464CFC720090C7C9348E3D8A3D7C503E7DC13A054245F  AutoUpdater.exe
F8F31262C9BD2A88E856583B22216CC6294CF4BB04560C6297EA43CD1962CFF0  Watchdog.exe
CE91C1CEB3B78092F875DD4D4E053997DDABEC0A658BF6AD1DDB6D1BB1468E76  Uninstaller.exe
```

Daftar lengkap, dengan sumber setiap item: [`iocs/iocs.csv`](iocs/iocs.csv)

## Verifikasi

- Uji langsung mode hanya deteksi pada komputer terinfeksi: semua komponen ditemukan, tidak ada yang diubah — [`tests/live-detect-result.txt`](tests/live-detect-result.txt)
- Penghapusan langsung pada komputer yang sama, lalu pemindaian ulang dalam mode hanya deteksi: tidak ada jejak, kode keluar 0 — [`tests/live-remove-result.txt`](tests/live-remove-result.txt)
- Aturan YARA: 5 dari 5 berkas asli dikenali; 0 alarm palsu pada 517 berkas bersih.
- Uji menyeluruh: 48 dari 48 lulus.

Detail lengkap: [README.md](README.md)

## Yang tidak kami klaim

- Berkas `History` dan `Login Data` di dalam folder program adalah milik peramban bawaannya sendiri (WebView2). Tidak ada bukti bahwa program ini membaca data peramban Anda.
- `AutoUpdater.exe` mengimpor fungsi untuk mengunduh, menulis berkas, dan menjalankan proses. Itu kemampuan yang ada di berkas, bukan perilaku yang teramati.
- 3 dari 9 domain hanya berasal dari laporan publik (OSINT): kami tidak menemukannya di berkas-berkas ini maupun di komputer yang terinfeksi.

## Penafian

Alat defensif, disediakan apa adanya, tanpa jaminan. Tinjau kodenya dan jalankan mode hanya deteksi terlebih dahulu.

Lisensi: MIT — [LICENSE](LICENSE)
