param(
    [string]$UserSid,   # Used after elevation to check that the account is still the same
    [switch]$NoShow     # The tests control the window themselves
)

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase
. (Join-Path $PSScriptRoot 'Engine.ps1')
. (Join-Path $PSScriptRoot 'Catalog.ps1')

if (-not $NoShow) { Import-OldBackup }
$Lang = Read-Language

$currentSid = [Security.Principal.WindowsIdentity]::GetCurrent().User.Value
if ($UserSid -and $UserSid -ne $currentSid) {
    [void][Windows.MessageBox]::Show((T 'Administrator rights were granted with a different user account. The app is closing because settings would be written to the wrong account. Open it normally to use the settings that do not need administrator rights.' 'Yönetici izni başka bir kullanıcı hesabıyla verildi. Ayarlar yanlış hesaba yazılacağı için uygulama kapanıyor. Uygulamayı normal şekilde açarak yönetici gerektirmeyen ayarları kullanabilirsin.'), 'Windows Optimizer')
    exit 1
}

[xml]$xaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="Windows Optimizer" Width="980" Height="720" MinWidth="820" MinHeight="560"
        WindowStartupLocation="CenterScreen" Background="#14171C" Foreground="#E8EAED"
        FontFamily="Segoe UI" FontSize="14" UseLayoutRounding="True" TextOptions.TextFormattingMode="Display">
  <Window.Resources>
    <Style x:Key="Nav" TargetType="RadioButton">
      <Setter Property="Foreground" Value="#A9B0BA"/><Setter Property="Margin" Value="0,2"/><Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="RadioButton">
        <Border x:Name="B" CornerRadius="6" Padding="14,10" Background="Transparent" BorderThickness="1" BorderBrush="Transparent"><ContentPresenter/></Border>
        <ControlTemplate.Triggers>
          <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="B" Property="Background" Value="#20252D"/></Trigger>
          <Trigger Property="IsChecked" Value="True"><Setter TargetName="B" Property="Background" Value="#2A313B"/><Setter Property="Foreground" Value="#FFFFFF"/></Trigger>
          <Trigger Property="IsKeyboardFocused" Value="True"><Setter TargetName="B" Property="BorderBrush" Value="#F0A43A"/></Trigger>
        </ControlTemplate.Triggers>
      </ControlTemplate></Setter.Value></Setter>
    </Style>
    <Style TargetType="Button">
      <Setter Property="Foreground" Value="#E8EAED"/><Setter Property="Background" Value="#2A313B"/><Setter Property="Cursor" Value="Hand"/><Setter Property="Padding" Value="16,9"/>
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="Button">
        <Border x:Name="B" CornerRadius="6" Background="{TemplateBinding Background}" Padding="{TemplateBinding Padding}" BorderThickness="1" BorderBrush="Transparent"><ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/></Border>
        <ControlTemplate.Triggers>
          <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="B" Property="Opacity" Value="0.85"/></Trigger>
          <Trigger Property="IsKeyboardFocused" Value="True"><Setter TargetName="B" Property="BorderBrush" Value="#FFFFFF"/></Trigger>
          <Trigger Property="IsEnabled" Value="False"><Setter TargetName="B" Property="Opacity" Value="0.4"/></Trigger>
        </ControlTemplate.Triggers>
      </ControlTemplate></Setter.Value></Setter>
    </Style>
    <Style x:Key="Primary" TargetType="Button" BasedOn="{StaticResource {x:Type Button}}">
      <Setter Property="Background" Value="#F0A43A"/><Setter Property="Foreground" Value="#1A1307"/><Setter Property="FontWeight" Value="SemiBold"/>
    </Style>
    <Style TargetType="CheckBox">
      <Setter Property="Foreground" Value="#E8EAED"/><Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="CheckBox">
        <DockPanel Background="Transparent">
          <Border x:Name="Box" Width="16" Height="16" CornerRadius="4" BorderThickness="1.5" BorderBrush="#7F8894" Background="Transparent" VerticalAlignment="Center">
            <Path x:Name="Tick" Data="M 2.5,6.5 L 5.5,9.5 L 10.5,3.5" Stroke="#1A1307" StrokeThickness="2" Visibility="Collapsed"/>
          </Border>
          <ContentPresenter Margin="8,0,0,0" VerticalAlignment="Center"/>
        </DockPanel>
        <ControlTemplate.Triggers>
          <Trigger Property="IsChecked" Value="True"><Setter TargetName="Box" Property="Background" Value="#F0A43A"/><Setter TargetName="Box" Property="BorderBrush" Value="#F0A43A"/><Setter TargetName="Tick" Property="Visibility" Value="Visible"/></Trigger>
          <Trigger Property="IsKeyboardFocused" Value="True"><Setter TargetName="Box" Property="BorderBrush" Value="#FFFFFF"/></Trigger>
          <Trigger Property="IsEnabled" Value="False"><Setter TargetName="Box" Property="Opacity" Value="0.35"/></Trigger>
        </ControlTemplate.Triggers>
      </ControlTemplate></Setter.Value></Setter>
    </Style>
    <Style TargetType="ScrollBar">
      <Setter Property="Width" Value="8"/><Setter Property="MinWidth" Value="8"/>
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="ScrollBar">
        <Track x:Name="PART_Track" IsDirectionReversed="True"><Track.Thumb><Thumb><Thumb.Template><ControlTemplate TargetType="Thumb"><Border CornerRadius="4" Background="#3A424E"/></ControlTemplate></Thumb.Template></Thumb></Track.Thumb></Track>
      </ControlTemplate></Setter.Value></Setter>
    </Style>
  </Window.Resources>
  <Grid>
    <Grid.ColumnDefinitions><ColumnDefinition Width="220"/><ColumnDefinition/></Grid.ColumnDefinitions>
    <Border Background="#1A1E25" Padding="14,22">
      <DockPanel>
        <StackPanel DockPanel.Dock="Bottom">
          <StackPanel Orientation="Horizontal" Margin="0,0,0,12">
            <RadioButton x:Name="LangTr" GroupName="Lang" Tag="tr" Style="{StaticResource Nav}" Content="TR" ToolTip="Türkçe"/>
            <RadioButton x:Name="LangEn" GroupName="Lang" Tag="en" Style="{StaticResource Nav}" Content="EN" ToolTip="English" Margin="4,2,0,2"/>
          </StackPanel>
          <TextBlock x:Name="AdminText" TextWrapping="Wrap" Foreground="#A9B0BA" FontSize="12" Margin="6,0,6,10"/>
          <Button x:Name="AdminButton"/>
        </StackPanel>
        <StackPanel>
          <TextBlock Text="Windows" FontSize="20" FontWeight="Bold" Margin="6,0,0,0"/>
          <TextBlock Text="Optimizer" FontSize="20" Foreground="#F0A43A" Margin="6,-4,0,20"/>
          <RadioButton x:Name="NavRecommended" Style="{StaticResource Nav}" IsChecked="True"/>
          <RadioButton x:Name="NavOptional" Style="{StaticResource Nav}"/>
          <RadioButton x:Name="NavAdvanced" Style="{StaticResource Nav}"/>
          <RadioButton x:Name="NavApps" Style="{StaticResource Nav}"/>
          <RadioButton x:Name="NavInstall" Style="{StaticResource Nav}"/>
          <RadioButton x:Name="NavSystem" Style="{StaticResource Nav}"/>
        </StackPanel>
      </DockPanel>
    </Border>
    <Grid Grid.Column="1" Margin="28,22,28,18">
      <Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition/><RowDefinition Height="Auto"/></Grid.RowDefinitions>
      <StackPanel Margin="0,0,0,14">
        <TextBlock x:Name="PageTitle" FontSize="24" FontWeight="SemiBold"/>
        <TextBlock x:Name="PageInfo" Foreground="#A9B0BA" TextWrapping="Wrap" Margin="0,4,0,0"/>
      </StackPanel>
      <ScrollViewer x:Name="Scroller" Grid.Row="1" VerticalScrollBarVisibility="Auto" Focusable="False"><StackPanel x:Name="PageContent" Margin="0,0,10,0"/></ScrollViewer>
      <StackPanel x:Name="Footer" Grid.Row="2" Margin="0,14,0,0">
        <TextBlock x:Name="StatusText" TextWrapping="Wrap" Foreground="#A9B0BA" Margin="0,0,0,10"/>
        <CheckBox x:Name="RestorePoint" Margin="0,0,0,12"/>
        <DockPanel LastChildFill="False">
          <Button x:Name="SelectButton" Margin="0,0,10,0"/>
          <Button x:Name="UndoAllButton"/>
          <Button x:Name="PreviewButton" Style="{StaticResource Primary}" DockPanel.Dock="Right"/>
        </DockPanel>
      </StackPanel>
    </Grid>
    <Grid x:Name="Overlay" Grid.ColumnSpan="2" Background="#CC0B0D10" Visibility="Collapsed">
      <Border Background="#20252D" CornerRadius="10" Padding="26" Width="600" MaxHeight="540" VerticalAlignment="Center">
        <DockPanel>
          <TextBlock x:Name="OverlayTitle" DockPanel.Dock="Top" FontSize="20" FontWeight="SemiBold" Margin="0,0,0,12"/>
          <StackPanel DockPanel.Dock="Bottom" Orientation="Horizontal" HorizontalAlignment="Right" Margin="0,18,0,0">
            <Button x:Name="CancelButton"/>
            <Button x:Name="ConfirmButton" Style="{StaticResource Primary}" Margin="10,0,0,0"/>
          </StackPanel>
          <ScrollViewer VerticalScrollBarVisibility="Auto"><TextBlock x:Name="OverlayText" TextWrapping="Wrap" LineHeight="22"/></ScrollViewer>
        </DockPanel>
      </Border>
    </Grid>
  </Grid>
