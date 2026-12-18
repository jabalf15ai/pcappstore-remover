<#
.SYNOPSIS
    Detects and removes "PC App Store" (FAST CORPORATION LTD) from Windows.

.DESCRIPTION
    Defensive tool.
      - Default: detect only. It reads the system and reports. Nothing is changed.
      - With -Remove (Administrator): removes everything it found, then scans
        again and reports exactly what is left.
    It never runs any file that belongs to PC App Store, including its own
    Uninstaller.exe (which contacts the vendor's servers).

.PARAMETER Remove
    Remove everything found. Requires PowerShell opened with "Run as administrator".

.PARAMETER AlsoUnblock
    Use with -Remove. Also deletes the network blocks added earlier to contain
    the program: firewall block rules with "PCAppStore" in their name, and
    hosts-file lines for its domains. Other rules and lines are not touched.

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File .\PCAppStore-Detector-Remover.ps1
    Detect only.

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File .\PCAppStore-Detector-Remover.ps1 -Remove
    Detect and remove. Run it from a PowerShell opened as Administrator.

.NOTES
    Version   : 1.0.0 (2026-12-18)
    Author    : Anas Alluhaibi (JABALF15) - Al-Madinah Al-Munawwarah, Saudi Arabia
                أنس اللهيبي - المدينة المنورة، المملكة العربية السعودية
    License   : MIT
    Project   : https://github.com/jabalf15ai/pcappstore-remover
    Exit codes: 0 = nothing found, or removal verified
                1 = found (detect-only mode, nothing changed)
                2 = -Remove needs Administrator
                3 = something is still present after removal
#>
[CmdletBinding()]
param(
    [switch]$Remove,
    [switch]$AlsoUnblock
)

$ToolVersion = '1.0.0'

# --- Indicators -----------------------------------------------------------------
# File hashes, certificate and names come from the real build fa.2050g files.
# Install folder, service and processes match a real infected machine.
# Registry keys and shortcut locations match Trend Micro's analysis
# PUA.Win64.PCAppStore.C.
$Publisher      = 'FAST CORPORATION LTD'
$CertSerial     = '0EB3C78F7B29D03CD31F438240EAFF3B'
$CertThumbprint = '1FBD587E1B3E810A5452864693271832E7910A8D'
$ServiceName    = 'PcAppStoreSRV'
$KnownSha256 = @{
    'F4CDB4EF0C27639AC456EB07CD3D13E7CD1BF8EC565AADB2AF38E8F15684E594' = 'PCAppStore.exe'
    'B208EB582DD283592E94799251D0A1C502987E1C1E7428B7F7A10B897438C094' = 'PCAppStoreSRV.exe'
    '348E7F15864E53642CA464CFC720090C7C9348E3D8A3D7C503E7DC13A054245F' = 'AutoUpdater.exe'
    'F8F31262C9BD2A88E856583B22216CC6294CF4BB04560C6297EA43CD1962CFF0' = 'Watchdog.exe'
    'CE91C1CEB3B78092F875DD4D4E053997DDABEC0A658BF6AD1DDB6D1BB1468E76' = 'Uninstaller.exe'
}
# Names used only by this program, and common names that count only when the
# file sits inside a PC App Store folder.
$UniqueProcNames = @('PCAppStore', 'PCAppStoreSRV')
$CommonProcNames = @('Watchdog', 'AutoUpdater', 'Uninstaller')
$ProgramExeNames = @('PCAppStore.exe', 'PcAppStoreSRV.exe')
$NamePattern     = 'pc ?app ?store'    # PCAppStore, PC App Store, pcappstore
$Domains = @('pcappstore.com', 'www.pcappstore.com', 'pc-app.store', 'pcapp.store',
             'ev.pcapp.store', 'repcdn.pcapp.store', 'pcappstore.s3.amazonaws.com',
             'd74queuslupub.cloudfront.net')
$RegistryKeys = @(
    'HKCU:\Software\PCAppStore',
    'HKLM:\SOFTWARE\PCAppStore',
    'HKLM:\SOFTWARE\WOW6432Node\PCAppStore',
    'HKLM:\SOFTWARE\Classes\PcAppStore',
    'HKCU:\Software\Classes\PcAppStore',
    'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\PCAppStore',
    'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\PCAppStore'
)
$RunKeys = @(
    'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run',
    'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Run',
    'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Run'
)
$CrashDumpRoots = @(
    'HKLM:\SOFTWARE\Microsoft\Windows\Windows Error Reporting\LocalDumps',
    'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\Windows Error Reporting\LocalDumps'
)

# --- Helpers --------------------------------------------------------------------
function Join-IfSet {
    param([string]$Base, [string]$Child)
    if ($Base) { Join-Path -Path $Base -ChildPath $Child }
}

function Test-InFolder {
    param([string]$Path, [string[]]$Folder)
    if (-not $Path) { return $false }
    foreach ($f in $Folder) {
        if (-not $f) { continue }
        $root = $f.TrimEnd('\', '/')
        if ($Path.StartsWith($root + '\', [StringComparison]::OrdinalIgnoreCase) -or
            $Path.StartsWith($root + '/', [StringComparison]::OrdinalIgnoreCase)) { return $true }
    }
    return $false
}

function Test-IsAdmin {
    try {
        $id = [Security.Principal.WindowsIdentity]::GetCurrent()
        return ([Security.Principal.WindowsPrincipal]$id).IsInRole(
            [Security.Principal.WindowsBuiltInRole]::Administrator)
    } catch {
        return $false
    }
}

function New-Finding {
    # Builds a result object only; it changes nothing on the system.
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '')]
    param([string]$Kind, [string]$Text, $Target)
    [pscustomobject]@{ Kind = $Kind; Text = $Text; Target = $Target }
}

function Write-Rule { Write-Host ('  ' + ('-' * 62)) }

function Write-Step {
    param([string]$Name, [string]$Result)
    Write-Host ('      - {0,-10} {1}' -f $Name, $Result)
}

function Write-Finding {
    param([object[]]$Item)
    foreach ($i in $Item) { Write-Host ('      + {0,-9} {1}' -f $i.Kind, $i.Text) }
}

# --- Detection (read-only) --------------------------------------------------------
function Get-InstallFolder {
    # Program Files is the verified install location. Older builds used a
    # per-user folder; that one counts only if the program's files are inside.
    $found = @()
    foreach ($base in @(${env:ProgramFiles(x86)}, $env:ProgramW6432, $env:ProgramFiles)) {
        if (-not $base) { continue }
        $d = Join-Path -Path $base -ChildPath 'PCAppStore'
        if (($found -notcontains $d) -and (Test-Path -LiteralPath $d)) { $found += $d }
    }
    foreach ($base in @($env:USERPROFILE, $env:LOCALAPPDATA)) {
        if (-not $base) { continue }
        $d = Join-Path -Path $base -ChildPath 'PCAppStore'
        if (($found -contains $d) -or -not (Test-Path -LiteralPath $d)) { continue }
        foreach ($exe in $ProgramExeNames) {
            if (Test-Path -LiteralPath (Join-Path -Path $d -ChildPath $exe)) { $found += $d; break }
        }
    }
    $found
}

function Get-ProgramProcess {
    param([string[]]$Folder)
    $haveFolder = @($Folder | Where-Object { $_ }).Count -gt 0
    foreach ($p in @(Get-CimInstance -ClassName Win32_Process -ErrorAction SilentlyContinue)) {
        $name   = [IO.Path]::GetFileNameWithoutExtension([string]$p.Name)
        $unique = $UniqueProcNames -contains $name
        $common = $CommonProcNames -contains $name
        if (-not ($unique -or $common)) { continue }
        $path = [string]$p.ExecutablePath
        if (-not $path) {
            $gp = Get-Process -Id $p.ProcessId -ErrorAction SilentlyContinue
            if ($gp) { $path = [string]$gp.Path }
        }
        $inside = Test-InFolder -Path $path -Folder $Folder
        # A common name counts if its file is inside a PC App Store folder, or if
        # its path is hidden from this account while a PC App Store folder exists.
        if ($unique -or $inside -or (-not $path -and $haveFolder)) {
            [pscustomobject]@{ Id = [int]$p.ProcessId; Name = [string]$p.Name; Path = $path }
        }
    }
}

function Test-PublisherSignature {
    param([string]$Path)
    $sig = Get-AuthenticodeSignature -LiteralPath $Path -ErrorAction SilentlyContinue
    if (-not $sig -or -not $sig.SignerCertificate) { return $false }
    $c = $sig.SignerCertificate
    $subject = [string]$c.Subject
    return ($c.SerialNumber -eq $CertSerial -or $c.Thumbprint -eq $CertThumbprint -or
            $subject -like "CN=$Publisher,*" -or $subject -like "*, CN=$Publisher,*" -or
            $subject -eq "CN=$Publisher")
}

function Find-PCAppStore {
    $folders = @(Get-InstallFolder)
    foreach ($d in $folders) { New-Finding -Kind 'Folder' -Text $d -Target $d }

    $svc = Get-CimInstance -ClassName Win32_Service -Filter "Name='$ServiceName'" -ErrorAction SilentlyContinue
    if ($svc) { New-Finding -Kind 'Service' -Text ('{0}  ({1}, {2})' -f $svc.Name, $svc.State, $svc.StartMode) -Target $svc.Name }

    foreach ($p in @(Get-ProgramProcess -Folder $folders)) {
        New-Finding -Kind 'Process' -Text ('{0}  (PID {1})' -f $p.Name, $p.Id) -Target $p.Id
    }

    foreach ($d in $folders) {
        foreach ($f in @(Get-ChildItem -LiteralPath $d -Recurse -File -Filter '*.exe' -ErrorAction SilentlyContinue | Sort-Object FullName)) {
            $tags = @()
            $hash = Get-FileHash -LiteralPath $f.FullName -Algorithm SHA256 -ErrorAction SilentlyContinue
            if ($hash -and $KnownSha256.ContainsKey($hash.Hash)) { $tags += 'known SHA-256' }
            if (Test-PublisherSignature -Path $f.FullName) { $tags += "signed by $Publisher" }
            if ($tags.Count -gt 0) { New-Finding -Kind 'File' -Text ('{0}  ({1})' -f $f.Name, ($tags -join ', ')) -Target $f.FullName }
        }
    }

    foreach ($k in $RegistryKeys) {
        if (Test-Path -LiteralPath $k) { New-Finding -Kind 'Registry' -Text $k -Target $k }
    }
    foreach ($root in $CrashDumpRoots) {
        foreach ($sub in @(Get-ChildItem -LiteralPath $root -ErrorAction SilentlyContinue)) {
            $key  = Join-Path -Path $root -ChildPath $sub.PSChildName
            $dump = [string](Get-ItemProperty -LiteralPath $key -Name DumpFolder -ErrorAction SilentlyContinue).DumpFolder
            if ($dump -match $NamePattern) { New-Finding -Kind 'Registry' -Text ('{0}  (crash-dump setting)' -f $key) -Target $key }
        }
    }
    foreach ($k in $RunKeys) {
        $item = Get-Item -LiteralPath $k -ErrorAction SilentlyContinue
        if (-not $item -or -not $item.PSObject.Methods['GetValueNames']) { continue }
        foreach ($n in $item.GetValueNames()) {
            if (("$n " + [string]$item.GetValue($n)) -match $NamePattern) {
                New-Finding -Kind 'Startup' -Text ('{0}  ->  {1}' -f $k, $n) -Target @($k, $n)
            }
        }
    }

    $links = @()
    foreach ($d in @((Join-IfSet $env:APPDATA 'Microsoft\Windows\Start Menu\Programs'),
                     (Join-IfSet $env:ProgramData 'Microsoft\Windows\Start Menu\Programs'))) {
        if ($d) { $links += @(Get-ChildItem -LiteralPath $d -Recurse -Depth 2 -File -Filter '*.lnk' -ErrorAction SilentlyContinue) }
    }
    foreach ($d in @([Environment]::GetFolderPath('Desktop'), (Join-IfSet $env:PUBLIC 'Desktop'))) {
        if ($d) { $links += @(Get-ChildItem -LiteralPath $d -File -Filter '*.lnk' -ErrorAction SilentlyContinue) }
    }
    $seen = @{}
    foreach ($l in $links) {
        if ($l.BaseName -match "^$NamePattern" -and -not $seen.ContainsKey($l.FullName)) {
            $seen[$l.FullName] = $true
            New-Finding -Kind 'Shortcut' -Text $l.FullName -Target $l.FullName
        }
    }

    if (Get-Command -Name Get-ScheduledTask -ErrorAction SilentlyContinue) {
        foreach ($t in @(Get-ScheduledTask -ErrorAction SilentlyContinue)) {
            $exec = (@($t.Actions) | ForEach-Object { [string]$_.Execute }) -join ' '
            if ($t.TaskName -match $NamePattern -or $exec -match $NamePattern) {
                New-Finding -Kind 'Task' -Text ('{0}{1}' -f $t.TaskPath, $t.TaskName) -Target $t
            }
        }
    }
}

# --- Removal (only with -Remove) -------------------------------------------------------
function Remove-ContainmentBlock {
    # Runs only with -Remove -AlsoUnblock; detect-only mode is the preview.
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '')]
    param()
    $rules = 0
    if (Get-Command -Name Get-NetFirewallRule -ErrorAction SilentlyContinue) {
        $fw = @(Get-NetFirewallRule -DisplayName '*PCAppStore*' -ErrorAction SilentlyContinue |
                Where-Object { [string]$_.Action -eq 'Block' })
        foreach ($r in $fw) {
            Remove-NetFirewallRule -Name $r.Name -ErrorAction SilentlyContinue
            $rules++
        }
    }
    Write-Step 'Firewall' ('{0} block rules removed' -f $rules)

    $hosts = Join-IfSet $env:SystemRoot 'System32\drivers\etc\hosts'
    if (-not $hosts -or -not (Test-Path -LiteralPath $hosts)) { return }
    if ([IO.File]::ReadAllText($hosts) -match '[^\x00-\x7F]') {
        Write-Step 'Hosts' 'not changed (file has non-ASCII text; edit it by hand)'
        return
    }
    $alt   = ($Domains | ForEach-Object { [regex]::Escape($_) }) -join '|'
    $entry = '^\s*(0\.0\.0\.0|127\.0\.0\.1|::1?)\s+(' + $alt + ')\s*(#.*)?$'
    $note  = '^\s*#.*' + $NamePattern
    $old = @(Get-Content -LiteralPath $hosts)
    $new = @($old | Where-Object { $_ -notmatch $entry -and $_ -notmatch $note })
    $removed = $old.Count - $new.Count
    if ($removed -gt 0) {
        Set-Content -LiteralPath $hosts -Value $new -Encoding ASCII
        if (Get-Command -Name Clear-DnsClientCache -ErrorAction SilentlyContinue) {
            Clear-DnsClientCache -ErrorAction SilentlyContinue
        }
    }
    Write-Step 'Hosts' ('{0} lines removed' -f $removed)
}

