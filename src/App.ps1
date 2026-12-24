param(
    [string]$UserSid,   # Yönetici olarak yeniden başlatırken asıl kullanıcıyı doğrulamak için
    [switch]$NoShow     # Testler pencereyi kendisi yönetir
)

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase
. (Join-Path $PSScriptRoot 'Engine.ps1')

$currentSid = [Security.Principal.WindowsIdentity]::GetCurrent().User.Value
if ($UserSid -and $UserSid -ne $currentSid) {
    [void][Windows.MessageBox]::Show('Yönetici izni başka bir kullanıcı hesabıyla verildi. Ayarlar yanlış hesaba yazılacağı için uygulama kapanıyor. Uygulamayı normal şekilde açarak yönetici gerektirmeyen ayarları kullanabilirsin.', 'CS2 FACEIT Optimizer')
    exit 1
}

[xml]$xaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="CS2 FACEIT Optimizer" Width="980" Height="720" MinWidth="820" MinHeight="560"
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
          <TextBlock x:Name="AdminText" TextWrapping="Wrap" Foreground="#A9B0BA" FontSize="12" Margin="6,0,6,10"/>
          <Button x:Name="AdminButton" Content="Yönetici olarak aç"/>
        </StackPanel>
        <StackPanel>
          <TextBlock Text="CS2 FACEIT" FontSize="20" FontWeight="Bold" Margin="6,0,0,0"/>
          <TextBlock Text="Optimizer" FontSize="20" Foreground="#F0A43A" Margin="6,-4,0,20"/>
          <RadioButton x:Name="NavSettings" Style="{StaticResource Nav}" Content="Ayarlar" IsChecked="True"/>
          <RadioButton x:Name="NavFaceit" Style="{StaticResource Nav}" Content="FACEIT kontrolü"/>
          <RadioButton x:Name="NavSystem" Style="{StaticResource Nav}" Content="Sistem"/>
          <RadioButton x:Name="NavTips" Style="{StaticResource Nav}" Content="CS2 önerileri"/>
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
        <CheckBox x:Name="RestorePoint" Content="Önce Windows geri yükleme noktası oluştur" Margin="0,0,0,12"/>
        <DockPanel LastChildFill="False">
          <Button x:Name="RecommendedButton" Content="Önerilenleri seç"/>
          <Button x:Name="UndoAllButton" Content="Tümünü geri al" Margin="10,0,0,0"/>
          <Button x:Name="PreviewButton" Style="{StaticResource Primary}" Content="Önizle" DockPanel.Dock="Right"/>
        </DockPanel>
      </StackPanel>
    </Grid>
    <Grid x:Name="Overlay" Grid.ColumnSpan="2" Background="#CC0B0D10" Visibility="Collapsed">
      <Border Background="#20252D" CornerRadius="10" Padding="26" Width="600" MaxHeight="540" VerticalAlignment="Center">
        <DockPanel>
          <TextBlock x:Name="OverlayTitle" DockPanel.Dock="Top" FontSize="20" FontWeight="SemiBold" Margin="0,0,0,12"/>
          <StackPanel DockPanel.Dock="Bottom" Orientation="Horizontal" HorizontalAlignment="Right" Margin="0,18,0,0">
            <Button x:Name="CancelButton" Content="Vazgeç" IsCancel="True"/>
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

$settings = @(Get-OptimizerSettings)
$isAdmin = Test-Administrator
$selected = @{}
$pending = $null

$pages = @{
    Settings = @('Ayarlar', 'Ayarlı: bu ayar sende zaten yapılmış. Ayarlanmadı: istersen seçip uygulayabilirsin. Onaylamadan hiçbir şey değişmez.')
    Faceit   = @('FACEIT kontrolü', 'FACEIT Anti-Cheat bu Windows korumalarını isteyebilir. Bu sayfa yalnızca okur; hiçbirini değiştirmez.')
    System   = @('Sistem', 'Oyun performansını etkileyen donanım ve bellek durumu.')
    Tips     = @('CS2 önerileri', 'Bunları oyunun içinden kendin ayarlarsın. Uygulama CS2 dosyalarına dokunmaz.')
}

function ConvertTo-Brush($Hex) { [Windows.Media.BrushConverter]::new().ConvertFromString($Hex) }

function New-Text($Text, $Size = 14, $Color = '#E8EAED', $Weight = 'Normal') {
    $t = New-Object Windows.Controls.TextBlock
    $t.Text = $Text; $t.FontSize = $Size; $t.Foreground = ConvertTo-Brush $Color; $t.FontWeight = $Weight; $t.TextWrapping = 'Wrap'
    $t
}

