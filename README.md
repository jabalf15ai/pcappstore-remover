# PC App Store Remover

‎🌐 [العربية](README.md) · [English](README.en.md) · [简体中文](README.zh-CN.md) · [Русский](README.ru.md) · [Français](README.fr.md) · [اردو](README.ur.md) · [Español](README.es.md) · [Português](README.pt.md) · [हिन्दी](README.hi.md) · [বাংলা](README.bn.md) · [Bahasa Indonesia](README.id.md) · [Filipino](README.fil.md) · [Türkçe](README.tr.md) · [Deutsch](README.de.md) · [فارسی](README.fa.md)

أداة دفاعية تكشف برنامج «PC App Store» (FAST CORPORATION LTD) وتزيله من ويندوز.
A defensive tool that detects and removes "PC App Store" (FAST CORPORATION LTD) from Windows.

**أنس اللهيبي (JABALF15) — المدينة المنورة، المملكة العربية السعودية**
Anas Alluhaibi (JABALF15) — Al-Madinah Al-Munawwarah, Saudi Arabia

---

## التشغيل · Usage

1. نزّل الملف `PCAppStore-Detector-Remover.ps1` · Download `PCAppStore-Detector-Remover.ps1`.
2. **كشف فقط** — يقرأ ولا يغيّر شيئًا · **Detect only** — reads, changes nothing:
   ```powershell
   powershell -ExecutionPolicy Bypass -File .\PCAppStore-Detector-Remover.ps1
   ```
3. **إزالة** — افتح PowerShell كمسؤول (Run as administrator) ثم · **Remove** — open PowerShell as Administrator, then:
   ```powershell
   powershell -ExecutionPolicy Bypass -File .\PCAppStore-Detector-Remover.ps1 -Remove
   ```
4. بعد الإزالة تفحص الأداة الجهاز مرة ثانية وتطبع ما تبقّى إن وُجد.
   After removing, the tool scans again and prints anything that is left.

`-ExecutionPolicy Bypass` يخص هذا التشغيل فقط ولا يغيّر إعدادات جهازك.
`-ExecutionPolicy Bypass` applies to this run only and does not change your settings.

| Exit code | المعنى | Meaning |
|---|---|---|
| 0 | لا شيء، أو الإزالة مؤكَّدة | nothing found, or removal verified |
| 1 | وُجد (وضع الكشف، لم يتغيّر شيء) | found (detect-only, nothing changed) |
| 2 | الإزالة تحتاج صلاحية مسؤول | `-Remove` needs Administrator |
| 3 | بقي شيء بعد الإزالة | something is still present |

## ماذا تفعل · What it does

**الكشف · Detect:** install folder, the `PcAppStoreSRV` service, its processes, its files (known SHA-256 or signed by FAST CORPORATION LTD), registry keys, crash-dump settings, startup entries, `PC App Store.lnk` shortcuts, scheduled tasks.

**الإزالة · Remove** (with `-Remove`, in this order):

1. Stop and disable the service, so it cannot start the other parts again.
2. End the processes, Watchdog first (it restarts the others).
3. Remove scheduled tasks, startup entries and shortcuts.
4. Delete the service.
5. Delete the install folder.
6. Delete the registry keys.
7. Scan again and report the result.

- لا تشغّل الأداة أي ملف تابع للبرنامج، ولا حتى برنامج إزالته؛ `Uninstaller.exe` نفسه يتصل بخوادم الشركة.
  It never runs any of the program's own files, not even `Uninstaller.exe`, which itself contacts the vendor's servers.
- العمليات ذات الأسماء الشائعة (مثل `AutoUpdater.exe`) لا تُمس إلا إن كانت من مجلد PC App Store.
  Processes with common names (such as `AutoUpdater.exe`) are touched only when they run from a PC App Store folder.
- `-AlsoUnblock` مع `-Remove`: يحذف حظر الشبكة الذي أضفته سابقًا لعزل البرنامج فقط — قواعد جدار الحماية التي تحمل اسم PCAppStore، وأسطر ملف hosts لنطاقاته.
  `-AlsoUnblock` with `-Remove`: also deletes the network blocks you added to contain the program — firewall block rules named PCAppStore and hosts lines for its domains. Nothing else.

## YARA

```bash
yara PCAppStore.yar <file-or-folder>
```

## المؤشّرات · Indicators

| Type | Value |
|---|---|
| Publisher | `FAST CORPORATION LTD` |
| Certificate serial | `0EB3C78F7B29D03CD31F438240EAFF3B` |
| Certificate SHA-1 | `1FBD587E1B3E810A5452864693271832E7910A8D` |
| Issuer | DigiCert Trusted G4 Code Signing RSA4096 SHA384 2021 CA1 |
| Service | `PcAppStoreSRV` |
| Folder | `C:\Program Files (x86)\PCAppStore` |
| Registry | `HKCU\Software\PCAppStore` · `HKLM\SOFTWARE\WOW6432Node\PCAppStore` · `HKLM\SOFTWARE\Classes\PcAppStore` · `HKLM\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\PCAppStore` |
| Shortcut | `PC App Store.lnk` — Start Menu (user and all users), Desktop |
| Named objects | `Global\PcAppSharedMemory`, `Local\PCAppStoreWatchdog` |
| Telemetry | `https://d74queuslupub.cloudfront.net/p.gif?guid=...` (the files read the Windows MachineGuid) |

