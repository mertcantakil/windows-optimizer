# Reads, backs up, applies and undoes settings. Contains no interface code.

$script:BackupDir = Join-Path $env:LOCALAPPDATA 'FreshWindowsSetup'
$script:Lang = 'en'

# --- Language ---------------------------------------------------------------

function T($English, $Turkish) { if ($script:Lang -eq 'tr') { $Turkish } else { $English } }

function Get-LanguagePath { Join-Path $script:BackupDir 'language.txt' }

function Read-Language {
    $path = Get-LanguagePath
    if ((Test-Path -LiteralPath $path) -and [IO.File]::ReadAllText($path).Trim() -eq 'tr') { 'tr' } else { 'en' }
}

function Save-Language($Language) {
    $script:Lang = $Language
    [void][IO.Directory]::CreateDirectory($script:BackupDir)
    [IO.File]::WriteAllText((Get-LanguagePath), $Language)
}

# Earlier versions used another folder. Its backups are copied so that old changes can still be undone.
function Import-OldBackup($OldDir = (Join-Path $env:LOCALAPPDATA 'CS2FaceitOptimizer')) {
    foreach ($name in 'backup.json', 'removed-apps.json') {
        $old = Join-Path $OldDir $name; $new = Join-Path $script:BackupDir $name
        if ((Test-Path -LiteralPath $old) -and -not (Test-Path -LiteralPath $new)) {
            [void][IO.Directory]::CreateDirectory($script:BackupDir)
            Copy-Item -LiteralPath $old -Destination $new
        }
    }
}

$script:HighPerformance = '8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c'
$script:Balanced        = '381b4222-f694-41f0-9685-ff5bb260df2e'
$script:BestPerformance = 'ded574b5-45a0-4f42-8737-46345c09c238'
$script:CpuSubgroup     = '54533251-82be-4824-96c1-47b60b740d00'
$script:CpuMinimum      = '893dee8e-2bef-41e0-89c6-b55d0929964c'
$script:UsbSubgroup     = '2a737441-1930-4402-8d77-b2bebba308a3'
$script:UsbSuspend      = '48e6b7a6-50f5-4782-a5d4-53bb8f07e226'

# --- Registry ---------------------------------------------------------------

function Open-RegKey($Path, [switch]$Write) {
    $hive, $sub = $Path -split '\\', 2
    $root = switch ($hive) {
        'HKCU' { [Microsoft.Win32.Registry]::CurrentUser }
        'HKLM' { [Microsoft.Win32.Registry]::LocalMachine }
        default { throw "Unsupported registry path: $Path" }
    }
    if ($Write) { $root.CreateSubKey($sub) } else { $root.OpenSubKey($sub) }
}

# Returns the first key in the path that does not exist, so that undo can remove the empty keys we created.
function Get-MissingKey($Path) {
    $parts = $Path -split '\\'
    for ($i = 1; $i -lt $parts.Count; $i++) {
        $current = $parts[0..$i] -join '\'
        $key = Open-RegKey $current
        if (-not $key) { return $current }
        $key.Close()
    }
}

function Remove-EmptyKeys($Path, $Top) {
    while ($Path.Length -ge $Top.Length) {
        $key = Open-RegKey $Path
        if ($key) {
            $empty = $key.ValueCount -eq 0 -and $key.SubKeyCount -eq 0
            $key.Close()
            if (-not $empty) { return }
            $parent = Open-RegKey (Split-Path $Path) -Write
            try { $parent.DeleteSubKey((Split-Path $Path -Leaf), $false) } finally { $parent.Close() }
        }
        $Path = Split-Path $Path
    }
}

# --- powercfg --------------------------------------------------------------

function Invoke-PowerCfg([string[]]$Arguments) {
    $out = & "$env:SystemRoot\System32\powercfg.exe" @Arguments
    if ($LASTEXITCODE -ne 0) { throw "powercfg $($Arguments -join ' ') $(T 'failed' 'başarısız oldu') ($LASTEXITCODE)." }
    $out -join "`n"
}

function Get-ActiveScheme {
    $text = Invoke-PowerCfg '/getactivescheme'
    if ($text -notmatch '[0-9a-fA-F]{8}(-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}') { throw (T 'The active power plan could not be read.' 'Etkin güç planı okunamadı.') }
    $Matches[0].ToLowerInvariant()
}

