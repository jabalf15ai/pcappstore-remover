#Requires -Version 7.0
<#
    Simulated end-to-end test of PCAppStore-Detector-Remover.ps1
    (detect -> remove -> scan again) on PowerShell 7 - Linux, macOS or Windows.

    Windows-only commands are replaced by stubs, so the tool's own functions run
    unchanged against a simulated computer:

      captured  The state captured from a real infected machine: install folder
                with the five program files, service PcAppStoreSRV (Running, Auto)
                and three processes whose paths were hidden.
      full      captured + the registry keys and shortcuts documented by Trend
                Micro (PUA.Win64.PCAppStore.C), a startup entry and a scheduled
                task (synthetic), the containment blocks, and look-alike items
                that must NOT be touched.
      stubborn  full, but the service refuses to stop: the tool must report what
                is left (exit code 3) instead of claiming success.
      live      exactly what the live detect-only run found on the infected
                computer (tests/live-detect-result.txt): registry keys under
                WOW6432Node, three shortcuts, and the 5 containment firewall rules.

    Usage:  pwsh -File tests/simulate.ps1 [-SamplesDir <folder with the 5 .exe files>]

    Sample files are only copied and hashed - nothing is executed. Without
    -SamplesDir, placeholder files are used and hash/signature checks cannot match.
#>
[CmdletBinding()]
param(
    [string]$SamplesDir,
    [ValidateSet('all', 'detect', 'remove', 'full', 'stubborn', 'clean', 'no-admin', 'live-detect', 'live-remove')]
    [string]$Scenario = 'all'
)

$ErrorActionPreference = 'Stop'
$ToolPath = Join-Path (Split-Path -Parent $PSScriptRoot) 'PCAppStore-Detector-Remover.ps1'
$script:Pass = 0
$script:Fail = 0
Add-Type -AssemblyName System.Security.Cryptography.Pkcs

function Assert-That([string]$What, [bool]$Ok) {
    if ($Ok) { $script:Pass++; Write-Host "    PASS  $What" -ForegroundColor Green }
    else     { $script:Fail++; Write-Host "    FAIL  $What" -ForegroundColor Red }
}

# --- Simulated computer --------------------------------------------------------
function global:New-SimProc([string]$Name, [string]$Path, [int]$Id = 0) {
    if ($Id -eq 0) { $global:Sim.NextPid += 4; $Id = $global:Sim.NextPid }
    $global:Sim.Procs.Add([pscustomobject]@{ ProcessId = $Id; Name = $Name; ExecutablePath = $Path })
}
function global:Test-SimReg([string]$Path) { $Path -match '^HK(LM|CU):' }
function global:Get-SimValues([string]$Key) {
    $f = Join-Path $Key '.values.json'
    if (Microsoft.PowerShell.Management\Test-Path -LiteralPath $f) {
        Get-Content -LiteralPath $f -Raw | ConvertFrom-Json -AsHashtable
    } else { @{} }
}
function global:Set-SimValues([string]$Key, [hashtable]$Values) {
    New-Item -ItemType Directory -Force -Path $Key | Out-Null
    $Values | ConvertTo-Json | Set-Content -LiteralPath (Join-Path $Key '.values.json')
}

