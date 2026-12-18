# PC App Store Remover

‎🌐 [العربية](README.md) · [English](README.en.md) · [简体中文](README.zh-CN.md) · [Русский](README.ru.md) · [Français](README.fr.md) · [اردو](README.ur.md) · [Español](README.es.md) · [Português](README.pt.md) · [हिन्दी](README.hi.md) · [বাংলা](README.bn.md) · [Bahasa Indonesia](README.id.md) · [Filipino](README.fil.md) · [Türkçe](README.tr.md) · [Deutsch](README.de.md) · [فارسی](README.fa.md)

A defensive tool that detects “PC App Store” (FAST CORPORATION LTD) and removes it from Windows.

**Anas Alluhaibi (JABALF15) — Al-Madinah Al-Munawwarah, Saudi Arabia**

## Usage

1. Download `PCAppStore-Detector-Remover.ps1`.
2. **Detect only** — reads, changes nothing:
   ```powershell
   powershell -ExecutionPolicy Bypass -File .\PCAppStore-Detector-Remover.ps1
   ```
3. **Remove** — open PowerShell as Administrator (*Run as administrator*), then:
   ```powershell
   powershell -ExecutionPolicy Bypass -File .\PCAppStore-Detector-Remover.ps1 -Remove
   ```
4. After removing, the tool scans again and prints anything that is left.

`-ExecutionPolicy Bypass` applies to this run only and does not change your settings.

The tool prints its messages in English. The exit code tells you the result:

| Exit code | Meaning |
|---|---|
| 0 | nothing found, or removal verified |
| 1 | found (detect-only mode, nothing changed) |
| 2 | `-Remove` needs Administrator |
| 3 | something is still present after removal |

## What it does

**Detect:** the install folder, the `PcAppStoreSRV` service, its processes, its files (known SHA-256 or signed by FAST CORPORATION LTD), registry keys, crash-dump settings, startup entries, `PC App Store.lnk` shortcuts and scheduled tasks.

**Remove** (with `-Remove`, in this order):

1. Stop and disable the service, so it cannot start the other parts again.
2. End the processes, Watchdog first (it restarts the others).
3. Remove scheduled tasks, startup entries and shortcuts.
4. Delete the service.
5. Delete the install folder.
6. Delete the registry keys.
7. Scan again and report the result.

- It never runs any of the program's own files, not even `Uninstaller.exe`, which itself contacts the vendor's servers.
- Processes with common names (such as `AutoUpdater.exe`) are touched only when they run from a PC App Store folder.
- `-AlsoUnblock` with `-Remove` also deletes the network blocks you added to contain the program: firewall block rules named PCAppStore and hosts-file lines for its domains. Nothing else.

## YARA

```bash
yara PCAppStore.yar <file-or-folder>
```

## Indicators

- Certificate serial: `0EB3C78F7B29D03CD31F438240EAFF3B`
- Service: `PcAppStoreSRV`
- Folder: `C:\Program Files (x86)\PCAppStore`

SHA-256, build `fa.2050g`:

```
F4CDB4EF0C27639AC456EB07CD3D13E7CD1BF8EC565AADB2AF38E8F15684E594  PCAppStore.exe
B208EB582DD283592E94799251D0A1C502987E1C1E7428B7F7A10B897438C094  PCAppStoreSRV.exe
348E7F15864E53642CA464CFC720090C7C9348E3D8A3D7C503E7DC13A054245F  AutoUpdater.exe
F8F31262C9BD2A88E856583B22216CC6294CF4BB04560C6297EA43CD1962CFF0  Watchdog.exe
CE91C1CEB3B78092F875DD4D4E053997DDABEC0A658BF6AD1DDB6D1BB1468E76  Uninstaller.exe
```

Full list, with the source of every item: [`iocs/iocs.csv`](iocs/iocs.csv)

## Verification

- Live detect-only run on an infected computer: every component found, nothing changed — [`tests/live-detect-result.txt`](tests/live-detect-result.txt)
- Live removal on the same computer, then a detect-only re-scan: no trace found, exit code 0 — [`tests/live-remove-result.txt`](tests/live-remove-result.txt)
- YARA rule: 5 of 5 real files matched; 0 false alarms on 517 clean files.
- End-to-end tests: 48 of 48 passed.

Full details: [README.md](README.md)

## What we do not claim

- The `History` and `Login Data` files inside the program's folder belong to its own embedded browser (WebView2). There is no evidence it reads your browser's data.
- `AutoUpdater.exe` imports download, file-write and process-launch functions. That is a capability in the file, not observed behaviour.
- 3 of the 9 domains come only from public reports (OSINT): we did not find them in these files or on the infected computer.

## Disclaimer

Defensive tool, provided as is, without warranty. Review the code and run detect-only first.

License: MIT — [LICENSE](LICENSE)