</Window>
'@

$window = [Windows.Markup.XamlReader]::Load((New-Object Xml.XmlNodeReader $xaml))
$ui = @{}
foreach ($node in $xaml.SelectNodes('//*[@*[local-name()="Name"]]')) {
    $name = $node.GetAttribute('Name', 'http://schemas.microsoft.com/winfx/2006/xaml')
    if ($name) { $found = $window.FindName($name); if ($found) { $ui[$name] = $found } }
}

$grey = '#A9B0BA'; $soft = '#C3C9D1'; $white = '#E8EAED'; $green = '#6CCB8B'; $amber = '#F0A43A'; $red = '#F0776C'
$apps = @()
$page = 'Recommended'
$isAdmin = Test-Administrator
$selected = @{}
$pending = $null

function ConvertTo-Brush($Hex) { [Windows.Media.BrushConverter]::new().ConvertFromString($Hex) }

function New-Text($Text, $Size = 14, $Color = $white, $Weight = 'Normal') {
    $t = New-Object Windows.Controls.TextBlock
    $t.Text = $Text; $t.FontSize = $Size; $t.Foreground = ConvertTo-Brush $Color; $t.FontWeight = $Weight; $t.TextWrapping = 'Wrap'
    $t
}

function New-Card($Child) {
    $b = New-Object Windows.Controls.Border
    $b.Background = ConvertTo-Brush '#1F242C'; $b.CornerRadius = 8; $b.Padding = '16,13'; $b.Margin = '0,0,0,8'; $b.Child = $Child
    $b
}