# --- Stubs for Windows-only commands (functions win over cmdlets) ---------------
function global:Get-CimInstance {
    [CmdletBinding()] param([string]$ClassName, [string]$Filter)
    if ($ClassName -eq 'Win32_Process') { return $global:Sim.Procs.ToArray() }
    if ($ClassName -eq 'Win32_Service' -and $global:Sim.Svc -and
        $Filter -match "Name='([^']+)'" -and $Matches[1] -eq $global:Sim.Svc.Name) { return $global:Sim.Svc }
}
function global:Invoke-CimMethod {
    [CmdletBinding()] param($InputObject, [string]$MethodName)
    # A service that is still running is only marked for deletion.
    if ($MethodName -eq 'Delete' -and $global:Sim.Svc -and $global:Sim.Svc.State -ne 'Running') { $global:Sim.Svc = $null }
    [pscustomobject]@{ ReturnValue = 0 }
}
function global:Stop-Service {
    [CmdletBinding()] param([string]$Name, [switch]$Force)
    if ($global:Sim.Svc -and -not $global:Sim.Stubborn) { $global:Sim.Svc.State = 'Stopped' }
}
function global:Set-Service {
    [CmdletBinding()] param([string]$Name, [string]$StartupType)
    if ($global:Sim.Svc) { $global:Sim.Svc.StartMode = $StartupType }
}
function global:Get-Process {
    [CmdletBinding()] param([int]$Id)
    $p = $global:Sim.Procs | Where-Object ProcessId -eq $Id | Select-Object -First 1
    if ($p) { [pscustomobject]@{ Id = $Id; Path = $p.ExecutablePath } }
}
function global:Stop-Process {
    [CmdletBinding()] param([int]$Id, [switch]$Force)
    $v = $global:Sim.Procs | Where-Object ProcessId -eq $Id | Select-Object -First 1
    if (-not $v) { return }
    [void]$global:Sim.Procs.Remove($v)
    # Simulated behaviour: Watchdog restarts PCAppStore; a running service restarts Watchdog.
    if ($v.Name -eq 'PCAppStore.exe' -and ($global:Sim.Procs | Where-Object Name -eq 'Watchdog.exe')) {
        New-SimProc 'PCAppStore.exe' ''; $global:Sim.Restarts++
    }
    if ($v.Name -eq 'Watchdog.exe' -and $global:Sim.Svc -and $global:Sim.Svc.State -eq 'Running') {
        New-SimProc 'Watchdog.exe' ''; $global:Sim.Restarts++
    }
}
function global:Start-Sleep { [CmdletBinding()] param([int]$Milliseconds, [int]$Seconds) }
function global:Remove-Item {
    [CmdletBinding()] param([string]$LiteralPath, [switch]$Recurse, [switch]$Force)
    # Running programs keep their files locked, as on Windows.
    $inst = Join-Path ${env:ProgramFiles(x86)} 'PCAppStore'
    $busy = @($global:Sim.Procs | Where-Object { $_.Name -match 'PCAppStore|Watchdog' }).Count -gt 0
    if ($busy -and $LiteralPath.StartsWith($inst)) { Write-Error 'The process cannot access the file because it is being used by another process.'; return }
    Microsoft.PowerShell.Management\Remove-Item -LiteralPath $LiteralPath -Recurse:$Recurse -Force:$Force
}
function global:Get-AuthenticodeSignature {
    [CmdletBinding()] param([string]$LiteralPath)
    # Reads the real signer certificate from the file's Authenticode block (no trust check).
    $b = [IO.File]::ReadAllBytes($LiteralPath)
    $none = [pscustomobject]@{ SignerCertificate = $null }
    if ($b.Length -lt 0x40 -or $b[0] -ne 0x4D -or $b[1] -ne 0x5A) { return $none }
    $opt  = [BitConverter]::ToInt32($b, 0x3C) + 24
    $dirs = $opt + $(if ([BitConverter]::ToUInt16($b, $opt) -eq 0x20B) { 112 } else { 96 })
    $off  = [BitConverter]::ToInt32($b, $dirs + 32)
    $size = [BitConverter]::ToInt32($b, $dirs + 36)
    if ($off -le 0 -or $size -le 8) { return $none }
    $len = [BitConverter]::ToInt32($b, $off)
    $pkcs = [byte[]]::new($len - 8); [Array]::Copy($b, $off + 8, $pkcs, 0, $len - 8)
    $cms = [System.Security.Cryptography.Pkcs.SignedCms]::new()
    $cms.Decode($pkcs)
    [pscustomobject]@{ SignerCertificate = $cms.SignerInfos[0].Certificate }
}
function global:Get-ScheduledTask { [CmdletBinding()] param() $global:Sim.Tasks.ToArray() }
function global:Unregister-ScheduledTask {
    [CmdletBinding(SupportsShouldProcess)] param([Parameter(ValueFromPipeline)]$InputObject)
    process {
        $t = $global:Sim.Tasks | Where-Object TaskName -eq $InputObject.TaskName | Select-Object -First 1
        if ($t) { [void]$global:Sim.Tasks.Remove($t) }
    }
}
function global:Get-NetFirewallRule {
    [CmdletBinding()] param([string]$DisplayName = '*')
    $global:Sim.Fw | Where-Object { $_.DisplayName -like $DisplayName }
}
function global:Remove-NetFirewallRule {
    [CmdletBinding()] param([string]$Name)
    $r = $global:Sim.Fw | Where-Object Name -eq $Name | Select-Object -First 1
    if ($r) { [void]$global:Sim.Fw.Remove($r) }
}
function global:Clear-DnsClientCache { [CmdletBinding()] param() }
function global:Get-Item {
    [CmdletBinding()] param([string]$LiteralPath)
    if (-not (Test-SimReg $LiteralPath)) { return Microsoft.PowerShell.Management\Get-Item -LiteralPath $LiteralPath }
    if (-not (Microsoft.PowerShell.Management\Test-Path -LiteralPath $LiteralPath)) { return }
    $o = [pscustomobject]@{ Values = (Get-SimValues $LiteralPath) }
    $o | Add-Member -MemberType ScriptMethod -Name GetValueNames -Value { @($this.Values.Keys) }
    $o | Add-Member -MemberType ScriptMethod -Name GetValue -Value { param($n) $this.Values[$n] }
    $o
}
function global:Get-ItemProperty {
    [CmdletBinding()] param([string]$LiteralPath, [string]$Name)
    if (-not (Test-SimReg $LiteralPath)) { return Microsoft.PowerShell.Management\Get-ItemProperty -LiteralPath $LiteralPath -Name $Name }
    $v = Get-SimValues $LiteralPath
    if ($Name -and $v.ContainsKey($Name)) { [pscustomobject]@{ $Name = $v[$Name] } }
}
function global:Remove-ItemProperty {
    [CmdletBinding()] param([string]$LiteralPath, [string]$Name)
    $v = Get-SimValues $LiteralPath; [void]$v.Remove($Name); Set-SimValues $LiteralPath $v
}

