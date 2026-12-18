# PC App Store Remover

‎🌐 [العربية](README.md) · [English](README.en.md) · [简体中文](README.zh-CN.md) · [Русский](README.ru.md) · [Français](README.fr.md) · [اردو](README.ur.md) · [Español](README.es.md) · [Português](README.pt.md) · [हिन्दी](README.hi.md) · [বাংলা](README.bn.md) · [Bahasa Indonesia](README.id.md) · [Filipino](README.fil.md) · [Türkçe](README.tr.md) · [Deutsch](README.de.md) · [فارسی](README.fa.md)

Isang depensibong tool na nakakatukoy sa “PC App Store” (FAST CORPORATION LTD) at nag-aalis nito sa Windows.

**Anas Alluhaibi (JABALF15) — Madinah, Saudi Arabia**

## Paggamit

1. I-download ang `PCAppStore-Detector-Remover.ps1`.
2. **Pagtukoy lang** — nagbabasa lang, walang binabago:
   ```powershell
   powershell -ExecutionPolicy Bypass -File .\PCAppStore-Detector-Remover.ps1
   ```
3. **Pag-aalis** — buksan ang PowerShell bilang Administrator (*Run as administrator*), saka:
   ```powershell
   powershell -ExecutionPolicy Bypass -File .\PCAppStore-Detector-Remover.ps1 -Remove
   ```
4. Pagkatapos mag-alis, muling sumusuri ang tool at ipinapakita ang anumang natira.

Ang `-ExecutionPolicy Bypass` ay para lang sa pagpapatakbong ito at hindi binabago ang iyong mga setting.

Nasa Ingles ang mga mensahe ng tool. Ang exit code ang nagsasabi ng resulta:

| Exit code | Kahulugan |
|---|---|
| 0 | walang nakita, o kumpirmadong naalis |
| 1 | may nakita (mode na pagtukoy lang, walang binago) |
| 2 | kailangan ng Administrator para sa `-Remove` |
| 3 | may natira pa pagkatapos ng pag-aalis |

## Ano ang ginagawa nito

**Pagtukoy:** ang install folder, ang `PcAppStoreSRV` service, ang mga process nito, ang mga file nito (kilalang SHA-256 o naka-sign ng FAST CORPORATION LTD), mga registry key, mga setting ng crash dump, mga startup entry, mga shortcut na `PC App Store.lnk` at mga scheduled task.

**Pag-aalis** (gamit ang `-Remove`, sa ganitong pagkakasunod):

1. Ihinto at i-disable ang service, para hindi na nito mapatakbo muli ang ibang bahagi.
2. Tapusin ang mga process, una ang Watchdog (siya ang nagpapatakbo muli sa iba).
3. Alisin ang mga scheduled task, startup entry at shortcut.
4. Burahin ang service.
5. Burahin ang install folder.
6. Burahin ang mga registry key.
7. Muling suriin at iulat ang resulta.

- Hindi kailanman pinapatakbo ng tool ang anumang file ng mismong programa, kahit ang `Uninstaller.exe`, na mismong kumokonekta sa mga server ng vendor.
- Ang mga process na may karaniwang pangalan (gaya ng `AutoUpdater.exe`) ay ginagalaw lang kapag tumatakbo mula sa folder ng PC App Store.
- Ang `-AlsoUnblock` kasama ng `-Remove` ay nagbubura rin sa mga network block na idinagdag mo para ihiwalay ang programa: mga firewall block rule na may PCAppStore sa pangalan at mga linya sa hosts file para sa mga domain nito. Wala nang iba.

## YARA

```bash
yara PCAppStore.yar <file-or-folder>
```

## Mga indicator

- Serial ng certificate: `0EB3C78F7B29D03CD31F438240EAFF3B`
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

Buong listahan, kasama ang pinagmulan ng bawat item: [`iocs/iocs.csv`](iocs/iocs.csv)

## Beripikasyon

- Live na pagpapatakbo sa mode na pagtukoy lang sa computer na may impeksyon: nakita ang lahat ng bahagi, walang binago — [`tests/live-detect-result.txt`](tests/live-detect-result.txt)
- Live na pag-aalis sa parehong computer, saka muling pag-scan sa mode na pagtukoy lang: walang nakitang bakas, exit code 0 — [`tests/live-remove-result.txt`](tests/live-remove-result.txt)
- YARA rule: natukoy ang 5 sa 5 totoong file; 0 maling alarma sa 517 malinis na file.
- End-to-end na test: 48 sa 48 ang pumasa.

Buong detalye: [README.md](README.md)

## Ang hindi namin sinasabi

- Ang mga file na `History` at `Login Data` sa loob ng folder ng programa ay pag-aari ng sarili nitong built-in na browser (WebView2). Walang ebidensya na binabasa nito ang data ng iyong browser.
- Nag-i-import ang `AutoUpdater.exe` ng mga function para mag-download, magsulat ng file at magpatakbo ng process. Kakayahan iyon na nasa file, hindi naobserbahang gawi.
- 3 sa 9 na domain ay galing lang sa mga pampublikong ulat (OSINT): hindi namin sila nakita sa mga file na ito o sa na-infect na computer.

## Paalala

Depensibong tool, ibinibigay nang as is, walang garantiya. Suriin ang code at patakbuhin muna ang mode na pagtukoy lang.

Lisensya: MIT — [LICENSE](LICENSE)