function Set-Status($Text = (T 'Backups are kept on this PC.' 'Yedekler bu bilgisayarda tutulur.'), $Color = $grey) {
    $ui.StatusText.Text = $Text
    $ui.StatusText.Foreground = ConvertTo-Brush $Color
}

# Rebuilds every text in the chosen language. Selections are kept because they are stored by id.
function Update-Language {
    $script:settings = @(Get-SetupSettings)
    $script:programs = @(Get-ProgramCatalog)
    $keep = T 'Nothing changes until you confirm, and every setting can be undone.' 'Onaylamadan hiçbir şey değişmez ve her ayar geri alınabilir.'
    $script:pages = @{
        Recommended = @((T 'Recommended' 'Önerilen'), "$(T 'Sensible on most PCs after a fresh Windows install.' 'Format sonrası çoğu bilgisayar için uygun ayarlar.') $keep")
        Optional    = @((T 'Optional' 'İsteğe bağlı'), "$(T 'A matter of taste or of your hardware. Choose only what you want.' 'Zevkine veya donanımına bağlı ayarlar. Yalnızca istediklerini seç.') $keep")
        Advanced    = @((T 'Advanced' 'Gelişmiş'), (T 'These can make your PC less secure or break features. Each one explains its effect before you can select it.' 'Bunlar bilgisayarının güvenliğini düşürebilir veya bazı özellikleri bozabilir. Her biri, seçmeden önce etkisini açıklar.'))
        Apps        = @((T 'Remove apps' 'Uygulama kaldır'), (T 'Apps that may have come with Windows. They are removed only from your account and can be reinstalled from the Microsoft Store. Data inside the app is deleted.' 'Windows ile gelmiş olabilecek uygulamalar. Yalnızca senin hesabından kaldırılır, Microsoft Store''dan yeniden kurulabilir. Uygulamanın kendi verileri silinir.'))
        Install     = @((T 'Install programs' 'Program kur'), (T 'Programs are installed in a separate window by winget, the Windows package manager. If it asks about a license, you answer there.' 'Programlar, Windows''un paket yöneticisi winget ile ayrı bir pencerede kurulur. Lisans sorusu çıkarsa o pencerede sen yanıtlarsın.'))
        System      = @((T 'System' 'Sistem'), (T 'Hardware, security and memory status. This page only reads.' 'Donanım, güvenlik ve bellek durumu. Bu sayfa yalnızca okur.'))
    }
    foreach ($name in $pages.Keys) { $ui["Nav$name"].Content = $pages[$name][0] }
    $ui.UndoAllButton.Content = T 'Undo all' 'Tümünü geri al'
    $ui.CancelButton.Content = T 'Cancel' 'Vazgeç'
    $ui.AdminButton.Content = T 'Open as administrator' 'Yönetici olarak aç'
    $ui.AdminText.Text = if ($isAdmin) { T 'Running as administrator.' 'Yönetici olarak çalışıyor.' } else { T 'Many settings need administrator rights.' 'Birçok ayar yönetici izni ister.' }
    $ui.RestorePoint.Content = if ($isAdmin) { T 'Create a Windows restore point first' 'Önce Windows geri yükleme noktası oluştur' } else { T 'Create a Windows restore point first (needs administrator)' 'Önce Windows geri yükleme noktası oluştur (yönetici izni gerekir)' }
    Set-Status
}

