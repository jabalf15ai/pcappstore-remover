# PC App Store Remover

‎🌐 [العربية](README.md) · [English](README.en.md) · [简体中文](README.zh-CN.md) · [Русский](README.ru.md) · [Français](README.fr.md) · [اردو](README.ur.md) · [Español](README.es.md) · [Português](README.pt.md) · [हिन्दी](README.hi.md) · [বাংলা](README.bn.md) · [Bahasa Indonesia](README.id.md) · [Filipino](README.fil.md) · [Türkçe](README.tr.md) · [Deutsch](README.de.md) · [فارسی](README.fa.md)

ابزاری دفاعی که «PC App Store» (FAST CORPORATION LTD) را شناسایی می‌کند و آن را از ویندوز حذف می‌کند.

**أنس اللهيبي (JABALF15) — مدینه منوره، عربستان سعودی**

## طرز استفاده

1. فایل `PCAppStore-Detector-Remover.ps1` را دانلود کنید.
2. **فقط شناسایی** — فقط می‌خواند، چیزی را تغییر نمی‌دهد:
   ```powershell
   powershell -ExecutionPolicy Bypass -File .\PCAppStore-Detector-Remover.ps1
   ```
3. **حذف** — PowerShell را به‌عنوان مدیر سیستم باز کنید (*Run as administrator*) و سپس:
   ```powershell
   powershell -ExecutionPolicy Bypass -File .\PCAppStore-Detector-Remover.ps1 -Remove
   ```
4. پس از حذف، ابزار دوباره بررسی می‌کند و هر چیزی را که باقی مانده باشد نشان می‌دهد.

`-ExecutionPolicy Bypass` فقط برای همین اجرا اعمال می‌شود و تنظیمات شما را تغییر نمی‌دهد.

ابزار پیام‌هایش را به انگلیسی نشان می‌دهد. کد خروج نتیجه را مشخص می‌کند:

| کد خروج | معنا |
|---|---|
| 0 | چیزی پیدا نشد، یا حذف تأیید شد |
| 1 | پیدا شد (حالت فقط شناسایی، چیزی تغییر نکرد) |
| 2 | `-Remove` به دسترسی مدیر سیستم نیاز دارد |
| 3 | پس از حذف هنوز چیزی باقی است |

## چه کار می‌کند

**شناسایی:** پوشهٔ نصب، سرویس `PcAppStoreSRV`، فرایندهای آن، فایل‌های آن (SHA-256 شناخته‌شده یا امضاشده توسط FAST CORPORATION LTD)، کلیدهای رجیستری، تنظیمات crash dump، ورودی‌های راه‌اندازی خودکار، میان‌برهای `PC App Store.lnk` و وظایف زمان‌بندی‌شده.

**حذف** (با `-Remove`، به این ترتیب):

1. متوقف و غیرفعال کردن سرویس، تا دیگر نتواند بخش‌های دیگر را دوباره اجرا کند.
2. بستن فرایندها، اول Watchdog (که بقیه را دوباره اجرا می‌کند).
3. حذف وظایف زمان‌بندی‌شده، ورودی‌های راه‌اندازی خودکار و میان‌برها.
4. حذف سرویس.
5. حذف پوشهٔ نصب.
6. حذف کلیدهای رجیستری.
7. بررسی دوباره و گزارش نتیجه.

- ابزار هرگز هیچ فایلی از خود برنامه را اجرا نمی‌کند، حتی `Uninstaller.exe` را که خودش با سرورهای سازنده ارتباط می‌گیرد.
- فرایندهایی با نام‌های رایج (مانند `AutoUpdater.exe`) فقط وقتی دست‌کاری می‌شوند که از پوشهٔ PC App Store اجرا شده باشند.
- `-AlsoUnblock` همراه با `-Remove` مسدودسازی‌های شبکه را هم که برای جدا نگه داشتن برنامه افزوده‌اید پاک می‌کند: قواعد مسدودسازی فایروال با نام PCAppStore و سطرهای فایل hosts برای دامنه‌های آن. نه چیز دیگری.

## YARA

```bash
yara PCAppStore.yar <file-or-folder>
```

## شاخص‌ها

- شمارهٔ سریال گواهی: `0EB3C78F7B29D03CD31F438240EAFF3B`
- سرویس: `PcAppStoreSRV`
- پوشه: `C:\Program Files (x86)\PCAppStore`

SHA-256، نسخهٔ `fa.2050g`:

```
F4CDB4EF0C27639AC456EB07CD3D13E7CD1BF8EC565AADB2AF38E8F15684E594  PCAppStore.exe
B208EB582DD283592E94799251D0A1C502987E1C1E7428B7F7A10B897438C094  PCAppStoreSRV.exe
348E7F15864E53642CA464CFC720090C7C9348E3D8A3D7C503E7DC13A054245F  AutoUpdater.exe
F8F31262C9BD2A88E856583B22216CC6294CF4BB04560C6297EA43CD1962CFF0  Watchdog.exe
CE91C1CEB3B78092F875DD4D4E053997DDABEC0A658BF6AD1DDB6D1BB1468E76  Uninstaller.exe
```

فهرست کامل، با منبع هر مورد: [`iocs/iocs.csv`](iocs/iocs.csv)

## راستی‌آزمایی

- اجرای زنده در حالت فقط شناسایی روی رایانهٔ آلوده: همهٔ مؤلفه‌ها پیدا شدند و چیزی تغییر نکرد — [`tests/live-detect-result.txt`](tests/live-detect-result.txt)
- حذف زنده روی همان رایانه، سپس اسکن دوباره در حالت فقط شناسایی: هیچ اثری پیدا نشد، کد خروج 0 — [`tests/live-remove-result.txt`](tests/live-remove-result.txt)
- قاعدهٔ YARA: 5 از 5 فایل واقعی شناسایی شد؛ 0 هشدار نادرست روی 517 فایل سالم.
- آزمون‌های سرتاسری: 48 از 48 موفق.

جزئیات کامل: [README.md](README.md)

## آنچه ادعا نمی‌کنیم

- فایل‌های `History` و `Login Data` درون پوشهٔ برنامه به مرورگر داخلی خود آن (WebView2) تعلق دارند. هیچ شاهدی نیست که این برنامه داده‌های مرورگر شما را بخواند.
- `AutoUpdater.exe` توابع دانلود، نوشتن فایل و اجرای فرایند را وارد (import) می‌کند. این قابلیتی در فایل است، نه رفتاری که مشاهده شده باشد.
- 3 دامنه از 9 دامنه فقط از گزارش‌های عمومی (OSINT) آمده‌اند: آن‌ها را نه در این فایل‌ها یافتیم و نه روی رایانهٔ آلوده.

## سلب مسئولیت

ابزار دفاعی، همان‌طور که هست و بدون هیچ ضمانتی ارائه می‌شود. کد را بازبینی کنید و اول حالت فقط شناسایی را اجرا کنید.

مجوز: MIT — [LICENSE](LICENSE)
