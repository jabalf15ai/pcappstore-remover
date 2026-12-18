# PC App Store Remover

‎🌐 [العربية](README.md) · [English](README.en.md) · [简体中文](README.zh-CN.md) · [Русский](README.ru.md) · [Français](README.fr.md) · [اردو](README.ur.md) · [Español](README.es.md) · [Português](README.pt.md) · [हिन्दी](README.hi.md) · [বাংলা](README.bn.md) · [Bahasa Indonesia](README.id.md) · [Filipino](README.fil.md) · [Türkçe](README.tr.md) · [Deutsch](README.de.md) · [فارسی](README.fa.md)

Un outil défensif qui détecte « PC App Store » (FAST CORPORATION LTD) et le supprime de Windows.

**Anas Alluhaibi (JABALF15) — Médine, Arabie saoudite**

## Utilisation

1. Téléchargez `PCAppStore-Detector-Remover.ps1`.
2. **Détection seule** — lecture seule, aucune modification :
   ```powershell
   powershell -ExecutionPolicy Bypass -File .\PCAppStore-Detector-Remover.ps1
   ```
3. **Suppression** — ouvrez PowerShell en tant qu'administrateur (*Exécuter en tant qu'administrateur*), puis :
   ```powershell
   powershell -ExecutionPolicy Bypass -File .\PCAppStore-Detector-Remover.ps1 -Remove
   ```
4. Après la suppression, l'outil analyse à nouveau et affiche tout ce qui reste.

`-ExecutionPolicy Bypass` ne s'applique qu'à cette exécution et ne modifie pas vos paramètres.

L'outil affiche ses messages en anglais. Le code de sortie indique le résultat :

| Code de sortie | Signification |
|---|---|
| 0 | rien trouvé, ou suppression vérifiée |
| 1 | trouvé (mode détection seule, rien n'a été modifié) |
| 2 | `-Remove` nécessite les droits d'administrateur |
| 3 | il reste quelque chose après la suppression |

## Ce qu'il fait

**Détection:** le dossier d'installation, le service `PcAppStoreSRV`, ses processus, ses fichiers (SHA-256 connu ou signés par FAST CORPORATION LTD), les clés de registre, les paramètres de vidage sur incident, les entrées de démarrage, les raccourcis `PC App Store.lnk` et les tâches planifiées.

**Suppression** (avec `-Remove`, dans cet ordre):

1. Arrêter et désactiver le service, pour qu'il ne puisse plus relancer les autres composants.
2. Terminer les processus, Watchdog en premier (il relance les autres).
3. Supprimer les tâches planifiées, les entrées de démarrage et les raccourcis.
4. Supprimer le service.
5. Supprimer le dossier d'installation.
6. Supprimer les clés de registre.
7. Analyser à nouveau et indiquer le résultat.

- Il n'exécute jamais aucun fichier du programme, pas même `Uninstaller.exe`, qui contacte lui-même les serveurs de l'éditeur.
- Les processus aux noms courants (comme `AutoUpdater.exe`) ne sont touchés que s'ils s'exécutent depuis un dossier PC App Store.
- `-AlsoUnblock` avec `-Remove` supprime aussi les blocages réseau que vous avez ajoutés pour isoler le programme : les règles de blocage du pare-feu nommées PCAppStore et les lignes du fichier hosts pour ses domaines. Rien d'autre.

## YARA

```bash
yara PCAppStore.yar <file-or-folder>
```

## Indicateurs

- Numéro de série du certificat: `0EB3C78F7B29D03CD31F438240EAFF3B`
- Service: `PcAppStoreSRV`
- Dossier: `C:\Program Files (x86)\PCAppStore`

SHA-256, version `fa.2050g` :

```
F4CDB4EF0C27639AC456EB07CD3D13E7CD1BF8EC565AADB2AF38E8F15684E594  PCAppStore.exe
B208EB582DD283592E94799251D0A1C502987E1C1E7428B7F7A10B897438C094  PCAppStoreSRV.exe
348E7F15864E53642CA464CFC720090C7C9348E3D8A3D7C503E7DC13A054245F  AutoUpdater.exe
F8F31262C9BD2A88E856583B22216CC6294CF4BB04560C6297EA43CD1962CFF0  Watchdog.exe
CE91C1CEB3B78092F875DD4D4E053997DDABEC0A658BF6AD1DDB6D1BB1468E76  Uninstaller.exe
```

Liste complète, avec la source de chaque élément : [`iocs/iocs.csv`](iocs/iocs.csv)

## Vérification

- Exécution réelle en mode détection seule sur un ordinateur infecté : tous les composants trouvés, rien n'a été modifié — [`tests/live-detect-result.txt`](tests/live-detect-result.txt)
- Suppression en réel sur le même ordinateur, puis nouvelle analyse en mode détection seule : aucune trace trouvée, code de sortie 0 — [`tests/live-remove-result.txt`](tests/live-remove-result.txt)
- Règle YARA : 5 fichiers réels sur 5 détectés ; 0 fausse alerte sur 517 fichiers sains.
- Tests de bout en bout : 48 sur 48 réussis.

Tous les détails : [README.md](README.md)

## Ce que nous n'affirmons pas

- Les fichiers `History` et `Login Data` dans le dossier du programme appartiennent à son navigateur intégré (WebView2). Rien ne prouve qu'il lise les données de votre navigateur.
- `AutoUpdater.exe` importe des fonctions de téléchargement, d'écriture de fichiers et de lancement de processus. C'est une capacité présente dans le fichier, pas un comportement observé.
- 3 des 9 domaines proviennent uniquement de rapports publics (OSINT) : nous ne les avons trouvés ni dans ces fichiers ni sur l'ordinateur infecté.

## Avertissement

Outil défensif, fourni tel quel, sans garantie. Examinez le code et lancez d'abord la détection seule.

Licence: MIT — [LICENSE](LICENSE)