# Items that can be selected on the open page
function Get-PageItems {
    switch ($script:page) {
        'Apps' { $apps }
        'Install' { $programs }
        'System' { }
        default { $settings | Where-Object { $_.Level -eq $script:page } }
    }
}

function Update-Buttons {
    $n = @(Get-PageItems | Where-Object { $selected[$_.Id] }).Count
    $text = switch ($script:page) { 'Apps' { T 'Remove' 'Kaldır' } 'Install' { T 'Install' 'Kur' } default { T 'Preview' 'Önizle' } }
    $ui.PreviewButton.Content = if ($n) { "$text ($n)" } else { $text }
    $ui.PreviewButton.IsEnabled = $n -gt 0
    $ui.UndoAllButton.IsEnabled = (Read-Backup).Count -gt 0
}

function Add-Heading($Text) {
    $head = New-Text $Text 16 $white 'SemiBold'
    $head.Margin = if ($ui.PageContent.Children.Count) { '0,14,0,8' } else { '0,0,0,8' }
    [void]$ui.PageContent.Children.Add($head)
}

# Advanced items are selected only after their warning is accepted.
function Request-Risk($Item, $Check) {
    $text = "$($Item.Info)`n`n$(T 'How it can affect your PC' 'Bilgisayarını nasıl etkileyebilir')`n$($Item.Risk)`n`n$(T 'You can undo it later on this page.' 'Daha sonra bu sayfadan geri alabilirsin.')"
    Show-Overlay $Item.Title $text (T 'I understand, select it' 'Anladım, seç') @{ Type = 'Accept'; Items = @($Item); Check = $Check } $true
}

# Card with a checkbox. Button, if given, goes under the status label.
function Add-PickCard($Item, $Info, $Tags, $State, $Color, $CanPick, $Button) {
    if (-not $CanPick) { $selected.Remove($Item.Id) }
    $dock = New-Object Windows.Controls.DockPanel
    $side = New-Object Windows.Controls.StackPanel
    $side.Margin = '16,0,0,0'; $side.MinWidth = 90
    [Windows.Controls.DockPanel]::SetDock($side, 'Right')
    $label = New-Text $State 13 $Color 'SemiBold'
    $label.HorizontalAlignment = 'Right'
    [void]$side.Children.Add($label)
    if ($Button) {
        $Button.Padding = '12,5'; $Button.Margin = '0,8,0,0'; $Button.HorizontalAlignment = 'Right'
        [void]$side.Children.Add($Button)
    }
    [void]$dock.Children.Add($side)

    $body = New-Object Windows.Controls.StackPanel
    $check = New-Object Windows.Controls.CheckBox
    $check.Content = New-Text $Item.Title 15 $white 'SemiBold'
    $check.Tag = $Item; $check.IsEnabled = $CanPick; $check.IsChecked = [bool]$selected[$Item.Id]
    [Windows.Automation.AutomationProperties]::SetName($check, $Item.Title)
    $check.Add_Checked({ param($src)
        $item = $src.Tag
        if ($item.Level -eq 'Advanced' -and -not $selected[$item.Id]) { $src.IsChecked = $false; Request-Risk $item $src; return }
        $selected[$item.Id] = $true
        Update-Buttons
    })
    $check.Add_Unchecked({ param($src) $selected.Remove($src.Tag.Id); Update-Buttons })
    [void]$body.Children.Add($check)
    $line = New-Text $Info 14 $soft
    $line.Margin = '24,5,0,0'
    [void]$body.Children.Add($line)
    if ($Tags) {
        $line = New-Text ($Tags -join ' · ') 13 $grey
        $line.Margin = '24,5,0,0'
        [void]$body.Children.Add($line)
    }
    [void]$dock.Children.Add($body)
    [void]$ui.PageContent.Children.Add((New-Card $dock))
}

