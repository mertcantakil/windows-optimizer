# Gerçek ayarlara dokunmaz: geçici bir kayıt defteri anahtarı, geçici bir güç planı kopyası ve geçici bir yedek klasörü kullanır.
param([string]$SnapshotDir)

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot '..\src\App.ps1') -NoShow

$failures = 0
function Assert($Name, $Condition) {
    if ($Condition) { Write-Output "GEÇTİ  $Name" } else { $script:failures++; Write-Output "KALDI  $Name" }
}
function Click($Button) { $Button.RaiseEvent((New-Object Windows.RoutedEventArgs ([Windows.Controls.Primitives.ButtonBase]::ClickEvent))) }
function Save-Snapshot($Name) {
    if (-not $SnapshotDir) { return }
    $window.UpdateLayout()
    $window.Dispatcher.Invoke([action] {}, 'ApplicationIdle')
    $root = $window.Content
    $bmp = New-Object Windows.Media.Imaging.RenderTargetBitmap ([int]$root.ActualWidth), ([int]$root.ActualHeight), 96, 96, ([Windows.Media.PixelFormats]::Pbgra32)
    $back = New-Object Windows.Media.DrawingVisual
    $dc = $back.RenderOpen(); $dc.DrawRectangle($window.Background, $null, (New-Object Windows.Rect 0, 0, $window.ActualWidth, $window.ActualHeight)); $dc.Close()
    $bmp.Render($back); $bmp.Render($root)
    $enc = New-Object Windows.Media.Imaging.PngBitmapEncoder
    $enc.Frames.Add([Windows.Media.Imaging.BitmapFrame]::Create($bmp))
    $file = [IO.File]::Create((Join-Path $SnapshotDir "$Name.png")); $enc.Save($file); $file.Close()
}

$testKey = 'HKCU\Software\CS2FaceitOptimizerTest'
$script:BackupDir = Join-Path $env:TEMP ('cs2opt-test-' + [guid]::NewGuid())
$planBefore = Get-ActiveScheme
$tempPlan = $null