function New-Card($Child) {
    $b = New-Object Windows.Controls.Border
    $b.Background = ConvertTo-Brush '#1F242C'; $b.CornerRadius = 8; $b.Padding = '16,13'; $b.Margin = '0,0,0,8'; $b.Child = $Child
    $b
}

function Set-Status($Text, $Color = '#A9B0BA') {
    $ui.StatusText.Text = $Text
    $ui.StatusText.Foreground = ConvertTo-Brush $Color
}

function Update-Buttons {
    $n = @($settings | Where-Object { $selected[$_.Id] }).Count
    $ui.PreviewButton.Content = if ($n) { "Önizle ($n)" } else { 'Önizle' }
    $ui.PreviewButton.IsEnabled = $n -gt 0
    $ui.UndoAllButton.IsEnabled = (Read-Backup).Count -gt 0
}

function Show-SettingsPage {
    $backup = Read-Backup
    foreach ($s in $settings) {
        $problem = $null
        try { $ok = Test-Setting $s } catch { $ok = $false; $problem = $_.Exception.Message }
        $locked = $s.Admin -and -not $isAdmin
        $canPick = -not ($ok -or $locked -or $problem)
        if (-not $canPick) { $selected.Remove($s.Id) }

        $grid = New-Object Windows.Controls.DockPanel
        $side = New-Object Windows.Controls.StackPanel
        $side.Margin = '16,0,0,0'; $side.MinWidth = 90
        [Windows.Controls.DockPanel]::SetDock($side, 'Right')
        $state = if ($problem) { 'Desteklenmiyor', '#A9B0BA' } elseif ($ok) { 'Ayarlı', '#6CCB8B' } elseif ($locked) { 'Yönetici gerekli', '#A9B0BA' } elseif ($s.Recommended) { 'Ayarlanmadı', '#F0A43A' } else { 'Ayarlanmadı', '#A9B0BA' }
        $label = New-Text $state[0] 13 $state[1] 'SemiBold'
        $label.HorizontalAlignment = 'Right'
        [void]$side.Children.Add($label)
        if ($backup.Contains($s.Id)) {
            $undo = New-Object Windows.Controls.Button
            $undo.Content = 'Geri al'; $undo.Padding = '12,5'; $undo.Margin = '0,8,0,0'; $undo.HorizontalAlignment = 'Right'; $undo.Tag = $s; $undo.IsEnabled = -not $locked
            $undo.Add_Click({ param($src) Start-Undo @($src.Tag) })
            [void]$side.Children.Add($undo)
        }
        [void]$grid.Children.Add($side)

        $body = New-Object Windows.Controls.StackPanel
        $check = New-Object Windows.Controls.CheckBox
        $title = New-Text $s.Title 15 '#E8EAED' 'SemiBold'
        $check.Content = $title; $check.Tag = $s.Id; $check.IsEnabled = $canPick; $check.IsChecked = [bool]$selected[$s.Id]
        [Windows.Automation.AutomationProperties]::SetName($check, $s.Title)
        $check.Add_Checked({ param($src) $selected[$src.Tag] = $true; Update-Buttons })
        $check.Add_Unchecked({ param($src) $selected.Remove($src.Tag); Update-Buttons })
        [void]$body.Children.Add($check)
        $tags = @($(if ($s.Recommended) { 'Önerilen' } else { 'İsteğe bağlı' }))
        if ($s.Admin) { $tags += 'yönetici izni ister' }
        if ($s.Reboot) { $tags += 'yeniden başlatma ister' }
        $info = New-Text $(if ($problem) { $problem } else { $s.Info }) 14 '#C3C9D1'
        $info.Margin = '22,5,0,0'
        [void]$body.Children.Add($info)
        $tag = New-Text ($tags -join ' · ') 13 '#A9B0BA'
        $tag.Margin = '22,5,0,0'
        [void]$body.Children.Add($tag)
        [void]$grid.Children.Add($body)
        [void]$ui.PageContent.Children.Add((New-Card $grid))
    }
    Update-Buttons
}

function Add-CheckCards($Checks) {
    $look = @{ Ok = @('Sorun yok', '#6CCB8B'); Bad = @('Kontrol et', '#F0A43A'); Unknown = @('Belirsiz', '#A9B0BA'); Info = @('Bilgi', '#7FB2E5') }
    foreach ($c in $Checks) {
        $dock = New-Object Windows.Controls.DockPanel
        $label = New-Text $look[$c.State][0] 13 $look[$c.State][1] 'SemiBold'
        $label.Margin = '16,0,0,0'
        [Windows.Controls.DockPanel]::SetDock($label, 'Right')
        [void]$dock.Children.Add($label)
        $body = New-Object Windows.Controls.StackPanel
        [void]$body.Children.Add((New-Text $c.Title 15 '#E8EAED' 'SemiBold'))
        [void]$body.Children.Add((New-Text $c.Detail 14 '#C3C9D1'))
        [void]$dock.Children.Add($body)
        [void]$ui.PageContent.Children.Add((New-Card $dock))
    }
}