function Show-SettingsPage {
    $backup = Read-Backup
    $group = $null
    foreach ($s in Get-PageItems) {
        if ($s.Group -ne $group) { $group = $s.Group; Add-Heading $group }
        $problem = $null
        try { $ok = Test-Setting $s } catch { $ok = $false; $problem = $_.Exception.Message }
        $locked = $s.Admin -and -not $isAdmin
        $state = if ($problem) { (T 'Not supported' 'Desteklenmiyor'), $grey }
            elseif ($ok -and $s.Level -eq 'Advanced') { (T 'Set' 'Ayarlı'), $red }
            elseif ($ok) { (T 'Set' 'Ayarlı'), $green }
            elseif ($locked) { (T 'Needs administrator' 'Yönetici gerekli'), $grey }
            else { (T 'Not set' 'Ayarlanmadı'), $(if ($s.Level -eq 'Recommended') { $amber } else { $grey }) }
        $undo = $null
        if ($backup.Contains($s.Id)) {
            $undo = New-Object Windows.Controls.Button
            $undo.Content = T 'Undo' 'Geri al'; $undo.Tag = $s; $undo.IsEnabled = -not $locked
            $undo.Add_Click({ param($src) Start-Undo @($src.Tag) })
        }
        $tags = @()
        if ($s.Reboot) { $tags += T 'Takes effect after a restart' 'Yeniden başlatınca etkinleşir' }
        if ($s.Relogin) { $tags += T 'Takes effect after you sign out and in' 'Oturumu kapatıp açınca etkinleşir' }
        Add-PickCard $s $(if ($problem) { $problem } else { $s.Info }) $tags $state[0] $state[1] (-not ($ok -or $locked -or $problem)) $undo
    }
}

function Show-AppsPage {
    $installed = Get-InstalledStoreApps
    $start = @(Get-StartApps)
    $script:apps = @(Get-RemovableCatalog | Where-Object { $installed[$_.Id] })
    foreach ($a in $apps) {
        $family = $installed[$a.Id].PackageFamilyName
        $entry = @($start | Where-Object { $_.AppID -like "$family!*" })
        $where = if ($entry) { "$(T 'In Start as' 'Başlat''taki adı'): $($entry[0].Name)" } else { T 'Not shown in Start' 'Başlat menüsünde görünmez' }
        $kind = if ($a.Level -eq 'Recommended') { T 'Recommended' 'Önerilen' } else { T 'Remove it if you do not use it' 'Kullanmıyorsan kaldırabilirsin' }
        Add-PickCard $a $a.Info @($kind, $where) (T 'On this PC' 'Bilgisayarında var') $grey $true
    }
    if (-not $apps) { [void]$ui.PageContent.Children.Add((New-Text (T 'None of the listed apps are on this PC.' 'Listedeki uygulamaların hiçbiri bilgisayarında yok.') 14 $soft)) }

    $removed = @(Get-RemovedApps | Where-Object { -not $installed[$_.Id] })
    if ($removed) { Add-Heading (T 'Removed with this app' 'Bu araçla kaldırılanlar') }
    foreach ($r in $removed) {
        $dock = New-Object Windows.Controls.DockPanel
        $open = New-Object Windows.Controls.Button
        $open.Content = T 'Open in Store' 'Mağazada aç'; $open.Padding = '12,5'; $open.Tag = $r.Family
        $open.Add_Click({ param($src) Start-Process "ms-windows-store://pdp/?PFN=$($src.Tag)" })
        [Windows.Controls.DockPanel]::SetDock($open, 'Right')
        [void]$dock.Children.Add($open)
        $name = New-Text $r.Title 15
        $name.VerticalAlignment = 'Center'
        [void]$dock.Children.Add($name)
        [void]$ui.PageContent.Children.Add((New-Card $dock))
    }
}