function Remove-PCAppStore {
    # Runs only with the explicit -Remove switch; detect-only mode is the preview.
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '')]
    param([object[]]$Found, [switch]$AlsoUnblock)
    $folders = @($Found | Where-Object { $_.Kind -eq 'Folder' } | ForEach-Object { $_.Target })

    # 1) Service: stop and disable it first, so it cannot start the other parts again.
    $svc = Get-CimInstance -ClassName Win32_Service -Filter "Name='$ServiceName'" -ErrorAction SilentlyContinue
    if ($svc) {
        Stop-Service -Name $ServiceName -Force -ErrorAction SilentlyContinue
        Set-Service -Name $ServiceName -StartupType Disabled -ErrorAction SilentlyContinue
    }

    # 2) Processes: end them in rounds, Watchdog first (it restarts the others).
    $ended = @{}
    for ($round = 1; $round -le 8; $round++) {
        $procs = @(Get-ProgramProcess -Folder $folders |
                   Sort-Object { if ($_.Name -like 'Watchdog*') { 0 } else { 1 } })
        if ($procs.Count -eq 0) { break }
        foreach ($p in $procs) {
            Stop-Process -Id $p.Id -Force -ErrorAction SilentlyContinue
            $ended[$p.Id] = $p.Name
        }
        Start-Sleep -Milliseconds 500
    }
    $running = @(Get-ProgramProcess -Folder $folders).Count
    if ($ended.Count -gt 0) {
        if ($running -eq 0) { Write-Step 'Processes' ('{0} ended' -f $ended.Count) }
        else { Write-Step 'Processes' ('{0} ended, {1} still running' -f $ended.Count, $running) }
    }

    # 3) Scheduled tasks, startup entries and shortcuts.
    $tasks = @($Found | Where-Object { $_.Kind -eq 'Task' })
    foreach ($t in $tasks) { $t.Target | Unregister-ScheduledTask -Confirm:$false -ErrorAction SilentlyContinue }
    if ($tasks.Count -gt 0) {
        $names = @($tasks | ForEach-Object { $_.Target.TaskName })
        $left  = @(Get-ScheduledTask -ErrorAction SilentlyContinue | Where-Object { $names -contains $_.TaskName }).Count
        Write-Step 'Tasks' ('{0} of {1} removed' -f ($tasks.Count - $left), $tasks.Count)
    }
    $runs = @($Found | Where-Object { $_.Kind -eq 'Startup' })
    foreach ($r in $runs) { Remove-ItemProperty -LiteralPath $r.Target[0] -Name $r.Target[1] -ErrorAction SilentlyContinue }
    if ($runs.Count -gt 0) {
        $gone = @($runs | Where-Object {
            -not (Get-ItemProperty -LiteralPath $_.Target[0] -Name $_.Target[1] -ErrorAction SilentlyContinue) }).Count
        Write-Step 'Startup' ('{0} of {1} entries removed' -f $gone, $runs.Count)
    }
    $lnks = @($Found | Where-Object { $_.Kind -eq 'Shortcut' })
    foreach ($l in $lnks) { Remove-Item -LiteralPath $l.Target -Force -ErrorAction SilentlyContinue }
    if ($lnks.Count -gt 0) {
        $gone = @($lnks | Where-Object { -not (Test-Path -LiteralPath $_.Target) }).Count
        Write-Step 'Shortcuts' ('{0} of {1} removed' -f $gone, $lnks.Count)
    }

    # 4) Service: delete it.
    if ($svc) {
        $now = Get-CimInstance -ClassName Win32_Service -Filter "Name='$ServiceName'" -ErrorAction SilentlyContinue
        if ($now) { $null = Invoke-CimMethod -InputObject $now -MethodName Delete -ErrorAction SilentlyContinue }
        $now = Get-CimInstance -ClassName Win32_Service -Filter "Name='$ServiceName'" -ErrorAction SilentlyContinue
        if ($now) { Write-Step 'Service' ('{0}, {1}; deletion completes after a restart' -f $now.State, $now.StartMode) }
        else { Write-Step 'Service' 'stopped and deleted' }
    }

    # 5) Folders. Files can stay locked for a moment, so retry.
    foreach ($d in $folders) {
        for ($try = 1; ($try -le 3) -and (Test-Path -LiteralPath $d); $try++) {
            foreach ($p in @(Get-ProgramProcess -Folder $folders)) {
                Stop-Process -Id $p.Id -Force -ErrorAction SilentlyContinue
            }
            Remove-Item -LiteralPath $d -Recurse -Force -ErrorAction SilentlyContinue
            if (Test-Path -LiteralPath $d) { Start-Sleep -Milliseconds 700 }
        }
        if (Test-Path -LiteralPath $d) { Write-Step 'Folder' ('still present (files in use): ' + $d) }
        else { Write-Step 'Folder' ('removed: ' + $d) }
    }

    # 6) Registry keys, including crash-dump settings.
    $keys = @($Found | Where-Object { $_.Kind -eq 'Registry' })
    foreach ($k in $keys) { Remove-Item -LiteralPath $k.Target -Recurse -Force -ErrorAction SilentlyContinue }
    if ($keys.Count -gt 0) {
        $gone = @($keys | Where-Object { -not (Test-Path -LiteralPath $_.Target) }).Count
        Write-Step 'Registry' ('{0} of {1} keys removed' -f $gone, $keys.Count)
    }

    # 7) Optional: undo the network block added during containment.
    if ($AlsoUnblock) { Remove-ContainmentBlock }
}

