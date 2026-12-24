# Ayar motoru: okuma, yedekleme, uygulama ve geri alma. Arayüz içermez.

$script:BackupDir = Join-Path $env:LOCALAPPDATA 'CS2FaceitOptimizer'

$script:HighPerformance = '8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c'
$script:Balanced        = '381b4222-f694-41f0-9685-ff5bb260df2e'
$script:BestPerformance = 'ded574b5-45a0-4f42-8737-46345c09c238'
$script:CpuSubgroup     = '54533251-82be-4824-96c1-47b60b740d00'
$script:CpuMinimum      = '893dee8e-2bef-41e0-89c6-b55d0929964c'
$script:UsbSubgroup     = '2a737441-1930-4402-8d77-b2bebba308a3'
$script:UsbSuspend      = '48e6b7a6-50f5-4782-a5d4-53bb8f07e226'

function New-RegTarget($Path, $Name, $Value, $Type = 'DWord', $DefaultIsOptimal = $false) {
    @{ Kind = 'Reg'; Path = $Path; Name = $Name; Value = $Value; Type = $Type; DefaultIsOptimal = $DefaultIsOptimal }
}

function Get-OptimizerSettings {
    $cdm = 'HKCU\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager'
    @(
        @{
            Id = 'power-plan'; Title = 'Yüksek performanslı güç ayarı'; Recommended = $true
            Info = 'İşlemcinin oyun sırasında hız düşürmesini azaltır. Windows ayarlarında güç modu "En iyi performans" ise bu zaten ayarlıdır. Dizüstünde pil daha çabuk biter.'
            Targets = @(@{ Kind = 'Plan'; Value = $script:HighPerformance })
        }
        @{
            Id = 'usb-suspend'; Title = 'USB uyku modunu kapat'; Recommended = $true
            Info = 'Fare, klavye ve kulaklığın bağlı olduğu USB bağlantı noktalarının uykuya geçmesini engeller. Etkin güç planına uygulanır.'
            Targets = @(@{ Kind = 'PowerIndex'; Sub = $script:UsbSubgroup; Setting = $script:UsbSuspend; Value = 0 })
        }
        @{
            Id = 'game-dvr'; Title = 'Game Bar kayıt özelliğini kapat'; Recommended = $true
            Info = 'Xbox Game Bar''ın ekran kaydını tümüyle kapatır. O an kayıt yapmıyorsan etkisi çok küçüktür. Game Bar ile klip alıyorsan bunu seçme. NVIDIA ve OBS kayıtları etkilenmez.'
            Targets = @(
                (New-RegTarget 'HKCU\System\GameConfigStore' 'GameDVR_Enabled' 0)
                (New-RegTarget 'HKCU\Software\Microsoft\Windows\CurrentVersion\GameDVR' 'AppCaptureEnabled' 0)
            )
        }
        @{
            Id = 'game-mode'; Title = 'Oyun Modu açık'; Recommended = $true
            Info = 'Oyun sırasında Windows Update sürücü kurulumlarını ve yeniden başlatma bildirimlerini erteler.'
            Targets = @((New-RegTarget 'HKCU\Software\Microsoft\GameBar' 'AutoGameModeEnabled' 1 'DWord' $true))
        }
        @{
            Id = 'mouse-accel'; Title = 'Fare ivmesini kapat'; Recommended = $true; After = 'Mouse'
            Info = '"İşaretçi hassasiyetini artır" seçeneğini kapatır. CS2 fareyi zaten doğrudan okur; fark masaüstünde ve diğer oyunlarda hissedilir.'
            Targets = @(
                (New-RegTarget 'HKCU\Control Panel\Mouse' 'MouseSpeed' '0' 'String')
                (New-RegTarget 'HKCU\Control Panel\Mouse' 'MouseThreshold1' '0' 'String')
                (New-RegTarget 'HKCU\Control Panel\Mouse' 'MouseThreshold2' '0' 'String')
            )
        }
        @{
            Id = 'suggestions'; Title = 'Windows önerilerini kapat'; Recommended = $true
            Info = 'Başlat menüsü önerilerini, ipucu bildirimlerini ve önerilen uygulamaların sessizce kurulmasını kapatır. FPS artırmaz.'
            Targets = @(
                (New-RegTarget $cdm 'SilentInstalledAppsEnabled' 0)
                (New-RegTarget $cdm 'SystemPaneSuggestionsEnabled' 0)
                (New-RegTarget $cdm 'SoftLandingEnabled' 0)
                (New-RegTarget $cdm 'SubscribedContent-338389Enabled' 0)
            )
        }
        @{
            Id = 'transparency'; Title = 'Saydamlık efektlerini kapat'; Recommended = $false
            Info = 'Görev çubuğu ve menülerdeki saydamlığı kapatır. Kazancı çok küçüktür; daha çok zayıf ekran kartlarında işe yarar.'
            Targets = @((New-RegTarget 'HKCU\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize' 'EnableTransparency' 0))
        }
        @{
            Id = 'hags'; Title = 'Donanım hızlandırmalı GPU zamanlaması'; Recommended = $false; Admin = $true; Reboot = $true
            Info = 'Sonucu sisteme göre değişir. Açıp CS2''de kare sürelerini karşılaştır; takılma olursa geri al. Ekran kartı desteklemiyorsa etkisi olmaz.'
            Targets = @((New-RegTarget 'HKLM\SYSTEM\CurrentControlSet\Control\GraphicsDrivers' 'HwSchMode' 2 'DWord' (Get-HagsEnabled)))
        }
    )
}