function Show-InstallPage {
    $names = @(Get-InstalledProgramNames)
    foreach ($p in $programs) {
        $has = [bool](Test-ProgramInstalled $p $names)
        $state = if ($has) { (T 'Installed' 'Kurulu'), $green } else { (T 'Not installed' 'Kurulu değil'), $grey }
        Add-PickCard $p $p.Info @($(if ($p.Level -eq 'Recommended') { T 'Recommended' 'Önerilen' } else { T 'Optional' 'İsteğe bağlı' })) $state[0] $state[1] (-not $has)
    }
    Add-Heading (T 'Drivers' 'Sürücüler')
    [void]$ui.PageContent.Children.Add((New-Text (T 'Get graphics and motherboard drivers from the manufacturer''s own site.' 'Ekran kartı ve anakart sürücülerini üreticinin kendi sitesinden kur.') 14 $soft))
    $row = New-Object Windows.Controls.WrapPanel
    $row.Margin = '0,10,0,0'
    foreach ($l in @(
            @{ Text = 'NVIDIA'; Url = 'https://www.nvidia.com/' + (T 'en-us' 'tr-tr') + '/drivers/' }
            @{ Text = 'AMD'; Url = 'https://www.amd.com/en/support/download/drivers.html' }
            @{ Text = 'Intel'; Url = 'https://www.intel.com/content/www/us/en/download-center/home.html' }
        )) {
        $b = New-Object Windows.Controls.Button
        $b.Content = $l.Text; $b.Tag = $l.Url; $b.Margin = '0,0,8,0'
        $b.Add_Click({ param($src) Start-Process $src.Tag })
        [void]$row.Children.Add($b)
    }
    [void]$ui.PageContent.Children.Add($row)
}

function Add-CheckCards($Checks) {
    $look = @{ Ok = @((T 'OK' 'Sorun yok'), $green); Bad = @((T 'Check this' 'Kontrol et'), $amber); Unknown = @((T 'Unknown' 'Belirsiz'), $grey); Info = @((T 'Info' 'Bilgi'), '#7FB2E5') }
    foreach ($c in $Checks) {
        $dock = New-Object Windows.Controls.DockPanel
        $label = New-Text $look[$c.State][0] 13 $look[$c.State][1] 'SemiBold'
        $label.Margin = '16,0,0,0'
        [Windows.Controls.DockPanel]::SetDock($label, 'Right')
        [void]$dock.Children.Add($label)
        $body = New-Object Windows.Controls.StackPanel
        [void]$body.Children.Add((New-Text $c.Title 15 $white 'SemiBold'))
        [void]$body.Children.Add((New-Text $c.Detail 14 $soft))
        [void]$dock.Children.Add($body)
        [void]$ui.PageContent.Children.Add((New-Card $dock))
    }
}

function Show-SystemPage {
    Add-Heading (T 'Hardware' 'Donanım')
    Add-CheckCards (Get-SystemChecks)
    Add-Heading (T 'Security' 'Güvenlik')
    Add-CheckCards (Get-SecurityChecks)
    Add-Heading (T 'Apps using the most memory' 'En çok bellek kullanan uygulamalar')
    $list = New-Object Windows.Controls.StackPanel
    foreach ($a in Get-TopMemoryApps) {
        $row = New-Object Windows.Controls.DockPanel
        $row.Margin = '0,3'
        $mb = New-Text ('{0:N0} MB' -f $a.MB) 13 $grey
        [Windows.Controls.DockPanel]::SetDock($mb, 'Right')
        [void]$row.Children.Add($mb)
        [void]$row.Children.Add((New-Text $a.Name 13))
        [void]$list.Children.Add($row)
    }
    [void]$ui.PageContent.Children.Add((New-Card $list))
    $start = New-Object Windows.Controls.Button
    $start.Content = T 'Open startup apps' 'Başlangıç uygulamalarını aç'; $start.HorizontalAlignment = 'Left'
    $start.Add_Click({ Start-Process 'ms-settings:startupapps' })
    [void]$ui.PageContent.Children.Add($start)
}

function Show-Page($Name) {
    $script:page = $Name
    $isSettings = $Name -in 'Recommended', 'Optional', 'Advanced'
    $ui.PageTitle.Text = $pages[$Name][0]; $ui.PageInfo.Text = $pages[$Name][1]
    $ui.PageContent.Children.Clear()
    $ui.Scroller.ScrollToTop()
    $ui.Footer.Visibility = if ($Name -eq 'System') { 'Collapsed' } else { 'Visible' }
    $ui.RestorePoint.Visibility = $ui.UndoAllButton.Visibility = if ($isSettings) { 'Visible' } else { 'Collapsed' }
    $ui.SelectButton.Visibility = if ($Name -in 'Optional', 'Advanced') { 'Collapsed' } else { 'Visible' }
    $ui.SelectButton.Content = if ($Name -eq 'Recommended') { T 'Select all' 'Tümünü seç' } else { T 'Select recommended' 'Önerilenleri seç' }
    $window.Cursor = [Windows.Input.Cursors]::Wait
    try {
        switch ($Name) {
            'Apps' { Show-AppsPage }
            'Install' { Show-InstallPage }
            'System' { Show-SystemPage }
            default { Show-SettingsPage }
        }
        Update-Buttons
    } catch {
        [void]$ui.PageContent.Children.Add((New-Text "$(T 'This page could not be loaded' 'Bu sayfa yüklenemedi'): $($_.Exception.Message)" 14 $amber))
    } finally { $window.Cursor = $null }
}

