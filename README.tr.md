# PC App Store Remover

‎🌐 [العربية](README.md) · [English](README.en.md) · [简体中文](README.zh-CN.md) · [Русский](README.ru.md) · [Français](README.fr.md) · [اردو](README.ur.md) · [Español](README.es.md) · [Português](README.pt.md) · [हिन्दी](README.hi.md) · [বাংলা](README.bn.md) · [Bahasa Indonesia](README.id.md) · [Filipino](README.fil.md) · [Türkçe](README.tr.md) · [Deutsch](README.de.md) · [فارسی](README.fa.md)

“PC App Store” (FAST CORPORATION LTD) yazılımını tespit edip Windows'tan kaldıran savunma amaçlı bir araç.

**Anas Alluhaibi (JABALF15) — Medine-i Münevvere, Suudi Arabistan**

## Kullanım

1. `PCAppStore-Detector-Remover.ps1` dosyasını indirin.
2. **Yalnızca tespit** — yalnızca okur, hiçbir şeyi değiştirmez:
   ```powershell
   powershell -ExecutionPolicy Bypass -File .\PCAppStore-Detector-Remover.ps1
   ```
3. **Kaldırma** — PowerShell'i yönetici olarak açın (*Yönetici olarak çalıştır*), ardından:
   ```powershell
   powershell -ExecutionPolicy Bypass -File .\PCAppStore-Detector-Remover.ps1 -Remove
   ```
4. Kaldırmanın ardından araç yeniden tarar ve geride kalan her şeyi gösterir.

`-ExecutionPolicy Bypass` yalnızca bu çalıştırma için geçerlidir ve ayarlarınızı değiştirmez.

Araç iletilerini İngilizce gösterir. Sonucu çıkış kodu bildirir:

| Çıkış kodu | Anlamı |
|---|---|
| 0 | hiçbir şey bulunmadı ya da kaldırma doğrulandı |
| 1 | bulundu (yalnızca tespit modu, hiçbir şey değişmedi) |
| 2 | `-Remove` için yönetici yetkisi gerekir |
| 3 | kaldırmadan sonra hâlâ bir şey var |

## Ne yapar

**Tespit:** kurulum klasörü, `PcAppStoreSRV` hizmeti, işlemleri, dosyaları (bilinen SHA-256 ya da FAST CORPORATION LTD imzalı), kayıt defteri anahtarları, çökme dökümü ayarları, başlangıç girdileri, `PC App Store.lnk` kısayolları ve zamanlanmış görevler.

**Kaldırma** (`-Remove` ile, şu sırayla):

1. Hizmeti durdurmak ve devre dışı bırakmak; böylece diğer parçaları yeniden başlatamaz.
2. İşlemleri sonlandırmak, önce Watchdog (diğerlerini o yeniden başlatır).
3. Zamanlanmış görevleri, başlangıç girdilerini ve kısayolları kaldırmak.
4. Hizmeti silmek.
5. Kurulum klasörünü silmek.
6. Kayıt defteri anahtarlarını silmek.
7. Yeniden tarayıp sonucu bildirmek.

- Araç, programın kendi dosyalarından hiçbirini asla çalıştırmaz; üreticinin sunucularına kendisi bağlanan `Uninstaller.exe`'yi bile.
- Yaygın adlara sahip işlemlere (örneğin `AutoUpdater.exe`) yalnızca bir PC App Store klasöründen çalışıyorlarsa dokunulur.
- `-AlsoUnblock`, `-Remove` ile birlikte, programı yalıtmak için eklediğiniz ağ engellerini de siler: adında PCAppStore geçen güvenlik duvarı engelleme kuralları ve alan adları için hosts dosyasındaki satırlar. Başka hiçbir şey.

## YARA

```bash
yara PCAppStore.yar <file-or-folder>
```

## Göstergeler

- Sertifika seri numarası: `0EB3C78F7B29D03CD31F438240EAFF3B`
- Hizmet: `PcAppStoreSRV`
- Klasör: `C:\Program Files (x86)\PCAppStore`

SHA-256, `fa.2050g` sürümü:

```
F4CDB4EF0C27639AC456EB07CD3D13E7CD1BF8EC565AADB2AF38E8F15684E594  PCAppStore.exe
B208EB582DD283592E94799251D0A1C502987E1C1E7428B7F7A10B897438C094  PCAppStoreSRV.exe
348E7F15864E53642CA464CFC720090C7C9348E3D8A3D7C503E7DC13A054245F  AutoUpdater.exe
F8F31262C9BD2A88E856583B22216CC6294CF4BB04560C6297EA43CD1962CFF0  Watchdog.exe
CE91C1CEB3B78092F875DD4D4E053997DDABEC0A658BF6AD1DDB6D1BB1468E76  Uninstaller.exe
```

Her öğenin kaynağıyla birlikte tam liste: [`iocs/iocs.csv`](iocs/iocs.csv)

## Doğrulama

- Enfekte bir bilgisayarda yalnızca tespit modunda canlı çalıştırma: tüm bileşenler bulundu, hiçbir şey değişmedi — [`tests/live-detect-result.txt`](tests/live-detect-result.txt)
- Aynı bilgisayarda canlı kaldırma, ardından yalnızca tespit modunda yeniden tarama: hiçbir iz bulunmadı, çıkış kodu 0 — [`tests/live-remove-result.txt`](tests/live-remove-result.txt)
- YARA kuralı: 5 gerçek dosyanın 5'ini yakaladı; 517 temiz dosyada 0 yanlış alarm.
- Uçtan uca testler: 48 testin 48'i başarılı.

Tüm ayrıntılar: [README.md](README.md)

## İddia etmediklerimiz

- Program klasöründeki `History` ve `Login Data` dosyaları programın kendi gömülü tarayıcısına (WebView2) aittir. Tarayıcınızın verilerini okuduğuna dair hiçbir kanıt yoktur.
- `AutoUpdater.exe`, indirme, dosya yazma ve işlem başlatma işlevlerini içe aktarır. Bu, dosyadaki bir yetenektir; gözlemlenmiş bir davranış değildir.
- 9 alan adından 3'ü yalnızca kamuya açık raporlardan (OSINT) gelir: bunları ne bu dosyalarda ne de enfekte bilgisayarda bulduk.

## Sorumluluk reddi

Savunma amaçlı araç; olduğu gibi, hiçbir garanti olmadan sunulur. Kodu inceleyin ve önce yalnızca tespit modunu çalıştırın.

Lisans: MIT — [LICENSE](LICENSE)