# --- Kayıt defteri ---------------------------------------------------------

function Open-RegKey($Path, [switch]$Write) {
    $hive, $sub = $Path -split '\\', 2
    $root = switch ($hive) {
        'HKCU' { [Microsoft.Win32.Registry]::CurrentUser }
        'HKLM' { [Microsoft.Win32.Registry]::LocalMachine }
        default { throw "Desteklenmeyen kayıt defteri yolu: $Path" }
    }
    if ($Write) { $root.CreateSubKey($sub) } else { $root.OpenSubKey($sub) }
}

# --- powercfg --------------------------------------------------------------

function Invoke-PowerCfg([string[]]$Arguments) {
    $out = & "$env:SystemRoot\System32\powercfg.exe" @Arguments
    if ($LASTEXITCODE -ne 0) { throw "powercfg $($Arguments -join ' ') başarısız oldu (kod $LASTEXITCODE)." }
    $out -join "`n"
}

function Get-ActiveScheme {
    $text = Invoke-PowerCfg '/getactivescheme'
    if ($text -notmatch '[0-9a-fA-F]{8}(-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}') { throw 'Etkin güç planı okunamadı.' }
    $Matches[0].ToLower()
}

function Get-PowerIndex($Scheme, $Sub, $Setting) {
    # Çıktı dile göre değişir; son iki onaltılık değer her dilde sırasıyla prize takılı ve pil değeridir.
    $found = [regex]::Matches((Invoke-PowerCfg '/query', $Scheme, $Sub, $Setting), '0x[0-9a-fA-F]{8}')
    if ($found.Count -lt 2) { return $null }
    [Convert]::ToInt32($found[$found.Count - 2].Value, 16)
}

# Windows 11'deki "Güç modu", Dengeli planın üzerine eklenir ve etkin plan adında görünmez.
# Kopyalanmış planların kimliği farklı olabildiği için adına değil, işlemci alt sınırına bakılır.
function Test-PerformancePower {
    $scheme = Get-ActiveScheme
    if ($scheme -eq $script:HighPerformance) { return $true }
    if ($scheme -eq $script:Balanced) {
        $mode = Read-Target @{ Kind = 'Reg'; Path = 'HKLM\SYSTEM\CurrentControlSet\Control\Power\User\PowerSchemes'; Name = 'ActiveOverlayAcPowerScheme' }
        return ([string]$mode.Value -eq $script:BestPerformance)
    }
    try { (Get-PowerIndex $scheme $script:CpuSubgroup $script:CpuMinimum) -eq 100 } catch { $false }
}

# GPU zamanlamasının gerçek durumu. Kayıt defterinde değer yokken de Windows bunu varsayılan olarak açmış olabilir.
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
    // Dönüş: -1 okunamadı, aksi halde bit 0 destekleniyor, bit 1 açık.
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

# --- Hedef işlemleri -------------------------------------------------------

# Bir hedefin şu anki durumunu, geri yüklenebilecek biçimde döndürür.
function Read-Target($Target) {
    switch ($Target.Kind) {
        'Reg' {
            $r = [ordered]@{ Kind = 'Reg'; Path = $Target.Path; Name = $Target.Name; Existed = $false; Value = $null; Type = $null }
            $key = Open-RegKey $Target.Path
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

# Kaydedilmiş veya istenen bir durumu sisteme yazar.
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
        }
    } else {
        Write-Target $State
    }
    $now = Read-Target $State
    if ($now.Existed -ne $State.Existed -or [string]$now.Value -ne [string]$State.Value) {
        throw "Eski değer geri yüklenemedi: $(Get-TargetLabel $State)"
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
        'Reg' { $Target.Name }
        'Plan' { 'Etkin güç planı' }
        'PowerIndex' { 'USB seçmeli askıya alma' }
    }
}