function Show-Overlay($Title, $Text, $Confirm, $Action, $Danger = $false) {
    $script:pending = $Action
    $ui.OverlayTitle.Text = $Title; $ui.OverlayText.Text = $Text; $ui.ConfirmButton.Content = $Confirm
    $ui.OverlayTitle.Foreground = ConvertTo-Brush $(if ($Danger) { $red } else { $white })
    $ui.ConfirmButton.Background = ConvertTo-Brush $(if ($Danger) { $red } else { $amber })
    $ui.Overlay.Visibility = 'Visible'
    [void]$ui.CancelButton.Focus()
}

function Hide-Overlay { $script:pending = $null; $ui.Overlay.Visibility = 'Collapsed' }

function Start-Preview {
    $items = @(Get-PageItems | Where-Object { $selected[$_.Id] })
    if (-not $items) { return }
    $names = ($items | ForEach-Object { "    $($_.Title)" }) -join "`n"
    switch ($script:page) {
        'Apps' { Show-Overlay (T 'These will be removed' 'Şunlar kaldırılacak') "$names`n`n$(T 'Data inside these apps is deleted too. You can reinstall them from the Microsoft Store.' 'Bu uygulamaların içindeki veriler de silinir. Yeniden kurmak için Microsoft Store kullanılır.')" (T 'Remove' 'Kaldır') @{ Type = 'Remove'; Items = $items } }
        'Install' { Show-Overlay (T 'These will be installed' 'Şunlar kurulacak') "$names`n`n$(T 'The installation starts in a separate window and uses the internet.' 'Kurulum ayrı bir pencerede başlar ve internet kullanır.')" (T 'Install' 'Kur') @{ Type = 'Install'; Items = $items } }
        default {
            $text = foreach ($s in $items) { $s.Title; Get-SettingPreview $s | ForEach-Object { "    $_" }; '' }
            Show-Overlay (T 'These will change' 'Şunlar değişecek') (($text -join "`n").Trim()) (T 'Apply' 'Uygula') @{ Type = 'Apply'; Items = $items } ($script:page -eq 'Advanced')
        }
    }
}

function Start-Install($Items) {
    if (-not (Get-Command winget.exe -ErrorAction SilentlyContinue)) {
        Set-Status (T 'winget was not found. Update "App Installer" in the Microsoft Store and try again.' 'winget bulunamadı. Microsoft Store''dan "Uygulama Yükleyicisi"ni güncelleyip yeniden dene.') $amber
        return
    }
    Start-Process cmd.exe -ArgumentList "/k title Windows Optimizer & $(Get-InstallCommand $Items)"
    foreach ($p in $Items) { $selected.Remove($p.Id) }
    Set-Status (T 'The installation started in a separate window. Follow it there.' 'Kurulum ayrı pencerede başladı. Sonucu o pencereden takip et.')
    Show-Page 'Install'
}

function Start-Undo($Items) {
    $text = "$(T 'The previous values will be restored for:' 'Eski değerleri geri yüklenecek:')`n`n" + (($Items | ForEach-Object { "    $($_.Title)" }) -join "`n")
    Show-Overlay (T 'Undo' 'Geri al') $text (T 'Undo' 'Geri al') @{ Type = 'Undo'; Items = $Items }
}