SHA-256, build `fa.2050g`:

```
F4CDB4EF0C27639AC456EB07CD3D13E7CD1BF8EC565AADB2AF38E8F15684E594  PCAppStore.exe
B208EB582DD283592E94799251D0A1C502987E1C1E7428B7F7A10B897438C094  PCAppStoreSRV.exe
348E7F15864E53642CA464CFC720090C7C9348E3D8A3D7C503E7DC13A054245F  AutoUpdater.exe
F8F31262C9BD2A88E856583B22216CC6294CF4BB04560C6297EA43CD1962CFF0  Watchdog.exe
CE91C1CEB3B78092F875DD4D4E053997DDABEC0A658BF6AD1DDB6D1BB1468E76  Uninstaller.exe
```

Full list, with the source of every item: [`iocs/iocs.csv`](iocs/iocs.csv). "live test" there means the run in [`tests/live-detect-result.txt`](tests/live-detect-result.txt); "live capture" means the records of the program's own embedded browser (WebView2) on the same computer, which list the servers it connected to.

## التحقّق · Verification

| Check | Result |
|---|---|
| Live detect-only run on an infected computer (Windows 10.0.26300, Windows PowerShell 5.1, standard user) | Found every component: folder, service, 3 processes, 5 files, 4 registry keys, 3 shortcuts. Exit code 1. Before/after snapshot unchanged. [`tests/live-detect-result.txt`](tests/live-detect-result.txt) (computer and user names masked) |
| Live `-Remove` run on the same computer | Its own output was not kept. A detect-only re-scan afterwards found no trace (exit code 0), and a check by name found none of the 10 known locations: service, install folder, 5 registry keys, 3 shortcuts. The 5 program files, archived before the removal, match their known hashes. [`tests/live-remove-result.txt`](tests/live-remove-result.txt) (computer and user names masked) |
| YARA rule on the 5 real files | 5/5 matched |
| YARA rule on 517 clean PE files | 0 false positives |
| YARA rule with a changed certificate serial (re-signed build) | 5/5 matched |
| Script syntax (PowerShell 7.4.6 parser) | 0 errors, no PowerShell-7-only syntax |
| Windows PowerShell 5.1 compatibility (PSScriptAnalyzer 1.25.0, Windows 10 Pro profile) | 0 findings |
| End-to-end run — [`tests/simulate.ps1`](tests/simulate.ps1) | 48/48 checks passed |

`tests/simulate.ps1` runs the real script, unchanged, on a simulated computer built from the infected one: the install folder with the real program files, the service, and three running processes. Its `live` scenarios add exactly what the live run found (the registry keys under WOW6432Node and the three shortcuts); on that copy the tool prints the same 24 lines as on the real computer, and `-Remove` then removes everything and the re-scan finds nothing. Other scenarios add the registry keys and shortcuts documented by Trend Micro, and check that look-alike items are left alone (another vendor's `AutoUpdater.exe`, unrelated crash-dump key, startup entry, shortcut, task, firewall rules and hosts lines), that `-Remove` keeps the containment firewall rules unless `-AlsoUnblock` is given, and that a service which refuses to stop is reported as still present (exit code 3) instead of a false success.

File integrity: [`SHA256SUMS`](SHA256SUMS). On Windows: `Get-FileHash .\PCAppStore-Detector-Remover.ps1`.

## ما لا نَدّعيه · What we do not claim

- ملفات `History` و`Login Data` داخل مجلد البرنامج (`UserData\<user>\EBWebView`) تخص متصفّحه المدمج (WebView2)، ولا دليل على أنه يقرأ بيانات متصفّحك.
  The `History` and `Login Data` files inside the program's folder (`UserData\<user>\EBWebView`) belong to its own embedded browser (WebView2). There is no evidence it reads your browser's data.
- `AutoUpdater.exe` يحتوي دوال تنزيل وكتابة ملفات وتشغيل برامج — هذه قدرة في الملف، لا سلوك رُصد.
  `AutoUpdater.exe` imports download, file-write and process-launch functions. That is a capability in the file, not observed behaviour.
- 3 من النطاقات التسعة مصدرها تقارير عامة (OSINT) فقط، فلم نجدها في هذه الملفات ولا على الجهاز المصاب، وهي معلَّمة في `iocs/iocs.csv`.
  3 of the 9 domains come only from public reports (OSINT): we did not find them in these files or on the infected computer. They are marked in `iocs/iocs.csv`.

## المصادر · Sources

- Trend Micro — [PUA.Win64.PCAppStore.C](https://www.trendmicro.com/vinfo/us/threat-encyclopedia/malware/PUA.Win64.PCAppStore.C): classification (potentially unwanted application), registry keys, shortcuts.
- Advisory and evidence: <https://gist.github.com/luhaam0b-rgb/a52f4e52439584a0c31a32c36c93b814>

## تنويه · Disclaimer

أداة دفاعية تُقدَّم كما هي، بلا ضمان. راجع الكود، وشغّل الكشف أولًا.
Defensive tool, provided as is, without warranty. Review the code and run detect-only first.

## الترخيص · License

MIT — see [LICENSE](LICENSE).