function New-SimComputer {
    param([ValidateSet('empty', 'captured', 'full', 'live')][string]$Kind, [switch]$Stubborn)
    $root = Join-Path ([IO.Path]::GetTempPath()) ('pcas-sim-' + [guid]::NewGuid().ToString('N').Substring(0, 8))
    $global:Sim = [pscustomobject]@{
        Root = $root; Svc = $null; NextPid = 30000; Restarts = 0; Stubborn = [bool]$Stubborn
        Procs = [Collections.Generic.List[object]]::new()
        Tasks = [Collections.Generic.List[object]]::new()
        Fw    = [Collections.Generic.List[object]]::new()
    }
    $u = Join-Path $root 'Users'
    $env:SystemRoot   = Join-Path $root 'Windows'
    [Environment]::SetEnvironmentVariable('ProgramFiles(x86)', (Join-Path $root 'Program Files (x86)'))
    $env:ProgramFiles = Join-Path $root 'Program Files'
    $env:ProgramW6432 = $env:ProgramFiles
    $env:ProgramData  = Join-Path $root 'ProgramData'
    $env:USERPROFILE  = Join-Path $u 'Hp'
    $env:HOME         = $env:USERPROFILE
    $env:APPDATA      = Join-Path $u 'Hp/AppData/Roaming'
    $env:LOCALAPPDATA = Join-Path $u 'Hp/AppData/Local'
    $env:PUBLIC       = Join-Path $u 'Public'
    $env:XDG_DESKTOP_DIR = Join-Path $u 'Hp/OneDrive/Desktop'   # OneDrive desktop, as on the captured machine
    $hosts = Join-Path $env:SystemRoot 'System32/drivers/etc/hosts'
    foreach ($d in $env:ProgramFiles, ${env:ProgramFiles(x86)}, $env:ProgramData, $env:APPDATA, $env:LOCALAPPDATA,
                   (Join-Path $env:PUBLIC 'Desktop'), $env:XDG_DESKTOP_DIR, (Split-Path $hosts)) {
        New-Item -ItemType Directory -Force -Path $d | Out-Null
    }
    foreach ($h in 'HKLM', 'HKCU') {
        $hr = Join-Path $root "Registry/$h"
        New-Item -ItemType Directory -Force -Path $hr | Out-Null
        if (Get-PSDrive -Name $h -ErrorAction SilentlyContinue) { Remove-PSDrive -Name $h -Force }
        New-PSDrive -Name $h -PSProvider FileSystem -Root $hr -Scope Global | Out-Null
    }
    foreach ($k in 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Run', 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run',
                   'HKLM:\SOFTWARE\Microsoft\Windows\Windows Error Reporting\LocalDumps') {
        New-Item -ItemType Directory -Force -Path $k | Out-Null
    }
    Set-Content -LiteralPath $hosts -Value @('# hosts file', '127.0.0.1 localhost')
    if ($Kind -eq 'empty') { return }

    # Captured state of the real machine.
    $inst = Join-Path ${env:ProgramFiles(x86)} 'PCAppStore'
    foreach ($d in 'UserData/Hp/EBWebView/Default', 'cache') { New-Item -ItemType Directory -Force -Path (Join-Path $inst $d) | Out-Null }
    foreach ($n in 'AutoUpdater.exe', 'PCAppStore.exe', 'PCAppStoreSRV.exe', 'Uninstaller.exe', 'Watchdog.exe') {
        $src = $null
        if ($SamplesDir) { $src = Get-ChildItem -LiteralPath $SamplesDir -File | Where-Object { $_.Name -like "*$n" } | Select-Object -First 1 }
        if ($src) { Copy-Item -LiteralPath $src.FullName -Destination (Join-Path $inst $n) }
        else { Set-Content -LiteralPath (Join-Path $inst $n) -Value 'placeholder' }
    }
    foreach ($n in 'ReadMe.txt', 'Microsoft.Management.Deployment.dll', 'UserData/Hp/EBWebView/Default/History', 'cache/data_0') {
        Set-Content -LiteralPath (Join-Path $inst $n) -Value 'x'
    }
    $global:Sim.Svc = [pscustomobject]@{ Name = 'PcAppStoreSRV'; State = 'Running'; StartMode = 'Auto' }
    New-SimProc 'PCAppStoreSRV.exe' '' 7388    # PIDs and hidden paths as captured
    New-SimProc 'PCAppStore.exe' '' 12052
    New-SimProc 'Watchdog.exe' '' 12108
    if ($Kind -eq 'captured') { return }

    if ($Kind -eq 'live') {
        # Exactly what the live detect-only run found (tests/live-detect-result.txt).
        Set-SimValues 'HKCU:\Software\PCAppStore' @{ status = 0; IsRoot = 1 }
        Set-SimValues 'HKLM:\SOFTWARE\WOW6432Node\PCAppStore' @{ InstallPath = $inst }
        Set-SimValues 'HKLM:\SOFTWARE\Classes\PcAppStore\shell\open\command' @{ command = 'PCAppStore.exe /src=custom_protocol' }
        Set-SimValues 'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\PCAppStore' @{ DisplayName = 'PC App Store' }
        $menuU = Join-Path $env:APPDATA 'Microsoft/Windows/Start Menu/Programs'
        $menuC = Join-Path $env:ProgramData 'Microsoft/Windows/Start Menu/Programs'
        New-Item -ItemType Directory -Force -Path $menuU, $menuC | Out-Null
        foreach ($l in (Join-Path $menuU 'PC App Store.lnk'), (Join-Path $menuC 'PC App Store.lnk'),
                       (Join-Path $env:XDG_DESKTOP_DIR 'PC App Store.lnk')) {
            Set-Content -LiteralPath $l -Value 'lnk'
        }
        foreach ($n in 'PCAppStore.exe', 'PCAppStoreSRV.exe', 'Watchdog.exe', 'AutoUpdater.exe', 'Uninstaller.exe') {
            $global:Sim.Fw.Add([pscustomobject]@{ Name = [guid]::NewGuid().ToString(); DisplayName = "Block PCAppStore - $n"; Action = 'Block' })
        }
        return
    }

    # Registry keys and shortcuts documented by Trend Micro (PUA.Win64.PCAppStore.C).
    Set-SimValues 'HKLM:\SOFTWARE\PCAppStore' @{ InstallPath = $inst }
    Set-SimValues 'HKCU:\Software\PCAppStore' @{ status = 0; IsRoot = 1 }
    Set-SimValues 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\PCAppStore' @{ DisplayName = 'PC App Store' }
    Set-SimValues 'HKLM:\SOFTWARE\Classes\PcAppStore\shell\open\command' @{ command = 'PCAppStore.exe /src=custom_protocol' }
    foreach ($e in 'AutoUpdater.exe', 'PCAppStore.exe', 'PcAppStoreSRV.exe', 'Watchdog.exe') {
        Set-SimValues "HKLM:\SOFTWARE\Microsoft\Windows\Windows Error Reporting\LocalDumps\$e" @{ DumpFolder = "$inst\Errors"; DumpCount = 20 }
    }
    $menuU = Join-Path $env:APPDATA 'Microsoft/Windows/Start Menu/Programs'
    $menuC = Join-Path $env:ProgramData 'Microsoft/Windows/Start Menu/Programs'
    New-Item -ItemType Directory -Force -Path (Join-Path $menuU 'Startup'), $menuC | Out-Null
    foreach ($l in (Join-Path $menuU 'PC App Store.lnk'), (Join-Path $menuC 'PC App Store.lnk'),
                   (Join-Path $env:XDG_DESKTOP_DIR 'PC App Store.lnk'), (Join-Path $menuU 'Startup/PC App Store.lnk')) {
        Set-Content -LiteralPath $l -Value 'lnk'
    }
    # Synthetic (Trend Micro lists none) - exercises the startup-entry and task code.
    Set-SimValues 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run' @{ PcAppStore = "`"$inst\PCAppStore.exe`" /autostart"; OneDrive = 'OneDrive.exe /background' }
    $global:Sim.Tasks.Add([pscustomobject]@{ TaskName = 'PcAppStoreUpdater'; TaskPath = '\'; Actions = @([pscustomobject]@{ Execute = "$inst\AutoUpdater.exe" }) })
    # Containment blocks added earlier.
    foreach ($n in 'PCAppStore.exe', 'PCAppStoreSRV.exe', 'Watchdog.exe', 'AutoUpdater.exe', 'Uninstaller.exe') {
        $global:Sim.Fw.Add([pscustomobject]@{ Name = [guid]::NewGuid().ToString(); DisplayName = "Block PCAppStore - $n"; Action = 'Block' })
    }
    Add-Content -LiteralPath $hosts -Value @('# PCAppStore containment', '0.0.0.0 pcapp.store', '0.0.0.0 ev.pcapp.store',
                                             '0.0.0.0 d74queuslupub.cloudfront.net', '0.0.0.0 ads.example.com')
    # Look-alikes that must NOT be touched.
    New-SimProc 'AutoUpdater.exe' (Join-Path $env:ProgramFiles 'OtherVendor/AutoUpdater.exe') 4444
    Set-SimValues 'HKLM:\SOFTWARE\Microsoft\Windows\Windows Error Reporting\LocalDumps\Updater.exe' @{ DumpFolder = 'C:\CrashDumps' }
    Set-Content -LiteralPath (Join-Path $env:XDG_DESKTOP_DIR 'Paint.lnk') -Value 'lnk'
    $global:Sim.Tasks.Add([pscustomobject]@{ TaskName = 'MicrosoftEdgeUpdateTaskMachineCore'; TaskPath = '\'; Actions = @([pscustomobject]@{ Execute = 'MicrosoftEdgeUpdate.exe' }) })
    $global:Sim.Fw.Add([pscustomobject]@{ Name = 'RDP-In'; DisplayName = 'Remote Desktop - User Mode (TCP-In)'; Action = 'Allow' })
    $global:Sim.Fw.Add([pscustomobject]@{ Name = 'Telemetry'; DisplayName = 'Block Telemetry'; Action = 'Block' })
}

function Invoke-Scenario {
    param([string]$Title, [string]$Kind, [switch]$DoRemove, [switch]$DoUnblock, [switch]$AsAdmin,
          [switch]$Stubborn, [scriptblock]$Checks)
    Write-Host ''
    Write-Host ('=' * 72)
    Write-Host "  SCENARIO: $Title"
    Write-Host ('=' * 72)
    New-SimComputer -Kind $Kind -Stubborn:$Stubborn
    . $ToolPath                                 # loads the tool's functions only
    if ($AsAdmin) { function Test-IsAdmin { $true } }
    $code = Invoke-PCAppStoreTool -Remove:$DoRemove -AlsoUnblock:$DoUnblock
    Assert-That 'tool returns a single exit code' ($code -is [int])
    & $Checks $code
    Microsoft.PowerShell.Management\Remove-Item -LiteralPath $global:Sim.Root -Recurse -Force
}

function Get-Inst { Join-Path ${env:ProgramFiles(x86)} 'PCAppStore' }
function Get-SimHosts { Get-Content -LiteralPath (Join-Path $env:SystemRoot 'System32/drivers/etc/hosts') }
$haveSamples = [bool]$SamplesDir
$script:LiveKeys = 'HKCU:\Software\PCAppStore', 'HKLM:\SOFTWARE\WOW6432Node\PCAppStore', 'HKLM:\SOFTWARE\Classes\PcAppStore',
                   'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\PCAppStore'

if ($Scenario -in 'all', 'detect') {
    Invoke-Scenario 'detect only - captured machine' -Kind captured -Checks {
        param($code)
        Assert-That 'exit code 1 (found, nothing changed)' ($code -eq 1)
        Assert-That 'folder still there' (Test-Path (Get-Inst))
        Assert-That 'service still running' ($global:Sim.Svc.State -eq 'Running')
        Assert-That '3 processes still running' ($global:Sim.Procs.Count -eq 3)
    }
}
if ($Scenario -in 'all', 'remove') {
    Invoke-Scenario 'remove - captured machine (Administrator)' -Kind captured -DoRemove -AsAdmin -Checks {
        param($code)
        Assert-That 'exit code 0 (removal verified)' ($code -eq 0)
        Assert-That 'folder removed' (-not (Test-Path (Get-Inst)))
        Assert-That 'service deleted' ($null -eq $global:Sim.Svc)
        Assert-That 'no process left' ($global:Sim.Procs.Count -eq 0)
        Assert-That 'Watchdog got no chance to restart anything' ($global:Sim.Restarts -eq 0)
    }
}
if ($Scenario -in 'all', 'full') {
    Invoke-Scenario 'remove + unblock - full documented footprint (Administrator)' -Kind full -DoRemove -DoUnblock -AsAdmin -Checks {
        param($code)
        Assert-That 'exit code 0 (removal verified)' ($code -eq 0)
        Assert-That 'folder removed' (-not (Test-Path (Get-Inst)))
        Assert-That 'service deleted' ($null -eq $global:Sim.Svc)
        $keys = 'HKLM:\SOFTWARE\PCAppStore', 'HKCU:\Software\PCAppStore', 'HKLM:\SOFTWARE\Classes\PcAppStore',
                'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\PCAppStore',
                'HKLM:\SOFTWARE\Microsoft\Windows\Windows Error Reporting\LocalDumps\PCAppStore.exe',
                'HKLM:\SOFTWARE\Microsoft\Windows\Windows Error Reporting\LocalDumps\AutoUpdater.exe'
        Assert-That 'program registry keys removed' (@($keys | Where-Object { Test-Path $_ }).Count -eq 0)
        Assert-That 'startup entry removed' (-not (Get-SimValues 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run').ContainsKey('PcAppStore'))
        Assert-That 'program shortcuts removed (4)' (@(Get-ChildItem -LiteralPath $global:Sim.Root -Recurse -Filter 'PC App Store.lnk').Count -eq 0)
        Assert-That 'program task removed' (-not ($global:Sim.Tasks | Where-Object TaskName -eq 'PcAppStoreUpdater'))
        Assert-That 'containment firewall rules removed (5)' (@($global:Sim.Fw | Where-Object DisplayName -like '*PCAppStore*').Count -eq 0)
        $h = Get-SimHosts
        Assert-That 'containment hosts lines removed' (-not ($h -match 'pcapp\.store|cloudfront|PCAppStore'))
        # Look-alikes: must be untouched.
        Assert-That 'KEPT: other vendor AutoUpdater.exe process' ([bool]($global:Sim.Procs | Where-Object ProcessId -eq 4444))
        Assert-That 'KEPT: other crash-dump key (Updater.exe)' (Test-Path 'HKLM:\SOFTWARE\Microsoft\Windows\Windows Error Reporting\LocalDumps\Updater.exe')
        Assert-That 'KEPT: OneDrive startup entry' ((Get-SimValues 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run').ContainsKey('OneDrive'))
        Assert-That 'KEPT: Paint.lnk on the desktop' (Test-Path (Join-Path $env:XDG_DESKTOP_DIR 'Paint.lnk'))
        Assert-That 'KEPT: Edge update task' ([bool]($global:Sim.Tasks | Where-Object TaskName -eq 'MicrosoftEdgeUpdateTaskMachineCore'))
        Assert-That 'KEPT: unrelated firewall rules (2)' (@($global:Sim.Fw).Count -eq 2)
        Assert-That 'KEPT: unrelated hosts lines' (($h -contains '127.0.0.1 localhost') -and ($h -contains '0.0.0.0 ads.example.com'))
    }
}
if ($Scenario -in 'all', 'stubborn') {
    Invoke-Scenario 'remove - service refuses to stop (Administrator)' -Kind full -DoRemove -AsAdmin -Stubborn -Checks {
        param($code)
        Assert-That 'exit code 3 (reports what is left, no false success)' ($code -eq 3)
        Assert-That 'service still present (marked, not deleted)' ($null -ne $global:Sim.Svc)
        Assert-That 'locked folder reported, not claimed removed' (Test-Path (Get-Inst))
    }
}
if ($Scenario -in 'all', 'clean') {
    Invoke-Scenario 'clean computer' -Kind empty -Checks {
        param($code)
        Assert-That 'exit code 0 (nothing found)' ($code -eq 0)
    }
}
if ($Scenario -in 'all', 'no-admin') {
    Invoke-Scenario '-Remove without Administrator' -Kind captured -DoRemove -Checks {
        param($code)
        Assert-That 'exit code 2 (needs Administrator)' ($code -eq 2)
        Assert-That 'nothing changed' ((Test-Path (Get-Inst)) -and $global:Sim.Procs.Count -eq 3)
    }
}
if ($Scenario -in 'all', 'live-detect') {
    Invoke-Scenario 'detect only - copy of the live-tested computer' -Kind live -Checks {
        param($code)
        Assert-That 'exit code 1 (found, nothing changed)' ($code -eq 1)
        Assert-That 'nothing changed (folder, service, 4 keys, 3 shortcuts)' ((Test-Path (Get-Inst)) -and
            $global:Sim.Svc.State -eq 'Running' -and @($script:LiveKeys | Where-Object { Test-Path $_ }).Count -eq 4 -and
            @(Get-ChildItem -LiteralPath $global:Sim.Root -Recurse -Filter 'PC App Store.lnk').Count -eq 3)
    }
}
if ($Scenario -in 'all', 'live-remove') {
    Invoke-Scenario 'remove - copy of the live-tested computer (Administrator)' -Kind live -DoRemove -AsAdmin -Checks {
        param($code)
        Assert-That 'exit code 0 (removal verified)' ($code -eq 0)
        Assert-That 'folder removed' (-not (Test-Path (Get-Inst)))
        Assert-That 'service deleted' ($null -eq $global:Sim.Svc)
        Assert-That 'no process left' ($global:Sim.Procs.Count -eq 0)
        Assert-That 'registry keys removed (4, including WOW6432Node)' (@($script:LiveKeys | Where-Object { Test-Path $_ }).Count -eq 0)
        Assert-That 'shortcuts removed (3)' (@(Get-ChildItem -LiteralPath $global:Sim.Root -Recurse -Filter 'PC App Store.lnk').Count -eq 0)
        Assert-That 'KEPT: containment firewall rules (5) - removed only with -AlsoUnblock' (@($global:Sim.Fw | Where-Object DisplayName -like '*PCAppStore*').Count -eq 5)
    }
}

Write-Host ''
Write-Host ('  RESULT: {0} passed, {1} failed{2}' -f $script:Pass, $script:Fail,
    $(if ($haveSamples) { '' } else { '  (no -SamplesDir: placeholder files)' }))
exit [int]($script:Fail -gt 0)
