# PC App Store Remover

‎🌐 [العربية](README.md) · [English](README.en.md) · [简体中文](README.zh-CN.md) · [Русский](README.ru.md) · [Français](README.fr.md) · [اردو](README.ur.md) · [Español](README.es.md) · [Português](README.pt.md) · [हिन्दी](README.hi.md) · [বাংলা](README.bn.md) · [Bahasa Indonesia](README.id.md) · [Filipino](README.fil.md) · [Türkçe](README.tr.md) · [Deutsch](README.de.md) · [فارسی](README.fa.md)

Ein defensives Werkzeug, das „PC App Store“ (FAST CORPORATION LTD) erkennt und aus Windows entfernt.

**Anas Alluhaibi (JABALF15) — Medina, Saudi-Arabien**

## Verwendung

1. Laden Sie `PCAppStore-Detector-Remover.ps1` herunter.
2. **Nur erkennen** – liest nur, ändert nichts:
   ```powershell
   powershell -ExecutionPolicy Bypass -File .\PCAppStore-Detector-Remover.ps1
   ```
3. **Entfernen** – öffnen Sie PowerShell als Administrator (*Als Administrator ausführen*), dann:
   ```powershell
   powershell -ExecutionPolicy Bypass -File .\PCAppStore-Detector-Remover.ps1 -Remove
   ```
4. Nach dem Entfernen prüft das Werkzeug erneut und zeigt alles an, was übrig ist.

`-ExecutionPolicy Bypass` gilt nur für diesen Aufruf und ändert Ihre Einstellungen nicht.

Das Werkzeug gibt seine Meldungen auf Englisch aus. Der Exit-Code zeigt das Ergebnis:

| Exit-Code | Bedeutung |
|---|---|
| 0 | nichts gefunden, oder Entfernung bestätigt |
| 1 | gefunden (Nur-Erkennen-Modus, nichts geändert) |
| 2 | `-Remove` erfordert Administratorrechte |
| 3 | nach dem Entfernen ist noch etwas vorhanden |

## Was es tut

**Erkennen:** den Installationsordner, den Dienst `PcAppStoreSRV`, seine Prozesse, seine Dateien (bekannter SHA-256 oder von FAST CORPORATION LTD signiert), Registry-Schlüssel, Absturzabbild-Einstellungen, Autostart-Einträge, Verknüpfungen `PC App Store.lnk` und geplante Aufgaben.

**Entfernen** (mit `-Remove`, in dieser Reihenfolge):

1. Den Dienst beenden und deaktivieren, damit er die anderen Teile nicht erneut starten kann.
2. Die Prozesse beenden, zuerst Watchdog (er startet die anderen neu).
3. Geplante Aufgaben, Autostart-Einträge und Verknüpfungen entfernen.
4. Den Dienst löschen.
5. Den Installationsordner löschen.
6. Die Registry-Schlüssel löschen.
7. Erneut prüfen und das Ergebnis melden.

- Es führt nie eine Datei des Programms selbst aus – nicht einmal `Uninstaller.exe`, die selbst Kontakt zu den Servern des Herstellers aufnimmt.
- Prozesse mit verbreiteten Namen (etwa `AutoUpdater.exe`) werden nur angefasst, wenn sie aus einem Ordner von PC App Store laufen.
- `-AlsoUnblock` zusammen mit `-Remove` löscht auch die Netzwerksperren, die Sie zum Isolieren des Programms angelegt haben: Firewall-Sperrregeln mit PCAppStore im Namen und hosts-Einträge für seine Domains. Sonst nichts.

## YARA

```bash
yara PCAppStore.yar <file-or-folder>
```

## Indikatoren

- Seriennummer des Zertifikats: `0EB3C78F7B29D03CD31F438240EAFF3B`
- Dienst: `PcAppStoreSRV`
- Ordner: `C:\Program Files (x86)\PCAppStore`

SHA-256, Build `fa.2050g`:

```
F4CDB4EF0C27639AC456EB07CD3D13E7CD1BF8EC565AADB2AF38E8F15684E594  PCAppStore.exe
B208EB582DD283592E94799251D0A1C502987E1C1E7428B7F7A10B897438C094  PCAppStoreSRV.exe
348E7F15864E53642CA464CFC720090C7C9348E3D8A3D7C503E7DC13A054245F  AutoUpdater.exe
F8F31262C9BD2A88E856583B22216CC6294CF4BB04560C6297EA43CD1962CFF0  Watchdog.exe
CE91C1CEB3B78092F875DD4D4E053997DDABEC0A658BF6AD1DDB6D1BB1468E76  Uninstaller.exe
```

Vollständige Liste mit der Quelle jedes Eintrags: [`iocs/iocs.csv`](iocs/iocs.csv)

## Überprüfung

- Live-Lauf im Nur-Erkennen-Modus auf einem infizierten Computer: alle Komponenten gefunden, nichts geändert — [`tests/live-detect-result.txt`](tests/live-detect-result.txt)
- Live-Entfernung auf demselben Computer, danach erneuter Scan im Nur-Erkennen-Modus: keine Spur gefunden, Exit-Code 0 — [`tests/live-remove-result.txt`](tests/live-remove-result.txt)
- YARA-Regel: 5 von 5 echten Dateien erkannt; 0 Fehlalarme bei 517 sauberen Dateien.
- End-to-End-Tests: 48 von 48 bestanden.

Alle Details: [README.md](README.md)

## Was wir nicht behaupten

- Die Dateien `History` und `Login Data` im Programmordner gehören zu seinem eingebetteten Browser (WebView2). Es gibt keinen Beleg dafür, dass es die Daten Ihres Browsers liest.
- `AutoUpdater.exe` importiert Funktionen zum Herunterladen, zum Schreiben von Dateien und zum Starten von Prozessen. Das ist eine Fähigkeit der Datei, kein beobachtetes Verhalten.
- 3 der 9 Domains stammen nur aus öffentlichen Berichten (OSINT): Wir haben sie weder in diesen Dateien noch auf dem infizierten Computer gefunden.

## Haftungsausschluss

Defensives Werkzeug, ohne Gewähr bereitgestellt. Prüfen Sie den Code und führen Sie zuerst den Nur-Erkennen-Modus aus.

Lizenz: MIT — [LICENSE](LICENSE)
