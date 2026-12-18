# PC App Store Remover

‎🌐 [العربية](README.md) · [English](README.en.md) · [简体中文](README.zh-CN.md) · [Русский](README.ru.md) · [Français](README.fr.md) · [اردو](README.ur.md) · [Español](README.es.md) · [Português](README.pt.md) · [हिन्दी](README.hi.md) · [বাংলা](README.bn.md) · [Bahasa Indonesia](README.id.md) · [Filipino](README.fil.md) · [Türkçe](README.tr.md) · [Deutsch](README.de.md) · [فارسی](README.fa.md)

Una herramienta defensiva que detecta «PC App Store» (FAST CORPORATION LTD) y lo elimina de Windows.

**Anas Alluhaibi (JABALF15) — Medina, Arabia Saudita**

## Uso

1. Descarga `PCAppStore-Detector-Remover.ps1`.
2. **Solo detección** — solo lee, no cambia nada:
   ```powershell
   powershell -ExecutionPolicy Bypass -File .\PCAppStore-Detector-Remover.ps1
   ```
3. **Eliminación** — abre PowerShell como administrador (*Ejecutar como administrador*) y luego:
   ```powershell
   powershell -ExecutionPolicy Bypass -File .\PCAppStore-Detector-Remover.ps1 -Remove
   ```
4. Después de eliminar, la herramienta vuelve a analizar y muestra lo que quede.

`-ExecutionPolicy Bypass` se aplica solo a esta ejecución y no cambia tu configuración.

La herramienta muestra sus mensajes en inglés. El código de salida indica el resultado:

| Código de salida | Significado |
|---|---|
| 0 | no se encontró nada, o la eliminación se verificó |
| 1 | encontrado (modo solo detección, no se cambió nada) |
| 2 | `-Remove` requiere permisos de administrador |
| 3 | queda algo después de la eliminación |

## Qué hace

**Detección:** la carpeta de instalación, el servicio `PcAppStoreSRV`, sus procesos, sus archivos (SHA-256 conocido o firmados por FAST CORPORATION LTD), las claves del registro, la configuración de volcados de memoria, las entradas de inicio, los accesos directos `PC App Store.lnk` y las tareas programadas.

**Eliminación** (con `-Remove`, en este orden):

1. Detener y deshabilitar el servicio, para que no pueda volver a iniciar las demás partes.
2. Finalizar los procesos, primero Watchdog (que reinicia a los demás).
3. Quitar las tareas programadas, las entradas de inicio y los accesos directos.
4. Eliminar el servicio.
5. Eliminar la carpeta de instalación.
6. Eliminar las claves del registro.
7. Volver a analizar e informar del resultado.

- Nunca ejecuta ningún archivo del propio programa, ni siquiera `Uninstaller.exe`, que por sí mismo se conecta con los servidores del fabricante.
- Los procesos con nombres comunes (como `AutoUpdater.exe`) solo se tocan cuando se ejecutan desde una carpeta de PC App Store.
- `-AlsoUnblock` junto con `-Remove` también elimina los bloqueos de red que añadiste para aislar el programa: las reglas de bloqueo del firewall con PCAppStore en el nombre y las líneas del archivo hosts para sus dominios. Nada más.

## YARA

```bash
yara PCAppStore.yar <file-or-folder>
```

## Indicadores

- Número de serie del certificado: `0EB3C78F7B29D03CD31F438240EAFF3B`
- Servicio: `PcAppStoreSRV`
- Carpeta: `C:\Program Files (x86)\PCAppStore`

SHA-256, compilación `fa.2050g`:

```
F4CDB4EF0C27639AC456EB07CD3D13E7CD1BF8EC565AADB2AF38E8F15684E594  PCAppStore.exe
B208EB582DD283592E94799251D0A1C502987E1C1E7428B7F7A10B897438C094  PCAppStoreSRV.exe
348E7F15864E53642CA464CFC720090C7C9348E3D8A3D7C503E7DC13A054245F  AutoUpdater.exe
F8F31262C9BD2A88E856583B22216CC6294CF4BB04560C6297EA43CD1962CFF0  Watchdog.exe
CE91C1CEB3B78092F875DD4D4E053997DDABEC0A658BF6AD1DDB6D1BB1468E76  Uninstaller.exe
```

Lista completa, con la fuente de cada elemento: [`iocs/iocs.csv`](iocs/iocs.csv)

## Verificación

- Ejecución en vivo en modo solo detección en un equipo infectado: se encontraron todos los componentes y no se cambió nada — [`tests/live-detect-result.txt`](tests/live-detect-result.txt)
- Eliminación en vivo en el mismo equipo y, después, nuevo análisis en modo solo detección: ningún rastro, código de salida 0 — [`tests/live-remove-result.txt`](tests/live-remove-result.txt)
- Regla YARA: detectó 5 de 5 archivos reales; 0 falsas alarmas en 517 archivos limpios.
- Pruebas de extremo a extremo: 48 de 48 superadas.

Todos los detalles: [README.md](README.md)

## Lo que no afirmamos

- Los archivos `History` y `Login Data` de la carpeta del programa pertenecen a su navegador integrado (WebView2). No hay pruebas de que lea los datos de tu navegador.
- `AutoUpdater.exe` importa funciones de descarga, escritura de archivos y ejecución de procesos. Es una capacidad del archivo, no un comportamiento observado.
- 3 de los 9 dominios proceden solo de informes públicos (OSINT): no los encontramos en estos archivos ni en el equipo infectado.

## Aviso legal

Herramienta defensiva, ofrecida tal cual, sin garantía. Revisa el código y ejecuta primero el modo solo detección.

Licencia: MIT — [LICENSE](LICENSE)