function Get-PowerIndex($Scheme, $Sub, $Setting) {
    # The output is localized; the last two hexadecimal values are always the plugged-in and battery values.
    $found = [regex]::Matches((Invoke-PowerCfg '/query', $Scheme, $Sub, $Setting), '0x[0-9a-fA-F]{8}')
    if ($found.Count -lt 2) { return $null }
    [Convert]::ToInt32($found[$found.Count - 2].Value, 16)
}

# The Windows 11 "Power mode" sits on top of the Balanced plan and does not show in the plan name.
# Copied plans can have any id, so the minimum processor state is checked instead of the name.
function Test-PerformancePower {
    $scheme = Get-ActiveScheme
    if ($scheme -eq $script:HighPerformance) { return $true }
    if ($scheme -eq $script:Balanced) {
        $mode = Read-Target @{ Kind = 'Reg'; Path = 'HKLM\SYSTEM\CurrentControlSet\Control\Power\User\PowerSchemes'; Name = 'ActiveOverlayAcPowerScheme' }
        return ([string]$mode.Value -eq $script:BestPerformance)
    }
    try { (Get-PowerIndex $scheme $script:CpuSubgroup $script:CpuMinimum) -eq 100 } catch { $false }
}

# The live state of GPU scheduling. Windows may have it on by default even without a registry value.
function Get-HagsEnabled {
    if (-not ('OptimizerGpu' -as [type])) {
        Add-Type -TypeDefinition @"
using System;
using System.Runtime.InteropServices;
public static class OptimizerGpu {
    [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)]
    struct OpenAdapter { [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 32)] public string Name; public uint Adapter; public uint LuidLow; public int LuidHigh; public uint Source; }
    [StructLayout(LayoutKind.Sequential)]
    struct QueryInfo { public uint Adapter; public uint Type; public IntPtr Data; public uint Size; }
    [DllImport("gdi32.dll")] static extern int D3DKMTOpenAdapterFromGdiDisplayName(ref OpenAdapter o);
    [DllImport("gdi32.dll")] static extern int D3DKMTQueryAdapterInfo(ref QueryInfo q);
    [DllImport("gdi32.dll")] static extern int D3DKMTCloseAdapter(ref uint adapter);
    // Returns -1 if it could not be read, otherwise bit 0 = supported, bit 1 = enabled.
    public static int SchedulingCaps() {
        for (int i = 1; i <= 8; i++) {
            var o = new OpenAdapter { Name = @"\\.\DISPLAY" + i };
            if (D3DKMTOpenAdapterFromGdiDisplayName(ref o) != 0) continue;
            IntPtr data = Marshal.AllocHGlobal(4);
            try {
                Marshal.WriteInt32(data, 0);
                var q = new QueryInfo { Adapter = o.Adapter, Type = 70, Data = data, Size = 4 };
                if (D3DKMTQueryAdapterInfo(ref q) == 0) return Marshal.ReadInt32(data);
            } finally { Marshal.FreeHGlobal(data); D3DKMTCloseAdapter(ref o.Adapter); }
        }
        return -1;
    }
}
"@
    }
    $caps = [OptimizerGpu]::SchedulingCaps()
    $caps -ge 0 -and ($caps -band 2) -ne 0
}

# --- Targets ----------------------------------------------------------------

# Returns the current state of a target in a form that can be restored.
function Read-Target($Target) {
    switch ($Target.Kind) {
        'Reg' {
            $r = [ordered]@{ Kind = 'Reg'; Path = $Target.Path; Name = $Target.Name; Existed = $false; Value = $null; Type = $null; MissingFrom = $null }
            $key = Open-RegKey $Target.Path
            if (-not $key) { $r.MissingFrom = Get-MissingKey $Target.Path }
            if ($key) {
                try {
                    if ($key.GetValueNames() -contains $Target.Name) {
                        $r.Existed = $true
                        $r.Value = $key.GetValue($Target.Name, $null, 'DoNotExpandEnvironmentNames')
                        $r.Type = [string]$key.GetValueKind($Target.Name)
                    }
                } finally { $key.Close() }
            }
            $r
        }
        'Plan' { [ordered]@{ Kind = 'Plan'; Existed = $true; Value = Get-ActiveScheme } }
        'PowerIndex' {
            $scheme = if ($Target.Scheme) { $Target.Scheme } else { Get-ActiveScheme }
            $value = Get-PowerIndex $scheme $Target.Sub $Target.Setting
            [ordered]@{ Kind = 'PowerIndex'; Scheme = $scheme; Sub = $Target.Sub; Setting = $Target.Setting; Existed = ($null -ne $value); Value = $value }
        }
    }
}

