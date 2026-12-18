# PC App Store Remover

‎🌐 [العربية](README.md) · [English](README.en.md) · [简体中文](README.zh-CN.md) · [Русский](README.ru.md) · [Français](README.fr.md) · [اردو](README.ur.md) · [Español](README.es.md) · [Português](README.pt.md) · [हिन्दी](README.hi.md) · [বাংলা](README.bn.md) · [Bahasa Indonesia](README.id.md) · [Filipino](README.fil.md) · [Türkçe](README.tr.md) · [Deutsch](README.de.md) · [فارسی](README.fa.md)

ایک دفاعی ٹول جو «PC App Store» (FAST CORPORATION LTD) کا پتا لگاتا ہے اور اسے ونڈوز سے ہٹاتا ہے۔

**أنس اللهيبي (JABALF15) — مدینہ منورہ، سعودی عرب**

## استعمال

1. `PCAppStore-Detector-Remover.ps1` ڈاؤن لوڈ کریں۔
2. **صرف جانچ** — صرف پڑھتا ہے، کچھ نہیں بدلتا:
   ```powershell
   powershell -ExecutionPolicy Bypass -File .\PCAppStore-Detector-Remover.ps1
   ```
3. **ہٹانا** — PowerShell کو ایڈمنسٹریٹر کے طور پر کھولیں (*Run as administrator*)، پھر:
   ```powershell
   powershell -ExecutionPolicy Bypass -File .\PCAppStore-Detector-Remover.ps1 -Remove
   ```
4. ہٹانے کے بعد ٹول دوبارہ جانچ کرتا ہے اور جو کچھ باقی رہ جائے وہ دکھاتا ہے۔

`-ExecutionPolicy Bypass` صرف اسی بار چلانے پر لاگو ہوتا ہے اور آپ کی سیٹنگز نہیں بدلتا۔

ٹول اپنے پیغامات انگریزی میں دکھاتا ہے۔ ایگزٹ کوڈ نتیجہ بتاتا ہے:

| ایگزٹ کوڈ | مطلب |
|---|---|
| 0 | کچھ نہیں ملا، یا ہٹانے کی تصدیق ہو گئی |
| 1 | مل گیا (صرف جانچ کا موڈ، کچھ نہیں بدلا) |
| 2 | `-Remove` کے لیے ایڈمنسٹریٹر درکار ہے |
| 3 | ہٹانے کے بعد بھی کچھ باقی ہے |

## یہ کیا کرتا ہے

**جانچ:** انسٹال فولڈر، `PcAppStoreSRV` سروس، اس کے پروسیس، اس کی فائلیں (معلوم SHA-256 یا FAST CORPORATION LTD کے دستخط والی)، رجسٹری کیز، کریش ڈمپ سیٹنگز، اسٹارٹ اپ اندراجات، `PC App Store.lnk` شارٹ کٹ اور شیڈول شدہ ٹاسک۔

**ہٹانا** (`-Remove` کے ساتھ، اس ترتیب سے):

1. سروس کو روکنا اور غیر فعال کرنا، تاکہ وہ باقی حصوں کو دوبارہ شروع نہ کر سکے۔
2. پروسیس بند کرنا، پہلے Watchdog (یہ باقیوں کو دوبارہ شروع کرتا ہے)۔
3. شیڈول شدہ ٹاسک، اسٹارٹ اپ اندراجات اور شارٹ کٹ ہٹانا۔
4. سروس حذف کرنا۔
5. انسٹال فولڈر حذف کرنا۔
6. رجسٹری کیز حذف کرنا۔
7. دوبارہ جانچ کر نتیجہ بتانا۔

