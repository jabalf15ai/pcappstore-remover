# PC App Store Remover

‎🌐 [العربية](README.md) · [English](README.en.md) · [简体中文](README.zh-CN.md) · [Русский](README.ru.md) · [Français](README.fr.md) · [اردو](README.ur.md) · [Español](README.es.md) · [Português](README.pt.md) · [हिन्दी](README.hi.md) · [বাংলা](README.bn.md) · [Bahasa Indonesia](README.id.md) · [Filipino](README.fil.md) · [Türkçe](README.tr.md) · [Deutsch](README.de.md) · [فارسی](README.fa.md)

一款防御性工具，用于检测“PC App Store”（FAST CORPORATION LTD）并将其从 Windows 中移除。

**Anas Alluhaibi (JABALF15) — 沙特阿拉伯·麦地那**

## 使用方法

1. 下载 `PCAppStore-Detector-Remover.ps1`。
2. **仅检测** — 只读取，不做任何更改：
   ```powershell
   powershell -ExecutionPolicy Bypass -File .\PCAppStore-Detector-Remover.ps1
   ```
3. **移除** — 以管理员身份打开 PowerShell（*以管理员身份运行*），然后运行：
   ```powershell
   powershell -ExecutionPolicy Bypass -File .\PCAppStore-Detector-Remover.ps1 -Remove
   ```
4. 移除后，工具会重新扫描，并列出仍然残留的内容。

`-ExecutionPolicy Bypass` 只对本次运行有效，不会更改你的设置。

工具以英文显示消息。退出代码表示结果：

| 退出代码 | 含义 |
|---|---|
| 0 | 未发现任何内容，或移除已确认 |
| 1 | 已发现（仅检测模式，未做任何更改） |
| 2 | `-Remove` 需要管理员权限 |
| 3 | 移除后仍有残留 |

## 功能说明

**检测:** 安装文件夹、`PcAppStoreSRV` 服务、其进程、其文件（已知 SHA-256 或由 FAST CORPORATION LTD 签名）、注册表项、崩溃转储设置、启动项、`PC App Store.lnk` 快捷方式以及计划任务。

**移除** (使用 `-Remove`，按以下顺序):

1. 停止并禁用服务，使其无法再次启动其他组件。
2. 结束进程，先结束 Watchdog（它会重新启动其他进程）。
3. 删除计划任务、启动项和快捷方式。
4. 删除服务。
5. 删除安装文件夹。
6. 删除注册表项。
7. 重新扫描并报告结果。

- 它从不运行该程序自身的任何文件，甚至不运行 `Uninstaller.exe`——该文件本身就会连接厂商的服务器。
- 名称常见的进程（例如 `AutoUpdater.exe`）只有在从 PC App Store 文件夹运行时才会被处理。
- `-AlsoUnblock` 与 `-Remove` 一起使用时，还会删除你为隔离该程序而添加的网络拦截：名称含 PCAppStore 的防火墙阻止规则，以及 hosts 文件中针对其域名的条目。不会改动其他任何内容。

## YARA

```bash
yara PCAppStore.yar <file-or-folder>
```

## 威胁指标

- 证书序列号: `0EB3C78F7B29D03CD31F438240EAFF3B`
- 服务: `PcAppStoreSRV`
- 文件夹: `C:\Program Files (x86)\PCAppStore`

SHA-256，版本 `fa.2050g`：

```
F4CDB4EF0C27639AC456EB07CD3D13E7CD1BF8EC565AADB2AF38E8F15684E594  PCAppStore.exe
B208EB582DD283592E94799251D0A1C502987E1C1E7428B7F7A10B897438C094  PCAppStoreSRV.exe
348E7F15864E53642CA464CFC720090C7C9348E3D8A3D7C503E7DC13A054245F  AutoUpdater.exe
F8F31262C9BD2A88E856583B22216CC6294CF4BB04560C6297EA43CD1962CFF0  Watchdog.exe
CE91C1CEB3B78092F875DD4D4E053997DDABEC0A658BF6AD1DDB6D1BB1468E76  Uninstaller.exe
```

完整列表（附每一项的来源）： [`iocs/iocs.csv`](iocs/iocs.csv)

## 验证

- 在一台受感染电脑上进行的实机仅检测运行：发现了全部组件，未做任何更改 — [`tests/live-detect-result.txt`](tests/live-detect-result.txt)
- 在同一台电脑上实机移除，随后以仅检测模式重新扫描：未发现任何残留，退出代码 0 — [`tests/live-remove-result.txt`](tests/live-remove-result.txt)
- YARA 规则：5 个真实文件全部识别（5/5）；在 517 个干净文件上 0 误报。
- 端到端测试：48 项全部通过（48/48）。

完整详情： [README.md](README.md)

## 我们不声称的内容

- 程序文件夹中的 `History` 和 `Login Data` 文件属于其内置浏览器（WebView2）。没有证据表明它会读取你的浏览器数据。
- `AutoUpdater.exe` 导入了下载、写入文件和启动进程的函数。这只是文件具备的能力，并非已观察到的行为。
- 9 个域名中有 3 个仅来自公开报告（OSINT）：我们在这些文件和受感染电脑上都没有找到它们。

## 免责声明

防御性工具，按原样提供，不附带任何保证。请先审查代码，并先运行仅检测模式。

许可证: MIT — [LICENSE](LICENSE)