# Writes a saved or wanted state to the system.
function Write-Target($State) {
    switch ($State.Kind) {
        'Reg' {
            $key = Open-RegKey $State.Path -Write
            try { $key.SetValue($State.Name, $State.Value, [Microsoft.Win32.RegistryValueKind]$State.Type) } finally { $key.Close() }
        }
        'Plan' { [void](Invoke-PowerCfg '/setactive', $State.Value) }
        'PowerIndex' {
            [void](Invoke-PowerCfg '/setacvalueindex', $State.Scheme, $State.Sub, $State.Setting, ([string]$State.Value))
            if ((Get-ActiveScheme) -eq $State.Scheme) { [void](Invoke-PowerCfg '/setactive', $State.Scheme) }
        }
    }
}

function Restore-Target($State) {
    if ($State.Kind -eq 'Reg' -and -not $State.Existed) {
        $key = Open-RegKey $State.Path
        if ($key) {
            $key.Close()
            $key = Open-RegKey $State.Path -Write
            try { $key.DeleteValue($State.Name, $false) } finally { $key.Close() }
            if ($State.MissingFrom) { Remove-EmptyKeys $State.Path $State.MissingFrom }
        }
    } else {
        Write-Target $State
    }
    $now = Read-Target $State
    if ($now.Existed -ne $State.Existed -or [string]$now.Value -ne [string]$State.Value) {
        throw "$(T 'The previous value could not be restored' 'Eski değer geri yüklenemedi'): $(Get-TargetLabel $State)"
    }
}

function Test-Target($Target) {
    if ($Target.Kind -eq 'Plan') { return (Test-PerformancePower) }
    $now = Read-Target $Target
    if (-not $now.Existed) { return [bool]$Target.DefaultIsOptimal }
    [string]$now.Value -eq [string]$Target.Value
}

function Get-TargetLabel($Target) {
    switch ($Target.Kind) {
        'Reg' {
            if ($Target.Path -like '*\Services\*') { "$(Split-Path $Target.Path -Leaf) $(T 'startup type' 'başlangıç türü')" }
            elseif ($Target.Name) { $Target.Name } else { T '(default)' '(varsayılan)' }
        }
        'Plan' { T 'Active power plan' 'Etkin güç planı' }
        'PowerIndex' { T 'USB selective suspend' 'USB seçmeli askıya alma' }
    }
}

function Format-TargetValue($Target, $Value, $Existed = $true) {
    if (-not $Existed) { return (T '(not set)' '(ayarlanmamış)') }
    if ($Target.Kind -eq 'Plan') {
        $names = @{
            '8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c' = T 'High performance' 'Yüksek performans'
            '381b4222-f694-41f0-9685-ff5bb260df2e' = T 'Balanced' 'Dengeli'
            'a1841308-3541-4fab-bc81-f71556f20b4a' = T 'Power saver' 'Güç tasarrufu'
        }
        if ($names[$Value]) { return $names[$Value] } else { return "$(T 'Custom plan' 'Özel plan') ($Value)" }
    }
    if ($Target.Kind -eq 'PowerIndex') { if ([int]$Value -eq 0) { return (T 'Off' 'Kapalı') } else { return (T 'On' 'Açık') } }
    if ($Target.Path -like '*\Services\*') {
        switch ([int]$Value) { 2 { return (T 'Automatic' 'Otomatik') } 3 { return (T 'Manual' 'El ile') } 4 { return (T 'Disabled' 'Devre dışı') } }
    }
    if ([string]$Value -eq '') { return (T '(empty)' '(boş)') }
    [string]$Value
}

# --- Backup file ------------------------------------------------------------

function Get-BackupPath { Join-Path $script:BackupDir 'backup.json' }

function Get-TargetKey($State) {
    @($State.Kind, $State.Path, $State.Name, $State.Scheme, $State.Sub, $State.Setting) -join '|'
}

function Read-Backup {
    $data = [ordered]@{}
    $path = Get-BackupPath
    if (Test-Path -LiteralPath $path) {
        $json = [IO.File]::ReadAllText($path) | ConvertFrom-Json
        foreach ($p in $json.PSObject.Properties) { $data[$p.Name] = @($p.Value) }
    }
    $data
}

function Save-Backup($Data) {
    [void][IO.Directory]::CreateDirectory($script:BackupDir)
    $path = Get-BackupPath
    $temp = "$path.tmp"
    [IO.File]::WriteAllText($temp, (ConvertTo-Json $Data -Depth 6))
    Move-Item -LiteralPath $temp -Destination $path -Force
}