function Show-SystemPage {
    Add-CheckCards (Get-SystemChecks)
    $head = New-Text 'En çok bellek kullanan uygulamalar' 16 '#E8EAED' 'SemiBold'
    $head.Margin = '0,12,0,8'
    [void]$ui.PageContent.Children.Add($head)
    $list = New-Object Windows.Controls.StackPanel
    foreach ($a in Get-TopMemoryApps) {
        $row = New-Object Windows.Controls.DockPanel
        $row.Margin = '0,3'
        $mb = New-Text ('{0:N0} MB' -f $a.MB) 13 '#A9B0BA'
        [Windows.Controls.DockPanel]::SetDock($mb, 'Right')
        [void]$row.Children.Add($mb)
        [void]$row.Children.Add((New-Text $a.Name 13))
        [void]$list.Children.Add($row)
    }
    [void]$ui.PageContent.Children.Add((New-Card $list))
    $start = New-Object Windows.Controls.Button
    $start.Content = 'Başlangıç uygulamalarını aç'; $start.HorizontalAlignment = 'Left'
    $start.Add_Click({ Start-Process 'ms-settings:startupapps' })
    [void]$ui.PageContent.Children.Add($start)
}

function Show-TipsPage {
    $tips = @(
        @{ Title = 'NVIDIA Reflex: Açık'; Text = 'Gecikmeyi azaltmanın en kolay yolu. Video > Gelişmiş bölümünde. AMD kartlarda Anti-Lag seçeneğine bak.' }
        @{ Title = 'Tam ekran'; Text = 'Pencereli modlar yerine "Tam ekran" kullan ve oyunda seçilen yenileme hızının monitörünle aynı olduğunu kontrol et.' }
        @{ Title = 'Dikey eşitleme'; Text = 'G-Sync / FreeSync kullanmıyorsan kapat. Kullanıyorsan yırtılma ve gecikme tercihine göre kendin dene.' }
        @{ Title = 'Kare sınırı'; Text = 'Kare hızı çok dalgalanıyorsa fps_max ile sürekli tutabildiğin bir değere sabitle. Sabit kare süresi, yüksek ama oynak FPS''ten iyidir.' }
        @{ Title = 'Önce arka plan'; Text = 'Bellek azsa maçtan önce tarayıcıyı kapat. Çoğu sistemde Windows ayarlarından daha çok fark eder.' }
        @{ Title = 'Tek tek dene'; Text = 'Her değişiklikten sonra aynı haritada karşılaştır. Fark görmediğin ayarı geri al.' }
    )
    foreach ($t in $tips) {
        $p = New-Object Windows.Controls.StackPanel
        [void]$p.Children.Add((New-Text $t.Title 15 '#E8EAED' 'SemiBold'))
        [void]$p.Children.Add((New-Text $t.Text 14 '#C3C9D1'))
        [void]$ui.PageContent.Children.Add((New-Card $p))
    }
}

function Show-Page($Name) {
    $script:page = $Name
    $ui.PageTitle.Text = $pages[$Name][0]; $ui.PageInfo.Text = $pages[$Name][1]
    $ui.PageContent.Children.Clear()
    $ui.Scroller.ScrollToTop()
    $ui.Footer.Visibility = if ($Name -eq 'Settings') { 'Visible' } else { 'Collapsed' }
    $window.Cursor = [Windows.Input.Cursors]::Wait
    try {
        switch ($Name) {
            'Settings' { Show-SettingsPage }
            'Faceit' { Add-CheckCards (Get-FaceitChecks) }
            'System' { Show-SystemPage }
            'Tips' { Show-TipsPage }
        }
    } catch {
        [void]$ui.PageContent.Children.Add((New-Text "Bu sayfa yüklenemedi: $($_.Exception.Message)" 14 '#F0A43A'))
    } finally { $window.Cursor = $null }
}

function Show-Overlay($Title, $Text, $Confirm, $Action) {
    $script:pending = $Action
    $ui.OverlayTitle.Text = $Title; $ui.OverlayText.Text = $Text; $ui.ConfirmButton.Content = $Confirm
    $ui.Overlay.Visibility = 'Visible'
    [void]$ui.CancelButton.Focus()
}

