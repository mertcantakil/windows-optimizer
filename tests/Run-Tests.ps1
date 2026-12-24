# Does not touch real settings: uses a temporary registry key, a temporary copy of a power plan and a temporary backup folder.
param([string]$SnapshotDir)

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot '..\src\App.ps1') -NoShow

$failures = 0
function Assert($Name, $Condition) {
    if ($Condition) { Write-Output "PASS  $Name" } else { $script:failures++; Write-Output "FAIL  $Name" }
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

$testKey = 'HKCU\Software\FreshWindowsSetupTest'
$script:BackupDir = Join-Path $env:TEMP ('fresh-windows-test-' + [guid]::NewGuid())
$planBefore = Get-ActiveScheme
$tempPlan = $null

try {
    $window.WindowStartupLocation = 'Manual'; $window.Left = -5000; $window.Top = 0; $window.ShowInTaskbar = $false; $window.ShowActivated = $false
    $window.Show()

    # Real settings: only read and previewed, in both languages
    foreach ($lang in 'en', 'tr') {
        $ui[$(if ($lang -eq 'tr') { 'LangTr' } else { 'LangEn' })].IsChecked = $true
        Assert "[$lang] language is remembered" ((Read-Language) -eq $lang -or ($lang -eq 'en' -and -not (Test-Path (Get-LanguagePath))))
        foreach ($p in 'Recommended', 'Optional', 'Advanced', 'Apps', 'Install', 'System') {
            $ui["Nav$p"].IsChecked = $true; Show-Page $p
            $errors = @($ui.PageContent.Children | Where-Object { $_ -is [Windows.Controls.TextBlock] -and $_.Text -match '^(This page could|Bu sayfa)' })
            Assert "[$lang] page loads: $p" ($ui.PageContent.Children.Count -gt 2 -and -not $errors)
            Save-Snapshot "$lang-$($p.ToLowerInvariant())"
        }
    }
    foreach ($s in $settings) { Assert "Readable: $($s.Id)" ((Test-Setting $s) -is [bool]) }
    $before = $settings; $ui.LangEn.IsChecked = $true
    $ui.NavRecommended.IsChecked = $true
    $all = @($settings) + @(Get-RemovableCatalog) + @($programs)
    $english = @{}; foreach ($i in $all) { $english[$i.Id] = $i }
    Assert 'Ids are unique' (@($all | ForEach-Object { $_.Id } | Group-Object | Where-Object Count -gt 1).Count -eq 0)
    Assert 'Every item has a valid level and texts' (-not ($all | Where-Object { $_.Level -notin 'Recommended', 'Optional', 'Advanced' -or -not $_.Title -or -not $_.Info }))
    Assert 'Every setting has a group and targets' (-not ($settings | Where-Object { -not $_.Group -or -not $_.Targets }))
    Assert 'Exactly the advanced settings carry a warning' (-not ($settings | Where-Object { ($_.Level -eq 'Advanced') -ne [bool]$_.Risk }))
    Assert 'English texts contain no Turkish letters' (-not ($all | Where-Object { "$($_.Title) $($_.Info) $($_.Risk) $($_.Group)" -cmatch '[çğıöşüÇĞİÖŞÜ]' }))
    Assert 'Descriptions are translated' (-not ($before | Where-Object { $_.Info -ceq $english[$_.Id].Info -or ($_.Risk -and $_.Risk -ceq $english[$_.Id].Risk) }))
    Assert 'Settings in HKLM or policies need administrator' (-not ($settings | Where-Object { -not $_.Admin -and ($_.Targets | Where-Object { $_.Path -like 'HKLM*' -or $_.Path -like '*\Policies\*' }) }))
    Click $ui.SelectButton; Click $ui.PreviewButton
    if (@(Get-PageItems | Where-Object { $selected[$_.Id] })) { Assert 'Preview opens' ($ui.Overlay.Visibility -eq 'Visible') }
    Save-Snapshot 'en-preview'
    Click $ui.CancelButton
    Assert 'Cancel changes nothing' (-not (Test-Path (Get-BackupPath)) -and (Get-ActiveScheme) -eq $planBefore)

    # The warning for advanced settings, on real items but never applied
    function Get-Check($Id) { foreach ($card in $ui.PageContent.Children) { if ($card -is [Windows.Controls.Border]) { foreach ($x in $card.Child.Children) { if ($x -is [Windows.Controls.StackPanel] -and $x.Children[0] -is [Windows.Controls.CheckBox] -and $x.Children[0].Tag.Id -eq $Id) { return $x.Children[0] } } } } }
    $isAdmin = $true; $selected.Clear()
    $ui.NavAdvanced.IsChecked = $true
    Save-Snapshot 'en-advanced-admin'
    $check = Get-Check 'uac-prompt'
    $check.IsChecked = $true
    Assert 'Ticking an advanced setting shows its warning first' ($ui.Overlay.Visibility -eq 'Visible' -and $ui.OverlayText.Text.Contains($english['uac-prompt'].Risk) -and -not $selected['uac-prompt'] -and -not $check.IsChecked)
    Save-Snapshot 'en-warning'
    Click $ui.CancelButton
    Assert 'Cancel closes only the warning, not the app' ($ui.Overlay.Visibility -eq 'Collapsed' -and -not $ui.CancelButton.IsCancel -and $window.IsVisible)
    Assert 'Cancelling the warning leaves it unselected' (-not $selected['uac-prompt'] -and -not $check.IsChecked -and -not $ui.PreviewButton.IsEnabled)
    $check.IsChecked = $true
    $key = New-Object Windows.Input.KeyEventArgs ([Windows.Input.Keyboard]::PrimaryDevice), ([Windows.PresentationSource]::FromVisual($window)), 0, 'Escape'
    $key.RoutedEvent = [Windows.Input.Keyboard]::PreviewKeyDownEvent; $window.RaiseEvent($key)
    Assert 'Escape closes only the warning' ($ui.Overlay.Visibility -eq 'Collapsed' -and $window.IsVisible -and -not $selected['uac-prompt'])
    $check.IsChecked = $true; Click $ui.ConfirmButton
    Assert 'Accepting the warning selects it without applying' ($selected['uac-prompt'] -and $check.IsChecked -and $ui.PreviewButton.IsEnabled -and -not (Test-Path (Get-BackupPath)))
    $check.IsChecked = $false
    Assert 'It can be cleared again' (-not $selected['uac-prompt'])
    $isAdmin = Test-Administrator; $selected.Clear()

    # Backups from the earlier version are copied
    $oldDir = Join-Path $BackupDir 'old'; [void][IO.Directory]::CreateDirectory($oldDir)
    [IO.File]::WriteAllText((Join-Path $oldDir 'backup.json'), '{"old":[{"Kind":"Reg"}]}')
    Import-OldBackup $oldDir
    Assert 'Backup of the earlier version is found' ((Read-Backup).Contains('old'))
    [IO.File]::WriteAllText((Join-Path $oldDir 'backup.json'), '{}')
    Import-OldBackup $oldDir
    Assert 'An existing backup is not overwritten' ((Read-Backup).Contains('old'))
    Remove-Item -LiteralPath (Get-BackupPath)

    $ui.NavRecommended.IsChecked = $true

    # Removal: the package commands are fakes, no app is deleted
    & {
        $store = @{ 'Microsoft.Copilot' = 'Copilot_test'; 'Microsoft.Todos' = 'Todos_test' }
        function Get-AppxPackage($Name) { foreach ($n in @($store.Keys)) { if (-not $Name -or $Name -eq $n) { [pscustomobject]@{ Name = $n; PackageFullName = $n; PackageFamilyName = $store[$n] } } } }
        function Remove-AppxPackage { param($Package, $ErrorAction) $store.Remove($Package) }
        $ui.NavApps.IsChecked = $true
        Assert 'Only apps on the PC are listed' ($apps.Count -eq 2)
        Click $ui.SelectButton; Click $ui.PreviewButton
        Assert 'Nothing is removed before confirmation' ($store.Count -eq 2)
        Click $ui.ConfirmButton
        Assert 'Only the selected app was removed' ($store.Count -eq 1 -and $store.ContainsKey('Microsoft.Todos'))
        Assert 'The removed app was recorded' (@(Get-RemovedApps).Count -eq 1 -and @(Get-RemovedApps)[0].Family -eq 'Copilot_test')
    }
    $names = 'Steam', 'Steamworks SDK', 'Brave', 'Microsoft Visual C++ v14 Redistributable (x64) - 14.51.36247', 'Microsoft Visual C++ 2022 X86 Minimum Runtime - 14.51'
    $found = @($programs | Where-Object { Test-ProgramInstalled $_ $names } | ForEach-Object { $_.Id }) -join ','
    Assert 'Installed programs are detected' ($found -ceq 'Microsoft.VCRedist.2015+.x64,Brave.Brave,Valve.Steam')
    Assert 'No program shows as installed on an empty PC' (-not ($programs | Where-Object { Test-ProgramInstalled $_ @() }))
    $install = Get-InstallCommand @(@{ Id = 'Valve.Steam' }, @{ Id = '7zip.7zip' })
    Assert 'The install command is correct' ($install -like 'winget install --id Valve.Steam --exact --source winget & winget install --id 7zip.7zip *')
    $ui.NavRecommended.IsChecked = $true

    # Fake settings: apply and undo through the interface
    $k = Open-RegKey $testKey -Write
    $k.SetValue('Var', 1, 'DWord'); $k.SetValue('Metin', '%TEMP%\x', 'ExpandString'); $k.Close()
    $settings = @(@{ Id = 'test'; Title = 'Test'; Info = 'Test'; Group = 'Test'; Level = 'Recommended'; Targets = @(
        (New-RegTarget $testKey 'Var' 0), (New-RegTarget $testKey 'Yok' 0), (New-RegTarget $testKey 'Metin' 'yeni' 'String'), (New-RegTarget "$testKey\a\b" '' '' 'String')) })
    $selected.Clear()
    Click $ui.SelectButton; Click $ui.PreviewButton; Click $ui.ConfirmButton
    Assert 'Applied' (Test-Setting $settings[0])
    Assert 'Backup written' ((Read-Backup).Contains('test'))
    Invoke-Setting $settings[0]
    Assert 'Applying twice keeps the first backup' (@((Read-Backup)['test'] | Where-Object { $_.Name -eq 'Var' })[0].Value -eq 1)
    Click $ui.UndoAllButton; Click $ui.ConfirmButton
    $var = Read-Target $settings[0].Targets[0]; $yok = Read-Target $settings[0].Targets[1]; $metin = Read-Target $settings[0].Targets[2]
    Assert 'Existing value restored' ($var.Value -eq 1 -and $var.Type -eq 'DWord')
    Assert 'Missing value removed' (-not $yok.Existed)
    Assert 'Value type kept' ($metin.Value -eq '%TEMP%\x' -and $metin.Type -eq 'ExpandString')
    Assert 'Empty keys we created were removed' (-not (Open-RegKey "$testKey\a") -and (Open-RegKey $testKey))
    Assert 'Backup cleared' ((Read-Backup).Count -eq 0)

    # Power detection: the read functions return fake values, the system does not change
    & {
        $fake = @{}
        function Get-ActiveScheme { $fake.Scheme }
        function Read-Target($x) { @{ Existed = $true; Value = $fake.Mode } }
        function Get-PowerIndex { $fake.Cpu }
        $cases = @(
            @{ Name = 'Balanced + Best performance mode'; Scheme = $Balanced; Mode = $BestPerformance; Cpu = 5; Expected = $true }
            @{ Name = 'Balanced + normal mode'; Scheme = $Balanced; Mode = '00000000-0000-0000-0000-000000000000'; Cpu = 5; Expected = $false }
            @{ Name = 'High performance plan'; Scheme = $HighPerformance; Mode = ''; Cpu = 100; Expected = $true }
            @{ Name = 'Copied Ultimate Performance plan'; Scheme = '11111111-1111-1111-1111-111111111111'; Mode = ''; Cpu = 100; Expected = $true }
            @{ Name = 'Power saver plan'; Scheme = 'a1841308-3541-4fab-bc81-f71556f20b4a'; Mode = ''; Cpu = 5; Expected = $false }
        )
        foreach ($c in $cases) {
            $fake.Scheme = $c.Scheme; $fake.Mode = $c.Mode; $fake.Cpu = $c.Cpu
            Assert "Power detection: $($c.Name)" ((Test-PerformancePower) -eq $c.Expected)
        }
    }

    # Power setting: on a temporary plan that is not active
    $out = Invoke-PowerCfg '/duplicatescheme', '381b4222-f694-41f0-9685-ff5bb260df2e'
    if ($out -match '[0-9a-fA-F]{8}(-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}') { $tempPlan = $Matches[0].ToLowerInvariant() }
    Assert 'The temporary plan is not active' ($tempPlan -and $tempPlan -ne $planBefore)
    $usb = @{ Id = 'usb'; Title = 'USB'; Targets = @(@{ Kind = 'PowerIndex'; Scheme = $tempPlan; Sub = $UsbSubgroup; Setting = $UsbSuspend; Value = 0 }) }
    $old = (Read-Target $usb.Targets[0]).Value
    Invoke-Setting $usb
    Assert "USB setting written (was $old)" ((Read-Target $usb.Targets[0]).Value -eq 0)
    Undo-Setting $usb
    Assert 'USB setting restored' ((Read-Target $usb.Targets[0]).Value -eq $old)
} finally {
    $window.Close()
    if ($tempPlan -and $tempPlan -ne $planBefore) { [void](Invoke-PowerCfg '/delete', $tempPlan) }
    [Microsoft.Win32.Registry]::CurrentUser.DeleteSubKeyTree('Software\FreshWindowsSetupTest', $false)
    if (Test-Path -LiteralPath $BackupDir) { Remove-Item -LiteralPath $BackupDir -Recurse }
}
Assert 'The active power plan did not change' ((Get-ActiveScheme) -eq $planBefore)
if ($failures) { Write-Output "$failures tests failed."; exit 1 } else { Write-Output 'All tests passed.' }