function Complete-Pending {
    $job = $script:pending
    Hide-Overlay
    if (-not $job) { return }
    if ($job.Type -eq 'Accept') { $selected[$job.Items[0].Id] = $true; $job.Check.IsChecked = $true; return }
    if ($job.Type -eq 'Install') { Start-Install $job.Items; return }
    $window.Cursor = [Windows.Input.Cursors]::Wait
    try {
        if ($job.Type -eq 'Apply' -and $ui.RestorePoint.IsChecked) {
            try { New-SafetyRestorePoint } catch {
                Set-Status "$(T 'The restore point could not be created, so nothing was changed.' 'Geri yükleme noktası oluşturulamadı, bu yüzden hiçbir ayar değişmedi.') $($_.Exception.Message) $(T 'Clear the checkbox to continue without it.' 'İstersen kutunun işaretini kaldırıp devam et.')" $amber
                return
            }
        }
        $done = @(); $failed = @()
        foreach ($s in $job.Items) {
            try {
                switch ($job.Type) { 'Apply' { Invoke-Setting $s } 'Undo' { Undo-Setting $s } 'Remove' { Remove-StoreApp $s } }
                $selected.Remove($s.Id)
                $done += $s
            } catch { $failed += "$($s.Title): $($_.Exception.Message)" }
        }
        $msg = switch ($job.Type) {
            'Apply' { T "Settings applied: $($done.Count)." "$($done.Count) ayar uygulandı." }
            'Undo' { T "Settings undone: $($done.Count)." "$($done.Count) ayar geri alındı." }
            'Remove' { T "Apps removed: $($done.Count)." "$($done.Count) uygulama kaldırıldı." }
        }
        if ($done | Where-Object { $_.Reboot }) { $msg += ' ' + (T 'Restart the PC for everything to take effect.' 'Hepsinin etkinleşmesi için bilgisayarı yeniden başlat.') }
        elseif ($done | Where-Object { $_.Relogin }) { $msg += ' ' + (T 'Sign out and in for everything to take effect.' 'Hepsinin etkinleşmesi için oturumu kapatıp aç.') }
        if ($failed) { Set-Status "$msg $(T 'Failed' 'Başarısız'): $($failed -join ' | ')" $amber } else { Set-Status $msg $green }
        Show-Page $script:page
    } finally { $window.Cursor = $null }
}

$needAdmin = { T 'Use "Open as administrator" at the bottom left to select the locked settings.' 'Kilitli ayarları seçmek için sol alttan "Yönetici olarak aç" düğmesini kullan.' }

foreach ($name in 'Recommended', 'Optional', 'Advanced', 'Apps', 'Install', 'System') {
    $ui["Nav$name"].Tag = $name
    $ui["Nav$name"].Add_Checked({ param($src)
        if ($src.Tag -eq 'Advanced' -and -not $isAdmin) { Set-Status (& $needAdmin) $amber } else { Set-Status }
        Show-Page $src.Tag
    })
}
$ui.SelectButton.Add_Click({
    foreach ($i in Get-PageItems) { if ($i.Level -eq 'Recommended') { $selected[$i.Id] = $true } }
    if ($script:page -eq 'Recommended' -and -not $isAdmin -and @(Get-PageItems | Where-Object { $_.Admin -and -not (Test-Setting $_) })) { Set-Status (& $needAdmin) $amber }
    Show-Page $script:page
})
$ui.PreviewButton.Add_Click({ Start-Preview })
$ui.UndoAllButton.Add_Click({
    $backup = Read-Backup
    $items = @($settings | Where-Object { $backup.Contains($_.Id) -and ($isAdmin -or -not $_.Admin) })
    if (-not $items) { Set-Status (T 'Open the app as administrator to undo the remaining settings.' 'Kalan ayarları geri almak için uygulamayı yönetici olarak aç.') $amber; return }
    [array]::Reverse($items)   # The power plan goes back last
    Start-Undo $items
})
$ui.CancelButton.Add_Click({ Hide-Overlay })
# Not IsCancel on the button: in a dialog window that would close the whole app.
$window.Add_PreviewKeyDown({ param($src, $e)
    if ($e.Key -eq 'Escape' -and $ui.Overlay.Visibility -eq 'Visible') { Hide-Overlay; $e.Handled = $true }
})
$ui.ConfirmButton.Add_Click({ Complete-Pending })
$ui.AdminButton.Add_Click({
    $arguments = '-NoProfile -ExecutionPolicy Bypass -STA -WindowStyle Hidden -File "{0}" -UserSid {1}' -f $PSCommandPath, $currentSid
    try { Start-Process "$PSHOME\powershell.exe" -Verb RunAs -ArgumentList $arguments; $window.Close() }
    catch { Set-Status (T 'Administrator rights were not granted.' 'Yönetici izni verilmedi.') }
})

if ($isAdmin) { $ui.AdminButton.Visibility = 'Collapsed' } else { $ui.RestorePoint.IsEnabled = $false }
$ui[$(if ($Lang -eq 'tr') { 'LangTr' } else { 'LangEn' })].IsChecked = $true
foreach ($name in 'LangEn', 'LangTr') {
    $ui[$name].Add_Checked({ param($src)
        Save-Language $src.Tag
        Update-Language
        Show-Page $script:page
    })
}
Update-Language

if (-not $NoShow) {
    Show-Page 'Recommended'
    [void]$window.ShowDialog()
}