function Hide-Overlay { $script:pending = $null; $ui.Overlay.Visibility = 'Collapsed' }

function Start-Preview {
    $items = @($settings | Where-Object { $selected[$_.Id] })
    if (-not $items) { return }
    $text = foreach ($s in $items) { $s.Title; Get-SettingPreview $s | ForEach-Object { "    $_" }; '' }
    Show-Overlay 'Şunlar değişecek' (($text -join "`n").Trim()) 'Uygula' @{ Type = 'Apply'; Items = $items }
}

function Start-Undo($Items) {
    $text = "Eski değerleri geri yüklenecek:`n`n" + (($Items | ForEach-Object { "    $($_.Title)" }) -join "`n")
    Show-Overlay 'Geri al' $text 'Geri al' @{ Type = 'Undo'; Items = $Items }
}

function Complete-Pending {
    $job = $script:pending
    Hide-Overlay
    if (-not $job) { return }
    $window.Cursor = [Windows.Input.Cursors]::Wait
    try {
        if ($job.Type -eq 'Apply' -and $ui.RestorePoint.IsChecked) {
            try { New-SafetyRestorePoint } catch {
                Set-Status "Geri yükleme noktası oluşturulamadı, bu yüzden hiçbir ayar değişmedi. $($_.Exception.Message) İstersen kutunun işaretini kaldırıp devam et." '#F0A43A'
                return
            }
        }
        $done = @(); $failed = @()
        foreach ($s in $job.Items) {
            try {
                if ($job.Type -eq 'Apply') { Invoke-Setting $s } else { Undo-Setting $s }
                $selected.Remove($s.Id)
                $done += $s
            } catch { $failed += "$($s.Title): $($_.Exception.Message)" }
        }
        $verb = if ($job.Type -eq 'Apply') { 'uygulandı' } else { 'geri alındı' }
        $msg = "$($done.Count) ayar $verb."
        if ($done | Where-Object { $_.Reboot }) { $msg += ' Etkinleşmesi için bilgisayarı yeniden başlat.' }
        if ($failed) { Set-Status "$msg Başarısız: $($failed -join ' | ')" '#F0A43A' } else { Set-Status $msg '#6CCB8B' }
        Show-Page 'Settings'
    } finally { $window.Cursor = $null }
}

$ui.NavSettings.Add_Checked({ Show-Page 'Settings' })
$ui.NavFaceit.Add_Checked({ Show-Page 'Faceit' })
$ui.NavSystem.Add_Checked({ Show-Page 'System' })
$ui.NavTips.Add_Checked({ Show-Page 'Tips' })
$ui.RecommendedButton.Add_Click({
    foreach ($s in $settings) { if ($s.Recommended) { $selected[$s.Id] = $true } }
    Show-Page 'Settings'
})
$ui.PreviewButton.Add_Click({ Start-Preview })
$ui.UndoAllButton.Add_Click({
    $backup = Read-Backup
    $items = @($settings | Where-Object { $backup.Contains($_.Id) -and ($isAdmin -or -not $_.Admin) })
    if (-not $items) { Set-Status 'Kalan ayarı geri almak için uygulamayı yönetici olarak aç.' '#F0A43A'; return }
    [array]::Reverse($items)   # Güç planı en son geri döner
    Start-Undo $items
})
$ui.CancelButton.Add_Click({ Hide-Overlay })
$ui.ConfirmButton.Add_Click({ Complete-Pending })
$ui.AdminButton.Add_Click({
    $arguments = '-NoProfile -ExecutionPolicy Bypass -STA -WindowStyle Hidden -File "{0}" -UserSid {1}' -f $PSCommandPath, $currentSid
    try { Start-Process "$PSHOME\powershell.exe" -Verb RunAs -ArgumentList $arguments; $window.Close() }
    catch { Set-Status 'Yönetici izni verilmedi.' }
})

if ($isAdmin) {
    $ui.AdminButton.Visibility = 'Collapsed'; $ui.AdminText.Text = 'Yönetici olarak çalışıyor.'
} else {
    $ui.AdminText.Text = 'Çoğu ayar için yönetici izni gerekmez.'
    $ui.RestorePoint.IsEnabled = $false
    $ui.RestorePoint.Content = 'Windows geri yükleme noktası oluştur (yönetici izni gerekir)'
}
Set-Status 'Yedekler bu bilgisayarda tutulur; uygulama internete bağlanmaz.'

if (-not $NoShow) {
    Show-Page 'Settings'
    [void]$window.ShowDialog()
}