function Format-TargetValue($Target, $Value, $Existed = $true) {
    if (-not $Existed) { return '(ayarlanmamış)' }
    if ($Target.Kind -eq 'Plan') {
        $names = @{
            '8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c' = 'Yüksek performans'
            '381b4222-f694-41f0-9685-ff5bb260df2e' = 'Dengeli'
            'a1841308-3541-4fab-bc81-f71556f20b4a' = 'Güç tasarrufu'
        }
        if ($names[$Value]) { return $names[$Value] } else { return "Özel plan ($Value)" }
    }
    if ($Target.Kind -eq 'PowerIndex') { if ([int]$Value -eq 0) { return 'Kapalı' } else { return 'Açık' } }
    [string]$Value
}

# --- Yedek dosyası ---------------------------------------------------------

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

# --- Ayar işlemleri --------------------------------------------------------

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

    # İlk değer korunur: aynı hedefin yedeği varsa üzerine yazılmaz.
    foreach ($t in $Setting.Targets) {
        $now = Read-Target $t
        if ($now.Kind -eq 'PowerIndex' -and -not $now.Existed) { throw 'Bu güç planında USB ayarı bulunamadı.' }
        if ($known -notcontains (Get-TargetKey $now)) { $saved += [pscustomobject]$now }
    }
    $backup[$Setting.Id] = $saved
    Save-Backup $backup

    foreach ($t in $Setting.Targets) {
        $want = Read-Target $t
        $want.Value = $t.Value
        if ($t.Kind -eq 'Reg') { $want.Type = $t.Type }
        Write-Target $want
        if (-not (Test-Target $t)) { throw "Değer yazılamadı: $(Get-TargetLabel $t)" }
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

# Fare değerlerini oturumu kapatmadan etkinleştirir.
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
    Checkpoint-Computer -Description 'CS2 FACEIT Optimizer' -RestorePointType MODIFY_SETTINGS -ErrorAction Stop -WarningVariable warn -WarningAction SilentlyContinue
    if ($warn) { throw 'Windows yeni nokta oluşturmadı; son 24 saat içinde zaten bir nokta oluşturulmuş olabilir.' }
}

# --- Salt okunur kontroller ------------------------------------------------

function New-Check($Title, $State, $Detail) { [pscustomobject]@{ Title = $Title; State = $State; Detail = $Detail } }

function Get-FaceitChecks {
    $sb = (Read-Target @{ Kind = 'Reg'; Path = 'HKLM\SYSTEM\CurrentControlSet\Control\SecureBoot\State'; Name = 'UEFISecureBootEnabled' })
    if (-not $sb.Existed) { New-Check 'Secure Boot' 'Unknown' 'Okunamadı. Sistem eski BIOS (Legacy) modunda olabilir.' }
    elseif ($sb.Value -eq 1) { New-Check 'Secure Boot' 'Ok' 'Açık.' }
    else { New-Check 'Secure Boot' 'Bad' 'Kapalı. BIOS ayarlarından açılır.' }

    $tpm = @(Get-CimInstance Win32_PnPEntity -Filter "PNPClass='SecurityDevices'" -ErrorAction SilentlyContinue | Where-Object { $_.Name -match 'TPM|Trusted Platform|Güvenilir Platform' })
    if ($tpm) { New-Check 'TPM' 'Ok' $tpm[0].Name } else { New-Check 'TPM' 'Bad' 'Bulunamadı. BIOS''ta fTPM (AMD) veya PTT (Intel) seçeneğini kontrol et.' }

    $dg = Get-CimInstance -Namespace root\Microsoft\Windows\DeviceGuard -ClassName Win32_DeviceGuard -ErrorAction SilentlyContinue
    if (-not $dg) {
        New-Check 'Sanallaştırma tabanlı güvenlik (VBS)' 'Unknown' 'Okunamadı.'
        New-Check 'Bellek bütünlüğü (HVCI)' 'Unknown' 'Okunamadı.'
    } else {
        if ($dg.VirtualizationBasedSecurityStatus -eq 2) { New-Check 'Sanallaştırma tabanlı güvenlik (VBS)' 'Ok' 'Çalışıyor.' }
        else { New-Check 'Sanallaştırma tabanlı güvenlik (VBS)' 'Bad' 'Çalışmıyor. BIOS''ta sanallaştırma (SVM / VT-x) açık olmalı.' }
        if ($dg.SecurityServicesRunning -contains 2) { New-Check 'Bellek bütünlüğü (HVCI)' 'Ok' 'Çalışıyor.' }
        else { New-Check 'Bellek bütünlüğü (HVCI)' 'Bad' 'Çalışmıyor. Windows Güvenliği > Cihaz güvenliği > Çekirdek yalıtımı bölümünden açılır.' }
        if ($dg.AvailableSecurityProperties -contains 3) { New-Check 'DMA koruması (IOMMU)' 'Ok' 'Kullanılabilir.' }
        else { New-Check 'DMA koruması (IOMMU)' 'Bad' 'Görünmüyor. BIOS''ta IOMMU / VT-d seçeneğini kontrol et.' }
    }

    $mp = Get-MpComputerStatus -ErrorAction SilentlyContinue
    if ($mp -and $mp.RealTimeProtectionEnabled) { New-Check 'Microsoft Defender' 'Ok' 'Gerçek zamanlı koruma açık.' }
    else { New-Check 'Microsoft Defender' 'Unknown' 'Gerçek zamanlı koruma açık görünmüyor. Başka bir antivirüs kullanıyorsan bu normaldir.' }

    $svc = @(Get-Service -Name 'FACEIT', 'FACEITService' -ErrorAction SilentlyContinue)
    if (-not $svc) { New-Check 'FACEIT Anti-Cheat' 'Unknown' 'Kurulu görünmüyor.' }
    elseif ($svc.Status -contains 'Running') { New-Check 'FACEIT Anti-Cheat' 'Ok' 'Kurulu ve çalışıyor.' }
    else { New-Check 'FACEIT Anti-Cheat' 'Unknown' 'Kurulu ama şu an çalışmıyor.' }
}