- یہ پروگرام کی اپنی کوئی فائل کبھی نہیں چلاتا، حتیٰ کہ `Uninstaller.exe` بھی نہیں، جو خود کمپنی کے سرورز سے رابطہ کرتی ہے۔
- عام ناموں والے پروسیس (جیسے `AutoUpdater.exe`) کو صرف تب چھیڑا جاتا ہے جب وہ PC App Store کے فولڈر سے چل رہے ہوں۔
- `-Remove` کے ساتھ `-AlsoUnblock` وہ نیٹ ورک پابندیاں بھی ہٹا دیتا ہے جو آپ نے پروگرام کو الگ رکھنے کے لیے لگائی تھیں: PCAppStore نام والے فائر وال کے بلاک رولز، اور اس کے ڈومینز کے لیے hosts فائل کی لائنیں۔ اس کے علاوہ کچھ نہیں۔

## YARA

```bash
yara PCAppStore.yar <file-or-folder>
```

## نشانات

- سرٹیفکیٹ سیریل: `0EB3C78F7B29D03CD31F438240EAFF3B`
- سروس: `PcAppStoreSRV`
- فولڈر: `C:\Program Files (x86)\PCAppStore`

SHA-256، بلڈ `fa.2050g`:

```
F4CDB4EF0C27639AC456EB07CD3D13E7CD1BF8EC565AADB2AF38E8F15684E594  PCAppStore.exe
B208EB582DD283592E94799251D0A1C502987E1C1E7428B7F7A10B897438C094  PCAppStoreSRV.exe
348E7F15864E53642CA464CFC720090C7C9348E3D8A3D7C503E7DC13A054245F  AutoUpdater.exe
F8F31262C9BD2A88E856583B22216CC6294CF4BB04560C6297EA43CD1962CFF0  Watchdog.exe
CE91C1CEB3B78092F875DD4D4E053997DDABEC0A658BF6AD1DDB6D1BB1468E76  Uninstaller.exe
```

ہر آئٹم کے ماخذ کے ساتھ مکمل فہرست: [`iocs/iocs.csv`](iocs/iocs.csv)

## تصدیق

- متاثرہ کمپیوٹر پر صرف جانچ کا براہِ راست رن: تمام اجزا ملے، کچھ نہیں بدلا — [`tests/live-detect-result.txt`](tests/live-detect-result.txt)
- اسی کمپیوٹر پر براہِ راست ہٹانا، پھر صرف جانچ کے لیے دوبارہ اسکین: کوئی نشان نہیں ملا، ایگزٹ کوڈ 0 — [`tests/live-remove-result.txt`](tests/live-remove-result.txt)
- YARA رول: 5 میں سے 5 حقیقی فائلیں پکڑی گئیں؛ 517 صاف فائلوں پر 0 غلط الارم۔
- مکمل (end-to-end) ٹیسٹ: 48 میں سے 48 کامیاب۔

مکمل تفصیل: [README.md](README.md)

## ہم کیا دعویٰ نہیں کرتے

- پروگرام کے فولڈر میں موجود `History` اور `Login Data` فائلیں اس کے اپنے اندرونی براؤزر (WebView2) کی ہیں۔ اس بات کا کوئی ثبوت نہیں کہ یہ آپ کے براؤزر کا ڈیٹا پڑھتا ہے۔
- `AutoUpdater.exe` ڈاؤن لوڈ، فائل لکھنے اور پروسیس چلانے کے فنکشن درآمد (import) کرتا ہے۔ یہ فائل میں موجود صلاحیت ہے، مشاہدہ کیا گیا رویہ نہیں۔
- 9 میں سے 3 ڈومینز صرف عوامی رپورٹس (OSINT) سے لیے گئے ہیں: ہمیں یہ نہ ان فائلوں میں ملے، نہ متاثرہ کمپیوٹر پر۔

## دستبرداری

دفاعی ٹول، جیسا ہے ویسا، بغیر کسی ضمانت کے فراہم کیا جاتا ہے۔ کوڈ کا جائزہ لیں اور پہلے صرف جانچ والا موڈ چلائیں۔

لائسنس: MIT — [LICENSE](LICENSE)