try {
    $window.WindowStartupLocation = 'Manual'; $window.Left = -5000; $window.Top = 0; $window.ShowInTaskbar = $false; $window.ShowActivated = $false
    $window.Show()

    # Gerçek ayarlar: yalnızca okuma ve önizleme
    foreach ($s in $settings) { Assert "Okunuyor: $($s.Id)" ((Test-Setting $s) -is [bool]) }
    Show-Page 'Settings'; Save-Snapshot 'ayarlar'
    Click $ui.RecommendedButton
    Click $ui.PreviewButton
    if (@($settings | Where-Object { $selected[$_.Id] }).Count) { Assert 'Önizleme açılıyor' ($ui.Overlay.Visibility -eq 'Visible') }
    Save-Snapshot 'onizleme'
    Click $ui.CancelButton
    Assert 'Vazgeçince yedek veya değişiklik yok' (-not (Test-Path (Get-BackupPath)) -and (Get-ActiveScheme) -eq $planBefore)
    Assert 'Kimlikler benzersiz' (@($settings.Id | Group-Object | Where-Object Count -gt 1).Count -eq 0)
    Assert 'Her ayarın grubu ve hedefi var' (-not ($settings | Where-Object { -not $_.Group -or -not $_.Targets -or -not $_.Info }))
    Assert 'HKLM ve ilke yazan ayarlar yönetici istiyor' (-not ($settings | Where-Object { -not $_.Admin -and ($_.Targets | Where-Object { $_.Path -like 'HKLM*' -or $_.Path -like '*\Policies\*' }) }))
    foreach ($p in 'Apps', 'Install', 'Faceit', 'System', 'Tips') {
        $ui["Nav$p"].IsChecked = $true   # sayfayı menüden açar
        $error1 = @($ui.PageContent.Children | Where-Object { $_ -is [Windows.Controls.TextBlock] -and $_.Text -like 'Bu sayfa*' })
        Assert "Sayfa yükleniyor: $p" ($ui.PageContent.Children.Count -gt 2 -and -not $error1)
        $cards = @($ui.PageContent.Children | Where-Object { $_ -is [Windows.Controls.Border] -and $_.Child -is [Windows.Controls.StackPanel] -and $_.Child.Children[0] -is [Windows.Controls.TextBlock] })
        if ($p -eq 'Tips') { Assert 'CS2 önerileri tam metin gösteriyor' ($cards.Count -eq 6 -and -not ($cards | Where-Object { $_.Child.Children[0].Text.Length -lt 5 -or $_.Child.Children[1].Text.Length -lt 30 })) }
        Save-Snapshot $p.ToLowerInvariant()
    }

    $ui.NavSettings.IsChecked = $true

    # Kaldırma: paket komutları sahtedir, hiçbir uygulama silinmez
    & {
        $store = @{ 'Microsoft.Copilot' = 'Copilot_test'; 'Microsoft.Todos' = 'Todos_test' }
        function Get-AppxPackage($Name) { foreach ($n in @($store.Keys)) { if (-not $Name -or $Name -eq $n) { [pscustomobject]@{ Name = $n; PackageFullName = $n; PackageFamilyName = $store[$n] } } } }
        function Remove-AppxPackage { param($Package, $ErrorAction) $store.Remove($Package) }
        $ui.NavApps.IsChecked = $true
        Assert 'Yalnızca kurulu uygulamalar listeleniyor' ($apps.Count -eq 2)
        Click $ui.RecommendedButton; Click $ui.PreviewButton
        Assert 'Onaydan önce kaldırılmıyor' ($store.Count -eq 2)
        Click $ui.ConfirmButton
        Assert 'Yalnızca seçilen kaldırıldı' ($store.Count -eq 1 -and $store.ContainsKey('Microsoft.Todos'))
        Assert 'Kaldırılan kaydedildi' (@(Get-RemovedApps).Count -eq 1 -and @(Get-RemovedApps)[0].Family -eq 'Copilot_test')
    }
    $names = 'Steam', 'Steamworks SDK', 'FACEIT Anti-Cheat', 'Brave', 'Microsoft Visual C++ v14 Redistributable (x64) - 14.51.36247', 'Microsoft Visual C++ 2022 X86 Minimum Runtime - 14.51'
    $found = @($programs | Where-Object { Test-ProgramInstalled $_ $names } | ForEach-Object { $_.Id }) -join ','
    Assert 'Kurulu programlar doğru algılanıyor' ($found -ceq 'Microsoft.VCRedist.2015+.x64,Valve.Steam,FACEITLTD.FACEITAC,Brave.Brave')
    Assert 'Kurulu program yoksa hiçbiri kurulu görünmüyor' (-not ($programs | Where-Object { Test-ProgramInstalled $_ @() }))
    $install = Get-InstallCommand @(@{ Id = 'Valve.Steam' }, @{ Id = '7zip.7zip' })
    Assert 'Kurulum komutu doğru' ($install -like 'winget install --id Valve.Steam --exact --source winget & winget install --id 7zip.7zip *')
    $ui.NavSettings.IsChecked = $true

    # Sahte ayarlar: arayüz üzerinden uygula ve geri al
    $k = Open-RegKey $testKey -Write
    $k.SetValue('Var', 1, 'DWord'); $k.SetValue('Metin', '%TEMP%\x', 'ExpandString'); $k.Close()
    $settings = @(@{ Id = 'test'; Title = 'Test'; Info = 'Test'; Group = 'Test'; Recommended = $true; Targets = @(
        (New-RegTarget $testKey 'Var' 0), (New-RegTarget $testKey 'Yok' 0), (New-RegTarget $testKey 'Metin' 'yeni' 'String'), (New-RegTarget "$testKey\a\b" '' '' 'String')) })
    $selected.Clear()
    Click $ui.RecommendedButton; Click $ui.PreviewButton; Click $ui.ConfirmButton
    Assert 'Uygulandı' (Test-Setting $settings[0])
    Assert 'Yedek yazıldı' ((Read-Backup).Contains('test'))
    Invoke-Setting $settings[0]
    Assert 'İkinci uygulama ilk yedeği bozmuyor' (@((Read-Backup)['test'] | Where-Object { $_.Name -eq 'Var' })[0].Value -eq 1)
    Click $ui.UndoAllButton; Click $ui.ConfirmButton
    $var = Read-Target $settings[0].Targets[0]; $yok = Read-Target $settings[0].Targets[1]; $metin = Read-Target $settings[0].Targets[2]
    Assert 'Var olan değer geri geldi' ($var.Value -eq 1 -and $var.Type -eq 'DWord')
    Assert 'Olmayan değer silindi' (-not $yok.Existed)
    Assert 'Değer türü korundu' ($metin.Value -eq '%TEMP%\x' -and $metin.Type -eq 'ExpandString')
    Assert 'Oluşturulan boş anahtarlar silindi' (-not (Open-RegKey "$testKey\a") -and (Open-RegKey $testKey))
    Assert 'Yedek temizlendi' ((Read-Backup).Count -eq 0)

    # Güç algılama: okuma işlevleri sahte değerlerle değiştirilir, sistem değişmez
    & {
        $fake = @{}
        function Get-ActiveScheme { $fake.Scheme }
        function Read-Target($x) { @{ Existed = $true; Value = $fake.Mode } }
        function Get-PowerIndex { $fake.Cpu }
        $cases = @(
            @{ Name = 'Dengeli + En iyi performans modu'; Scheme = $Balanced; Mode = $BestPerformance; Cpu = 5; Expected = $true }
            @{ Name = 'Dengeli + normal mod'; Scheme = $Balanced; Mode = '00000000-0000-0000-0000-000000000000'; Cpu = 5; Expected = $false }
            @{ Name = 'Yüksek performans planı'; Scheme = $HighPerformance; Mode = ''; Cpu = 100; Expected = $true }
            @{ Name = 'Kopyalanmış Nihai Performans planı'; Scheme = '11111111-1111-1111-1111-111111111111'; Mode = ''; Cpu = 100; Expected = $true }
            @{ Name = 'Güç tasarrufu planı'; Scheme = 'a1841308-3541-4fab-bc81-f71556f20b4a'; Mode = ''; Cpu = 5; Expected = $false }
        )
        foreach ($c in $cases) {
            $fake.Scheme = $c.Scheme; $fake.Mode = $c.Mode; $fake.Cpu = $c.Cpu
            Assert "Güç algılama: $($c.Name)" ((Test-PerformancePower) -eq $c.Expected)
        }
    }

    # Güç ayarı: etkin olmayan geçici bir plan üzerinde
    $out = Invoke-PowerCfg '/duplicatescheme', '381b4222-f694-41f0-9685-ff5bb260df2e'
    if ($out -match '[0-9a-fA-F]{8}(-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}') { $tempPlan = $Matches[0].ToLowerInvariant() }
    Assert 'Geçici plan etkin değil' ($tempPlan -and $tempPlan -ne $planBefore)
    $usb = @{ Id = 'usb'; Title = 'USB'; Targets = @(@{ Kind = 'PowerIndex'; Scheme = $tempPlan; Sub = $UsbSubgroup; Setting = $UsbSuspend; Value = 0 }) }
    $old = (Read-Target $usb.Targets[0]).Value
    Invoke-Setting $usb
    Assert "USB ayarı yazıldı (önce $old)" ((Read-Target $usb.Targets[0]).Value -eq 0)
    Undo-Setting $usb
    Assert 'USB ayarı geri geldi' ((Read-Target $usb.Targets[0]).Value -eq $old)
} finally {
    $window.Close()
    if ($tempPlan -and $tempPlan -ne $planBefore) { [void](Invoke-PowerCfg '/delete', $tempPlan) }
    [Microsoft.Win32.Registry]::CurrentUser.DeleteSubKeyTree('Software\CS2FaceitOptimizerTest', $false)
    if (Test-Path -LiteralPath $BackupDir) { Remove-Item -LiteralPath $BackupDir -Recurse }
}
Assert 'Etkin güç planı değişmedi' ((Get-ActiveScheme) -eq $planBefore)
if ($failures) { Write-Output "$failures test kaldı."; exit 1 } else { Write-Output 'Tüm testler geçti.' }