function Get-SystemChecks {
    $cpu = @(Get-CimInstance Win32_Processor)[0]
    New-Check 'İşlemci' 'Info' ('{0} ({1} çekirdek)' -f $cpu.Name.Trim(), $cpu.NumberOfCores)

    foreach ($g in Get-CimInstance Win32_VideoController | Where-Object { $_.CurrentRefreshRate }) {
        New-Check 'Ekran kartı' 'Info' $g.Name
        if ($g.MaxRefreshRate -gt $g.CurrentRefreshRate + 1) {
            New-Check 'Yenileme hızı' 'Bad' ('{0} Hz kullanılıyor, {1} Hz destekleniyor. Ekran ayarlarından yükselt.' -f $g.CurrentRefreshRate, $g.MaxRefreshRate)
        } else { New-Check 'Yenileme hızı' 'Ok' ('{0} Hz' -f $g.CurrentRefreshRate) }
    }

    $smi = Join-Path $env:SystemRoot 'System32\nvidia-smi.exe'
    if (Test-Path -LiteralPath $smi) {
        $text = (& $smi -q -d MEMORY) -join "`n"
        if ($text -match '(?s)BAR1 Memory Usage\s+Total\s+:\s+(\d+) MiB') {
            if ([int]$Matches[1] -gt 256) { New-Check 'Resizable BAR' 'Ok' 'Açık.' }
            else { New-Check 'Resizable BAR' 'Unknown' 'Kapalı görünüyor. Donanımın destekliyorsa BIOS''tan açılır.' }
        }
    }

    $os = Get-CimInstance Win32_OperatingSystem
    $total = $os.TotalVisibleMemorySize / 1MB; $free = $os.FreePhysicalMemory / 1MB
    $state = if ($free -lt 4) { 'Bad' } else { 'Ok' }
    $note = if ($free -lt 4) { ' Oyundan önce aşağıdaki uygulamalardan kullanmadıklarını kapat.' } else { '' }
    New-Check 'Boş bellek' $state ('{0:N1} / {1:N1} GB boş.{2}' -f $free, $total, $note)

    $ram = @(Get-CimInstance Win32_PhysicalMemory)
    if ($ram) {
        $speed = ($ram | Measure-Object ConfiguredClockSpeed -Minimum).Minimum
        New-Check 'Bellek hızı' 'Info' ('{0} MHz, {1} modül. Kutusunda yazan hızdan düşükse BIOS''ta XMP / EXPO aç.' -f $speed, $ram.Count)
    }

    $disk = Get-CimInstance Win32_LogicalDisk -Filter "DeviceID='$env:SystemDrive'"
    $pct = 100 * $disk.FreeSpace / $disk.Size
    $state = if ($pct -lt 10) { 'Bad' } else { 'Ok' }
    New-Check "Boş alan ($env:SystemDrive)" $state ('{0:N0} GB (%{1:N0})' -f ($disk.FreeSpace / 1GB), $pct)
}

function Get-TopMemoryApps($Count = 8) {
    Get-Process | Group-Object ProcessName | ForEach-Object {
        [pscustomobject]@{ Name = $_.Name; MB = [int](($_.Group | Measure-Object WorkingSet64 -Sum).Sum / 1MB) }
    } | Where-Object { $_.Name -notin 'Memory Compression', 'svchost', 'System', 'Idle' } | Sort-Object MB -Descending | Select-Object -First $Count
}
