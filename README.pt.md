# PC App Store Remover

‎🌐 [العربية](README.md) · [English](README.en.md) · [简体中文](README.zh-CN.md) · [Русский](README.ru.md) · [Français](README.fr.md) · [اردو](README.ur.md) · [Español](README.es.md) · [Português](README.pt.md) · [हिन्दी](README.hi.md) · [বাংলা](README.bn.md) · [Bahasa Indonesia](README.id.md) · [Filipino](README.fil.md) · [Türkçe](README.tr.md) · [Deutsch](README.de.md) · [فارسی](README.fa.md)

Uma ferramenta defensiva que detecta o “PC App Store” (FAST CORPORATION LTD) e o remove do Windows.

**Anas Alluhaibi (JABALF15) — Medina, Arábia Saudita**

## Uso

1. Baixe `PCAppStore-Detector-Remover.ps1`.
2. **Somente detecção** — só lê, não altera nada:
   ```powershell
   powershell -ExecutionPolicy Bypass -File .\PCAppStore-Detector-Remover.ps1
   ```
3. **Remoção** — abra o PowerShell como administrador (*Executar como administrador*) e então:
   ```powershell
   powershell -ExecutionPolicy Bypass -File .\PCAppStore-Detector-Remover.ps1 -Remove
   ```
4. Depois da remoção, a ferramenta verifica de novo e mostra o que tiver sobrado.

`-ExecutionPolicy Bypass` vale apenas para esta execução e não altera suas configurações.

A ferramenta exibe as mensagens em inglês. O código de saída indica o resultado:

| Código de saída | Significado |
|---|---|
| 0 | nada encontrado, ou remoção confirmada |
| 1 | encontrado (modo somente detecção, nada foi alterado) |
| 2 | `-Remove` exige privilégios de administrador |
| 3 | algo ainda está presente após a remoção |

## O que ela faz

**Detecção:** a pasta de instalação, o serviço `PcAppStoreSRV`, seus processos, seus arquivos (SHA-256 conhecido ou assinados pela FAST CORPORATION LTD), as chaves do registro, as configurações de despejo de memória, as entradas de inicialização, os atalhos `PC App Store.lnk` e as tarefas agendadas.

**Remoção** (com `-Remove`, nesta ordem):

1. Parar e desativar o serviço, para que ele não consiga iniciar as outras partes de novo.
2. Encerrar os processos, começando pelo Watchdog (que reinicia os outros).
3. Remover as tarefas agendadas, as entradas de inicialização e os atalhos.
4. Excluir o serviço.
5. Excluir a pasta de instalação.
6. Excluir as chaves do registro.
7. Verificar de novo e informar o resultado.

- Ela nunca executa nenhum arquivo do próprio programa, nem mesmo o `Uninstaller.exe`, que por si só se conecta aos servidores do fornecedor.
- Processos com nomes comuns (como `AutoUpdater.exe`) só são afetados quando rodam a partir de uma pasta do PC App Store.
- `-AlsoUnblock` junto com `-Remove` também apaga os bloqueios de rede que você adicionou para isolar o programa: as regras de bloqueio do firewall com PCAppStore no nome e as linhas do arquivo hosts para os domínios dele. Nada além disso.

## YARA

```bash
yara PCAppStore.yar <file-or-folder>
```

## Indicadores

- Número de série do certificado: `0EB3C78F7B29D03CD31F438240EAFF3B`
- Serviço: `PcAppStoreSRV`
- Pasta: `C:\Program Files (x86)\PCAppStore`

SHA-256, build `fa.2050g`:

```
F4CDB4EF0C27639AC456EB07CD3D13E7CD1BF8EC565AADB2AF38E8F15684E594  PCAppStore.exe
B208EB582DD283592E94799251D0A1C502987E1C1E7428B7F7A10B897438C094  PCAppStoreSRV.exe
348E7F15864E53642CA464CFC720090C7C9348E3D8A3D7C503E7DC13A054245F  AutoUpdater.exe
F8F31262C9BD2A88E856583B22216CC6294CF4BB04560C6297EA43CD1962CFF0  Watchdog.exe
CE91C1CEB3B78092F875DD4D4E053997DDABEC0A658BF6AD1DDB6D1BB1468E76  Uninstaller.exe
```

Lista completa, com a fonte de cada item: [`iocs/iocs.csv`](iocs/iocs.csv)

## Verificação

- Execução ao vivo no modo somente detecção em um computador infectado: todos os componentes encontrados, nada alterado — [`tests/live-detect-result.txt`](tests/live-detect-result.txt)
- Remoção ao vivo no mesmo computador e, em seguida, nova verificação no modo somente detecção: nenhum vestígio, código de saída 0 — [`tests/live-remove-result.txt`](tests/live-remove-result.txt)
- Regra YARA: 5 de 5 arquivos reais identificados; 0 alarmes falsos em 517 arquivos limpos.
- Testes de ponta a ponta: 48 de 48 aprovados.

Todos os detalhes: [README.md](README.md)

## O que não afirmamos

- Os arquivos `History` e `Login Data` dentro da pasta do programa pertencem ao navegador embutido dele (WebView2). Não há evidência de que ele leia os dados do seu navegador.
- O `AutoUpdater.exe` importa funções de download, gravação de arquivos e execução de processos. Isso é uma capacidade presente no arquivo, não um comportamento observado.
- 3 dos 9 domínios vêm apenas de relatórios públicos (OSINT): não os encontramos nestes arquivos nem no computador infectado.

## Aviso

Ferramenta defensiva, fornecida como está, sem garantia. Revise o código e execute primeiro o modo somente detecção.

Licença: MIT — [LICENSE](LICENSE)