# --- Settings ---------------------------------------------------------------

function Test-Setting($Setting) {
    foreach ($t in $Setting.Targets) { if (-not (Test-Target $t)) { return $false } }
    $true
}

function Get-SettingPreview($Setting) {
    foreach ($t in $Setting.Targets) {
        if (Test-Target $t) { continue }
        $now = Read-Target $t
        '{0}:  {1}  →  {2}' -f (Get-TargetLabel $t), (Format-TargetValue $t $now.Value $now.Existed), (Format-TargetValue $t $t.Value)
    }
}

function Invoke-AfterHook($Setting) {
    if ($Setting.After -eq 'Mouse') { Update-MouseParameters }
}

function Invoke-Setting($Setting) {
    $backup = Read-Backup
    $saved = @($backup[$Setting.Id] | Where-Object { $_ })
    $known = @($saved | ForEach-Object { Get-TargetKey $_ })

    # The first value is kept: an existing backup of the same target is never overwritten.
    foreach ($t in $Setting.Targets) {
        $now = Read-Target $t
        if ($now.Kind -eq 'PowerIndex' -and -not $now.Existed) { throw (T 'This power plan has no USB setting.' 'Bu güç planında USB ayarı bulunamadı.') }
        if ($known -notcontains (Get-TargetKey $now)) { $saved += [pscustomobject]$now }
    }
    $backup[$Setting.Id] = $saved
    Save-Backup $backup

    foreach ($t in $Setting.Targets) {
        $want = Read-Target $t
        $want.Value = $t.Value
        if ($t.Kind -eq 'Reg') { $want.Type = $t.Type }
        Write-Target $want
        if (-not (Test-Target $t)) { throw "$(T 'The value could not be written' 'Değer yazılamadı'): $(Get-TargetLabel $t)" }
    }
    Invoke-AfterHook $Setting
}

function Undo-Setting($Setting) {
    $backup = Read-Backup
    if (-not $backup.Contains($Setting.Id)) { return }
    foreach ($s in $backup[$Setting.Id]) { Restore-Target $s }
    Invoke-AfterHook $Setting
    $backup.Remove($Setting.Id)
    Save-Backup $backup
}

# Applies the mouse values without signing out.
function Update-MouseParameters {
    if (-not ('OptimizerNative' -as [type])) {
        Add-Type -TypeDefinition @'
using System.Runtime.InteropServices;
public static class OptimizerNative {
    [DllImport("user32.dll", SetLastError = true)]
    public static extern bool SystemParametersInfo(uint action, uint param, int[] values, uint flags);
}
'@
    }
    $values = foreach ($n in 'MouseThreshold1', 'MouseThreshold2', 'MouseSpeed') {
        [int](Read-Target @{ Kind = 'Reg'; Path = 'HKCU\Control Panel\Mouse'; Name = $n }).Value
    }
    [void][OptimizerNative]::SystemParametersInfo(4, 0, [int[]]$values, 2)
}