# --- Main ---------------------------------------------------------------------------
function Invoke-PCAppStoreTool {
    param([switch]$Remove, [switch]$AlsoUnblock)
    Write-Host ''
    Write-Host ('  PC App Store Detector & Remover  v{0}' -f $ToolVersion)
    Write-Rule
    $found = @(Find-PCAppStore)
    if ($found.Count -eq 0) {
        Write-Host '  [OK] No trace of PC App Store on this computer.' -ForegroundColor Green
        Write-Rule
        return 0
    }
    Write-Host ('  [!] PC App Store found ({0}):' -f $Publisher) -ForegroundColor Yellow
    Write-Finding -Item $found
    Write-Rule
    if (-not $Remove) {
        Write-Host '  Nothing was changed. To remove it, open PowerShell as Administrator and run:'
        Write-Host '  powershell -ExecutionPolicy Bypass -File .\PCAppStore-Detector-Remover.ps1 -Remove'
        Write-Rule
        return 1
    }
    if (-not (Test-IsAdmin)) {
        Write-Host '  [X] -Remove needs Administrator: right-click PowerShell > Run as administrator.' -ForegroundColor Red
        Write-Rule
        return 2
    }
    Write-Host '  Removing:'
    Remove-PCAppStore -Found $found -AlsoUnblock:$AlsoUnblock
    Write-Rule
    Write-Host '  Scanning again...'
    $left = @(Find-PCAppStore)
    if ($left.Count -eq 0) {
        Write-Host '  [OK] Verified: no trace of PC App Store is left.' -ForegroundColor Green
        Write-Rule
        return 0
    }
    Write-Host '  [!] Still present:' -ForegroundColor Yellow
    Write-Finding -Item $left
    Write-Host '  Restart Windows and run -Remove again. If it remains, run it in Safe Mode.'
    Write-Rule
    return 3
}

# Dot-sourcing this file (". .\PCAppStore-Detector-Remover.ps1") only loads the
# functions above. tests\simulate.ps1 uses that to run them with stubs.
if ($MyInvocation.InvocationName -ne '.') {
    exit (Invoke-PCAppStoreTool -Remove:$Remove -AlsoUnblock:$AlsoUnblock)
}