function Test-Administrator {
    $id = [Security.Principal.WindowsIdentity]::GetCurrent()
    ([Security.Principal.WindowsPrincipal]$id).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

function New-SafetyRestorePoint {
    Enable-ComputerRestore -Drive "$env:SystemDrive\" -ErrorAction Stop   # Usually off on a fresh install
    Checkpoint-Computer -Description 'Fresh Windows Setup' -RestorePointType MODIFY_SETTINGS -ErrorAction Stop -WarningVariable warn -WarningAction SilentlyContinue
    if ($warn) { throw (T 'Windows did not create a new point; one may already have been created in the last 24 hours.' 'Windows yeni nokta oluşturmadı; son 24 saat içinde zaten bir nokta oluşturulmuş olabilir.') }
}

# --- Removing apps and installing programs ----------------------------------

function Get-RemovedPath { Join-Path $script:BackupDir 'removed-apps.json' }

function Get-RemovedApps {
    $path = Get-RemovedPath
    if (Test-Path -LiteralPath $path) { @([IO.File]::ReadAllText($path) | ConvertFrom-Json | ForEach-Object { $_ }) }
}

function Get-InstalledStoreApps {
    $installed = @{}
    foreach ($p in Get-AppxPackage) { $installed[$p.Name] = $p }
    $installed
}

function Remove-StoreApp($App) {
    $packages = @(Get-AppxPackage -Name $App.Id)
    if (-not $packages) { return }
    $log = @(Get-RemovedApps | Where-Object { $_.Id -ne $App.Id }) + [pscustomobject]@{ Id = $App.Id; Title = $App.Title; Family = $packages[0].PackageFamilyName }
    [void][IO.Directory]::CreateDirectory($script:BackupDir)
    [IO.File]::WriteAllText((Get-RemovedPath), (ConvertTo-Json @($log)))
    foreach ($p in $packages) { Remove-AppxPackage -Package $p.PackageFullName -ErrorAction Stop }
    if (Get-AppxPackage -Name $App.Id) { throw (T 'Windows did not remove the app.' 'Windows uygulamayı kaldırmadı.') }
}

# The records behind the Windows list of installed apps
function Get-InstalledProgramNames {
    foreach ($hive in [Microsoft.Win32.Registry]::LocalMachine, [Microsoft.Win32.Registry]::CurrentUser) {
        foreach ($path in 'Software\Microsoft\Windows\CurrentVersion\Uninstall', 'Software\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall') {
            $root = $hive.OpenSubKey($path)
            if (-not $root) { continue }
            foreach ($sub in $root.GetSubKeyNames()) {
                $key = $root.OpenSubKey($sub)
                if ($key) { $name = $key.GetValue('DisplayName'); $key.Close(); if ($name) { [string]$name } }
            }
            $root.Close()
        }
    }
}

# Case-sensitive on purpose: on Turkish Windows, "I" and "i" do not match when case is ignored.
function Test-ProgramInstalled($Program, $Names) { @($Names) -cmatch $Program.Match | Select-Object -First 1 | ForEach-Object { return $true } }

function Get-InstallCommand($Programs) {
    (@($Programs | ForEach-Object { "winget install --id $($_.Id) --exact --source winget" }) + 'echo.' + "echo $(T 'Done. You can close this window.' 'Bitti. Bu pencereyi kapatabilirsin.')") -join ' & '
}

# --- Read-only checks -------------------------------------------------------

function New-Check($Title, $State, $Detail) { [pscustomobject]@{ Title = $Title; State = $State; Detail = $Detail } }

function Get-SecurityChecks {
    $unread = T 'Could not be read.' 'Okunamadı.'
    $running = T 'Running.' 'Çalışıyor.'
    $sb = Read-Target @{ Kind = 'Reg'; Path = 'HKLM\SYSTEM\CurrentControlSet\Control\SecureBoot\State'; Name = 'UEFISecureBootEnabled' }
    if (-not $sb.Existed) { New-Check 'Secure Boot' 'Unknown' (T 'Could not be read. The PC may use legacy BIOS mode.' 'Okunamadı. Sistem eski BIOS (Legacy) modunda olabilir.') }
    elseif ($sb.Value -eq 1) { New-Check 'Secure Boot' 'Ok' (T 'On.' 'Açık.') }
    else { New-Check 'Secure Boot' 'Bad' (T 'Off. It is turned on in the BIOS.' 'Kapalı. BIOS ayarlarından açılır.') }

    $tpm = @(Get-CimInstance Win32_PnPEntity -Filter "PNPClass='SecurityDevices'" -ErrorAction SilentlyContinue | Where-Object { $_.Name -match 'TPM|Trusted Platform|Güvenilir Platform' })
    if ($tpm) { New-Check 'TPM' 'Ok' $tpm[0].Name } else { New-Check 'TPM' 'Bad' (T 'Not found. Check the fTPM (AMD) or PTT (Intel) option in the BIOS.' 'Bulunamadı. BIOS''ta fTPM (AMD) veya PTT (Intel) seçeneğini kontrol et.') }

    $title = T 'Memory integrity' 'Bellek bütünlüğü'
    $dg = Get-CimInstance -Namespace root\Microsoft\Windows\DeviceGuard -ClassName Win32_DeviceGuard -ErrorAction SilentlyContinue
    if (-not $dg) { New-Check $title 'Unknown' $unread }
    elseif ($dg.SecurityServicesRunning -contains 2) { New-Check $title 'Ok' $running }
    else { New-Check $title 'Bad' (T 'Not running. Turn it on in Windows Security > Device security > Core isolation.' 'Çalışmıyor. Windows Güvenliği > Cihaz güvenliği > Çekirdek yalıtımı bölümünden açılır.') }

    $mp = Get-MpComputerStatus -ErrorAction SilentlyContinue
    if ($mp -and $mp.RealTimeProtectionEnabled) { New-Check 'Microsoft Defender' 'Ok' (T 'Real-time protection is on.' 'Gerçek zamanlı koruma açık.') }
    else { New-Check 'Microsoft Defender' 'Unknown' (T 'Real-time protection does not appear to be on. This is normal if you use another antivirus.' 'Gerçek zamanlı koruma açık görünmüyor. Başka bir antivirüs kullanıyorsan bu normaldir.') }
}

function Get-SystemChecks {
    $cpu = @(Get-CimInstance Win32_Processor)[0]
    New-Check (T 'Processor' 'İşlemci') 'Info' ('{0} ({1} {2})' -f $cpu.Name.Trim(), $cpu.NumberOfCores, (T 'cores' 'çekirdek'))

    foreach ($g in Get-CimInstance Win32_VideoController | Where-Object { $_.CurrentRefreshRate }) {
        New-Check (T 'Graphics card' 'Ekran kartı') 'Info' $g.Name
        $title = T 'Refresh rate' 'Yenileme hızı'
        if ($g.MaxRefreshRate -gt $g.CurrentRefreshRate + 1) {
            New-Check $title 'Bad' ((T 'Using {0} Hz, {1} Hz is supported. Raise it in Display settings.' '{0} Hz kullanılıyor, {1} Hz destekleniyor. Ekran ayarlarından yükselt.') -f $g.CurrentRefreshRate, $g.MaxRefreshRate)
        } else { New-Check $title 'Ok' ('{0} Hz' -f $g.CurrentRefreshRate) }
    }

    $smi = Join-Path $env:SystemRoot 'System32\nvidia-smi.exe'
    if (Test-Path -LiteralPath $smi) {
        $text = (& $smi -q -d MEMORY) -join "`n"
        if ($text -match '(?s)BAR1 Memory Usage\s+Total\s+:\s+(\d+) MiB') {
            if ([int]$Matches[1] -gt 256) { New-Check 'Resizable BAR' 'Ok' (T 'On.' 'Açık.') }
            else { New-Check 'Resizable BAR' 'Unknown' (T 'Appears to be off. If your hardware supports it, it is turned on in the BIOS.' 'Kapalı görünüyor. Donanımın destekliyorsa BIOS''tan açılır.') }
        }
    }

    $os = Get-CimInstance Win32_OperatingSystem
    $total = $os.TotalVisibleMemorySize / 1MB; $free = $os.FreePhysicalMemory / 1MB
    $low = $free -lt 4
    $note = if ($low) { ' ' + (T 'Close the apps below that you are not using.' 'Aşağıdaki uygulamalardan kullanmadıklarını kapat.') } else { '' }
    New-Check (T 'Free memory' 'Boş bellek') $(if ($low) { 'Bad' } else { 'Ok' }) ((T '{0:N1} of {1:N1} GB free.' '{0:N1} / {1:N1} GB boş.') -f $free, $total + $note)

    $ram = @(Get-CimInstance Win32_PhysicalMemory)
    if ($ram) {
        $speed = ($ram | Measure-Object ConfiguredClockSpeed -Minimum).Minimum
        New-Check (T 'Memory speed' 'Bellek hızı') 'Info' ((T '{0} MHz, {1} module(s). If the box says a higher speed, turn on XMP / EXPO in the BIOS.' '{0} MHz, {1} modül. Kutusunda yazan hızdan düşükse BIOS''ta XMP / EXPO aç.') -f $speed, $ram.Count)
    }

    $disk = Get-CimInstance Win32_LogicalDisk -Filter "DeviceID='$env:SystemDrive'"
    $pct = 100 * $disk.FreeSpace / $disk.Size
    New-Check "$(T 'Free space' 'Boş alan') ($env:SystemDrive)" $(if ($pct -lt 10) { 'Bad' } else { 'Ok' }) ((T '{0:N0} GB ({1:N0}%)' '{0:N0} GB (%{1:N0})') -f ($disk.FreeSpace / 1GB), $pct)
}

function Get-TopMemoryApps($Count = 8) {
    Get-Process | Group-Object ProcessName | ForEach-Object {
        [pscustomobject]@{ Name = $_.Name; MB = [int](($_.Group | Measure-Object WorkingSet64 -Sum).Sum / 1MB) }
    } | Where-Object { $_.Name -notin 'Memory Compression', 'svchost', 'System', 'Idle' } | Sort-Object MB -Descending | Select-Object -First $Count
}
