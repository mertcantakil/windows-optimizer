# Everything the app offers: settings, removable apps and installable programs.
# Level: Recommended = sensible on most PCs, Optional = personal taste, Advanced = has a real downside, described in Risk.
# T picks the English or Turkish text.

function New-RegTarget($Path, $Name, $Value, $Type = 'DWord', $DefaultIsOptimal = $false) {
    @{ Kind = 'Reg'; Path = $Path; Name = $Name; Value = $Value; Type = $Type; DefaultIsOptimal = $DefaultIsOptimal }
}

# Power saving values of wired network adapters. Only values the driver already exposes are used.
function Get-NetworkTargets {
    $class = 'SYSTEM\CurrentControlSet\Control\Class\{4d36e972-e325-11ce-bfc1-08002be10318}'
    $ids = @(Get-NetAdapter -Physical -ErrorAction SilentlyContinue | ForEach-Object { $_.InterfaceGuid })
    $root = [Microsoft.Win32.Registry]::LocalMachine.OpenSubKey($class)
    if (-not $root) { return }
    foreach ($sub in $root.GetSubKeyNames() -match '^\d{4}$') {
        $key = $root.OpenSubKey($sub)
        if ($ids -contains $key.GetValue('NetCfgInstanceId')) {
            foreach ($name in '*EEE', 'AdvancedEEE', 'EnableGreenEthernet') {
                if ($key.GetValueNames() -contains $name) { New-RegTarget "HKLM\$class\$sub" $name '0' 'String' }
            }
        }
        $key.Close()
    }
    $root.Close()
}

function Test-DesktopInOneDrive {
    $desktop = [Environment]::GetFolderPath('Desktop')
    [bool]($env:OneDrive -and $desktop.StartsWith($env:OneDrive, [StringComparison]::OrdinalIgnoreCase))
}

function Get-SetupSettings {
    $cdm = 'HKCU\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager'
    $advanced = 'HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced'
    $policies = 'HKLM\SOFTWARE\Policies\Microsoft'
    $control = 'HKLM\SYSTEM\CurrentControlSet\Control'
    $services = 'HKLM\SYSTEM\CurrentControlSet\Services'
    $network = @(Get-NetworkTargets)

    $performance = T 'Performance' 'Performans'
    $privacy = T 'Privacy and AI' 'Gizlilik ve yapay zekâ'
    $taskbar = T 'Start and taskbar' 'Başlat ve görev çubuğu'
    $desktop = T 'Desktop and File Explorer' 'Masaüstü ve Dosya Gezgini'
    $updates = T 'Updates and network' 'Güncelleme ve ağ'
    $security = T 'Security' 'Güvenlik'
    $serviceGroup = T 'Services' 'Hizmetler'

    @(
        # --- Performance
        @{
            Group = $performance; Id = 'power-plan'; Level = 'Recommended'
            Title = T 'High performance power setting' 'Yüksek performanslı güç ayarı'
            Info = T 'Keeps the processor from slowing down under load. Already set if the Windows power mode is "Best performance". Laptops run out of battery sooner.' 'İşlemcinin yük altında hız düşürmesini azaltır. Windows güç modu "En iyi performans" ise zaten ayarlıdır. Dizüstünde pil daha çabuk biter.'
            Targets = @(@{ Kind = 'Plan'; Value = $script:HighPerformance })
        }
        @{
            Group = $performance; Id = 'usb-suspend'; Level = 'Recommended'
            Title = T 'Turn off USB sleep' 'USB uyku modunu kapat'
            Info = T 'Stops USB ports used by your mouse, keyboard and headset from going to sleep. Applies to the active power plan.' 'Fare, klavye ve kulaklığın bağlı olduğu USB bağlantı noktalarının uykuya geçmesini engeller. Etkin güç planına uygulanır.'
            Targets = @(@{ Kind = 'PowerIndex'; Sub = $script:UsbSubgroup; Setting = $script:UsbSuspend; Value = 0 })
        }
        @{
            Group = $performance; Id = 'game-mode'; Level = 'Recommended'
            Title = T 'Game Mode on' 'Oyun Modu açık'
            Info = T 'Holds back driver installs and restart notices from Windows Update while you play.' 'Oyun sırasında Windows Update sürücü kurulumlarını ve yeniden başlatma bildirimlerini erteler.'
            Targets = @((New-RegTarget 'HKCU\Software\Microsoft\GameBar' 'AutoGameModeEnabled' 1 'DWord' $true))
        }
        @{
            Group = $performance; Id = 'mouse-accel'; Level = 'Recommended'; After = 'Mouse'
            Title = T 'Turn off mouse acceleration' 'Fare ivmesini kapat'
            Info = T 'Turns off "Enhance pointer precision", so the pointer always moves the same distance as your hand.' '"İşaretçi hassasiyetini artır" seçeneğini kapatır. İşaretçi, elinin hareketiyle hep aynı oranda ilerler.'
            Targets = @(
                (New-RegTarget 'HKCU\Control Panel\Mouse' 'MouseSpeed' '0' 'String')
                (New-RegTarget 'HKCU\Control Panel\Mouse' 'MouseThreshold1' '0' 'String')
                (New-RegTarget 'HKCU\Control Panel\Mouse' 'MouseThreshold2' '0' 'String')
            )
        }
        @{
            Group = $performance; Id = 'sticky-keys'; Level = 'Recommended'; Relogin = $true
            Title = T 'Turn off the Sticky Keys shortcut' 'Yapışkan Tuşlar kısayolunu kapat'
            Info = T 'Stops the window that appears when you press Shift five times. Skip this if you use Sticky Keys.' 'Shift tuşuna beş kez basınca çıkan pencereyi engeller. Yapışkan Tuşlar özelliğini kullanıyorsan seçme.'
            Targets = @((New-RegTarget 'HKCU\Control Panel\Accessibility\StickyKeys' 'Flags' '506' 'String'))
        }
        @{
            Group = $performance; Id = 'game-dvr'; Level = 'Optional'
            Title = T 'Turn off Game Bar recording' 'Game Bar kayıt özelliğini kapat'
            Info = T 'Turns off Xbox Game Bar screen recording. Skip this if you use it for clips. NVIDIA and OBS recording are not affected.' 'Xbox Game Bar''ın ekran kaydını kapatır. Klip almak için kullanıyorsan seçme. NVIDIA ve OBS kayıtları etkilenmez.'
            Targets = @(
                (New-RegTarget 'HKCU\System\GameConfigStore' 'GameDVR_Enabled' 0)
                (New-RegTarget 'HKCU\Software\Microsoft\Windows\CurrentVersion\GameDVR' 'AppCaptureEnabled' 0)
            )
        }
        @{
            Group = $performance; Id = 'hags'; Level = 'Optional'; Admin = $true; Reboot = $true
            Title = T 'Hardware-accelerated GPU scheduling' 'Donanım hızlandırmalı GPU zamanlaması'
            Info = T 'Results differ from PC to PC. Undo it if you see stutter. Has no effect if the graphics card does not support it.' 'Sonucu sisteme göre değişir. Takılma olursa geri al. Ekran kartı desteklemiyorsa etkisi olmaz.'
            Targets = @((New-RegTarget "$control\GraphicsDrivers" 'HwSchMode' 2 'DWord' (Get-HagsEnabled)))
        }
        @{
            Group = $performance; Id = 'background-apps'; Level = 'Optional'; Admin = $true
            Title = T 'Keep Store apps from running in the background' 'Mağaza uygulamaları arka planda çalışmasın'
            Info = T 'Only affects Microsoft Store apps. Their notifications may be late or missing.' 'Yalnızca Microsoft Store uygulamalarını etkiler. Bu uygulamaların bildirimleri gecikebilir veya gelmeyebilir.'
            Targets = @((New-RegTarget "$policies\Windows\AppPrivacy" 'LetAppsRunInBackground' 2))
        }
        @{
            Group = $performance; Id = 'fast-startup'; Level = 'Optional'; Admin = $true
            Title = T 'Turn off Fast Startup' 'Hızlı Başlatma''yı kapat'
            Info = T 'Makes the PC shut down fully every time; starting takes a little longer. Helps when driver problems survive a shutdown.' 'Bilgisayarın her kapanışta tam kapanmasını sağlar; açılış biraz uzar. Kapatıp açınca geçmeyen sürücü sorunlarında işe yarar.'
            Targets = @((New-RegTarget "$control\Session Manager\Power" 'HiberbootEnabled' 0))
        }

        # --- Privacy and AI
        @{
            Group = $privacy; Id = 'recall'; Level = 'Recommended'; Admin = $true; Reboot = $true
            Title = T 'Turn off Windows Recall' 'Windows Recall''ı kapat'
            Info = T 'Blocks the feature that takes and stores screenshots on supported PCs. The Copilot app can be removed on the Remove apps page.' 'Destekleyen bilgisayarlarda ekran görüntüsü alıp saklayan özelliği engeller. Copilot uygulamasını Uygulama kaldır sayfasından silebilirsin.'
            Targets = @(
                (New-RegTarget "$policies\Windows\WindowsAI" 'DisableAIDataAnalysis' 1)
                (New-RegTarget "$policies\Windows\WindowsAI" 'AllowRecallEnablement' 0)
            )
        }
        @{
            Group = $privacy; Id = 'edge'; Level = 'Recommended'; Admin = $true
            Title = T 'Turn off the Edge sidebar and background activity' 'Edge kenar çubuğunu ve arka planını kapat'
            Info = T 'Removes the Edge sidebar and stops Edge from preloading or staying open in the background. Edge itself stays installed.' 'Edge''in kenar çubuğunu, Windows ile önceden açılmasını ve arka planda kalmasını engeller. Edge''i kaldırmaz.'
            Targets = @(
                (New-RegTarget "$policies\Edge" 'HubsSidebarEnabled' 0)
                (New-RegTarget "$policies\Edge" 'StartupBoostEnabled' 0)
                (New-RegTarget "$policies\Edge" 'BackgroundModeEnabled' 0)
            )
        }
        @{
            Group = $privacy; Id = 'suggestions'; Level = 'Recommended'
            Title = T 'Turn off Windows suggestions' 'Windows önerilerini kapat'
            Info = T 'Turns off suggestions in Start and Settings, tip notifications and silent installs of promoted apps.' 'Başlat ve Ayarlar''daki önerileri, ipucu bildirimlerini ve önerilen uygulamaların sessizce kurulmasını kapatır.'
            Targets = @(
                foreach ($n in 'SilentInstalledAppsEnabled', 'SystemPaneSuggestionsEnabled', 'SoftLandingEnabled', 'SubscribedContent-338389Enabled',
                    'SubscribedContent-310093Enabled', 'SubscribedContent-338393Enabled', 'SubscribedContent-353694Enabled', 'SubscribedContent-353696Enabled') { New-RegTarget $cdm $n 0 }
            )
        }
        @{
            Group = $privacy; Id = 'advertising'; Level = 'Recommended'
            Title = T 'Turn off the advertising ID' 'Reklam kimliğini kapat'
            Info = T 'Turns off the ID apps use to show you targeted ads, along with personalized offers.' 'Uygulamaların sana özel reklam göstermek için kullandığı kimliği ve kişiselleştirilmiş önerileri kapatır.'
            Targets = @(
                (New-RegTarget 'HKCU\Software\Microsoft\Windows\CurrentVersion\AdvertisingInfo' 'Enabled' 0)
                (New-RegTarget 'HKCU\Software\Microsoft\Windows\CurrentVersion\Privacy' 'TailoredExperiencesWithDiagnosticDataEnabled' 0)
            )
        }
        @{
            Group = $privacy; Id = 'telemetry'; Level = 'Recommended'; Admin = $true
            Title = T 'Limit diagnostic data' 'Tanılama verilerini en aza indir'
            Info = T 'Windows sends only required diagnostic data. Home and Pro editions cannot turn it off completely.' 'Windows yalnızca zorunlu tanılama verilerini gönderir. Home ve Pro sürümlerinde tamamen kapatılamaz.'
            Targets = @((New-RegTarget "$policies\Windows\DataCollection" 'AllowTelemetry' 1))
        }
        @{
            Group = $privacy; Id = 'activity'; Level = 'Recommended'; Admin = $true
            Title = T 'Turn off activity history' 'Etkinlik geçmişini kapat'
            Info = T 'Stops Windows from recording which apps and documents you open.' 'Açtığın uygulama ve belgelerin etkinlik geçmişine kaydedilmesini durdurur.'
            Targets = @((New-RegTarget "$policies\Windows\System" 'PublishUserActivities' 0))
        }

        # --- Start and taskbar
        @{
            Group = $taskbar; Id = 'web-search'; Level = 'Recommended'; Admin = $true; Relogin = $true
            Title = T 'Turn off web results in Start' 'Başlat menüsünde web aramasını kapat'
            Info = T 'Start search shows only apps and files on your PC, without Bing results.' 'Başlat''ta arama yapınca Bing sonuçları yerine yalnızca bilgisayarındaki uygulama ve dosyalar çıkar.'
            Targets = @((New-RegTarget 'HKCU\Software\Policies\Microsoft\Windows\Explorer' 'DisableSearchBoxSuggestions' 1))
        }
        @{
            Group = $taskbar; Id = 'widgets'; Level = 'Recommended'; Admin = $true; Relogin = $true
            Title = T 'Turn off widgets' 'Widget''ları kapat'
            Info = T 'Turns off the weather and news panel and its background parts.' 'Hava durumu ve haber panelini ve arka planda çalışan parçalarını kapatır.'
            Targets = @((New-RegTarget "$policies\Dsh" 'AllowNewsAndInterests' 0))
        }
        @{
            Group = $taskbar; Id = 'start-recommendations'; Level = 'Recommended'; Relogin = $true
            Title = T 'Turn off promotions in Start' 'Başlat menüsü tavsiyelerini kapat'
            Info = T 'Turns off app promotions and tips in the Recommended section of Start.' 'Başlat menüsünün "Önerilen" bölümündeki uygulama tavsiyelerini ve ipuçlarını kapatır.'
            Targets = @((New-RegTarget $advanced 'Start_IrisRecommendations' 0))
        }
        @{
            Group = $taskbar; Id = 'end-task'; Level = 'Recommended'; Relogin = $true
            Title = T '"End task" on the taskbar' 'Sağ tıkla "Görevi sonlandır"'
            Info = T 'Lets you close a frozen app by right-clicking it on the taskbar.' 'Donan bir uygulamayı görev çubuğundan sağ tıklayıp kapatabilirsin.'
            Targets = @((New-RegTarget "$advanced\TaskbarDeveloperSettings" 'TaskbarEndTask' 1))
        }
        @{
            Group = $taskbar; Id = 'task-view'; Level = 'Optional'; Relogin = $true
            Title = T 'Hide the Task View button' 'Görev Görünümü düğmesini gizle'
            Info = T 'Only removes the button; Windows + Tab still works.' 'Yalnızca düğmeyi kaldırır; Windows + Tab kısayolu çalışmaya devam eder.'
            Targets = @((New-RegTarget $advanced 'ShowTaskViewButton' 0))
        }
        @{
            Group = $taskbar; Id = 'search-box'; Level = 'Optional'; Relogin = $true
            Title = T 'Hide search on the taskbar' 'Görev çubuğundaki aramayı gizle'
            Info = T 'You can still search by pressing the Windows key and typing.' 'Windows tuşuna basıp yazarak arama yapmaya devam edebilirsin.'
            Targets = @((New-RegTarget 'HKCU\Software\Microsoft\Windows\CurrentVersion\Search' 'SearchboxTaskbarMode' 0))
        }
        @{
            Group = $taskbar; Id = 'taskbar-left'; Level = 'Optional'; Relogin = $true
            Title = T 'Align the taskbar to the left' 'Görev çubuğunu sola hizala'
            Info = T 'Puts the Start button on the left, as in Windows 10. Windows 11 only.' 'Başlat düğmesini Windows 10''daki gibi sola alır. Yalnızca Windows 11''de etkilidir.'
            Targets = @((New-RegTarget $advanced 'TaskbarAl' 0))
        }

        # --- Desktop and File Explorer
        @{
            Group = $desktop; Id = 'file-extensions'; Level = 'Recommended'; Relogin = $true
            Title = T 'Show file extensions' 'Dosya uzantılarını göster'
            Info = T 'Makes fake files such as "photo.jpg.exe" easier to spot.' '"resim.jpg.exe" gibi sahte dosyaları fark etmeni kolaylaştırır.'
            Targets = @((New-RegTarget $advanced 'HideFileExt' 0))
        }
        @{
            Group = $desktop; Id = 'this-pc'; Level = 'Optional'; Relogin = $true
            Title = T 'Open File Explorer to This PC' 'Dosya Gezgini "Bu bilgisayar" ile açılsın'
            Info = T 'File Explorer opens with your drives instead of the Home page.' 'Dosya Gezgini, Giriş sayfası yerine disklerin listesiyle açılır.'
            Targets = @((New-RegTarget $advanced 'LaunchTo' 1))
        }
        @{
            Group = $desktop; Id = 'classic-menu'; Level = 'Optional'; Relogin = $true
            Title = T 'Classic right-click menu' 'Klasik sağ tık menüsü'
            Info = T 'Shows every option in Windows 11 without choosing "Show more options" first.' 'Windows 11''de "Diğer seçenekleri göster" demeden tüm seçenekleri gösterir.'
            Targets = @((New-RegTarget 'HKCU\Software\Classes\CLSID\{86ca1aa0-34aa-4e8b-a509-50c905bae2a2}\InprocServer32' '' '' 'String'))
        }
        @{
            Group = $desktop; Id = 'dark-theme'; Level = 'Optional'; Relogin = $true
            Title = T 'Dark theme' 'Koyu tema'
            Info = T 'Switches Windows and supported apps to dark colors.' 'Windows''u ve destekleyen uygulamaları koyu renge geçirir.'
            Targets = @(
                (New-RegTarget 'HKCU\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize' 'AppsUseLightTheme' 0)
                (New-RegTarget 'HKCU\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize' 'SystemUsesLightTheme' 0)
            )
        }
        @{
            Group = $desktop; Id = 'transparency'; Level = 'Optional'
            Title = T 'Turn off transparency effects' 'Saydamlık efektlerini kapat'
            Info = T 'Removes transparency from the taskbar and menus. The gain is very small and mostly helps weak graphics hardware.' 'Görev çubuğu ve menülerdeki saydamlığı kapatır. Kazancı çok küçüktür; daha çok zayıf ekran kartlarında işe yarar.'
            Targets = @((New-RegTarget 'HKCU\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize' 'EnableTransparency' 0))
        }

        # --- Updates and network
        @{
            Group = $updates; Id = 'delivery'; Level = 'Recommended'; Admin = $true
            Title = T 'Do not share updates with other PCs' 'Güncellemeleri başkalarıyla paylaşma'
            Info = T 'Stops Windows from uploading downloaded updates to other PCs. Updates still arrive as usual.' 'Windows''un indirdiği güncellemeleri başka bilgisayarlara göndermesini engeller. Güncellemeler normal gelmeye devam eder.'
            Targets = @((New-RegTarget "$policies\Windows\DeliveryOptimization" 'DODownloadMode' 0))
        }
        @{
            Group = $updates; Id = 'driver-updates'; Level = 'Optional'; Admin = $true
            Title = T 'Keep Windows Update from installing drivers' 'Windows Update sürücü kurmasın'
            Info = T 'Prevents Windows from replacing your drivers. Make sure every driver is installed before you choose this.' 'Kurduğun sürücülerin değiştirilmesini önler. Bunu seçmeden önce tüm sürücülerinin kurulu olduğundan emin ol.'
            Targets = @((New-RegTarget "$policies\Windows\WindowsUpdate" 'ExcludeWUDriversInQualityUpdate' 1))
        }
        if ($network) {
            @{
                Group = $updates; Id = 'ethernet-power'; Level = 'Optional'; Admin = $true; Reboot = $true
                Title = T 'Turn off Ethernet power saving' 'Ethernet enerji tasarrufunu kapat'
                Info = T 'Can prevent short dropouts on some network cards. Not needed if your connection is stable; it does not lower ping.' 'Bazı ağ kartlarında görülen kısa kopmaları önleyebilir. Bağlantın sorunsuzsa gerekmez; ping düşürmez.'
                Targets = $network
            }
        }

        # --- Advanced: each one has a real downside, shown before it can be selected
        @{
            Group = $security; Id = 'memory-integrity'; Level = 'Advanced'; Admin = $true; Reboot = $true
            Title = T 'Turn off Memory integrity' 'Bellek bütünlüğünü kapat'
            Info = T 'Can raise performance on some PCs, mostly with older processors.' 'Bazı bilgisayarlarda, özellikle eski işlemcilerde performansı artırabilir.'
            Risk = T 'Windows no longer isolates the checks that keep malicious drivers out of the system core. Malware that gets in can take full control and is harder to detect. Some games with anti-cheat may refuse to start.' 'Windows, zararlı sürücüleri sistemin çekirdeğinden uzak tutan denetimleri artık yalıtmaz. Bulaşan bir zararlı yazılım tam denetim alabilir ve fark edilmesi zorlaşır. Hile koruması olan bazı oyunlar açılmayabilir.'
            Targets = @((New-RegTarget "$control\DeviceGuard\Scenarios\HypervisorEnforcedCodeIntegrity" 'Enabled' 0))
        }
        @{
            Group = $security; Id = 'vbs'; Level = 'Advanced'; Admin = $true; Reboot = $true
            Title = T 'Turn off virtualization-based security' 'Sanallaştırma tabanlı güvenliği kapat'
            Info = T 'Turns off the isolated area that Windows uses for its security features. The gain depends on the PC.' 'Windows''un güvenlik özellikleri için kullandığı yalıtılmış alanı kapatır. Kazancı bilgisayara göre değişir.'
            Risk = T 'Memory integrity and the protection of stored sign-in data stop working with it. Malware can reach passwords and the system core more easily. Some games with anti-cheat may refuse to start. If it is locked in the firmware, this has no effect.' 'Bellek bütünlüğü ve oturum bilgilerinin korunması da devre dışı kalır. Zararlı yazılımlar parolalara ve sistemin çekirdeğine daha kolay ulaşabilir. Hile koruması olan bazı oyunlar açılmayabilir. BIOS tarafında kilitliyse etkisi olmaz.'
            Targets = @((New-RegTarget "$control\DeviceGuard" 'EnableVirtualizationBasedSecurity' 0))
        }
        @{
            Group = $security; Id = 'cpu-mitigations'; Level = 'Advanced'; Admin = $true; Reboot = $true
            Title = T 'Turn off Spectre and Meltdown protection' 'Spectre ve Meltdown korumasını kapat'
            Info = T 'Can speed up disk-heavy work on old processors. Newer processors gain little or nothing.' 'Eski işlemcilerde yoğun disk işlerini hızlandırabilir. Yeni işlemcilerde kazanç çok azdır veya yoktur.'
            Risk = T 'Programs, and possibly web pages, may be able to read data from other programs, including passwords. Do not use this on a PC with banking, work or other important accounts.' 'Programlar, hatta bazı web sayfaları, parolalar dahil başka programların verilerini okuyabilir. Bankacılık, iş veya önemli hesaplarını kullandığın bilgisayarda seçme.'
            Targets = @(
                (New-RegTarget "$control\Session Manager\Memory Management" 'FeatureSettingsOverride' 3)
                (New-RegTarget "$control\Session Manager\Memory Management" 'FeatureSettingsOverrideMask' 3)
            )
        }
        @{
            Group = $security; Id = 'uac-prompt'; Level = 'Advanced'; Admin = $true
            Title = T 'Turn off administrator prompts (UAC)' 'Yönetici izni sorusunu kapat (UAC)'
            Info = T 'Programs that need administrator rights start without asking you.' 'Yönetici izni isteyen programlar sana sormadan açılır.'
            Risk = T 'Any program you run, including malware, can take full control of the PC without a prompt. You lose the last warning before a harmful change.' 'Çalıştırdığın her program, zararlı yazılımlar dahil, sormadan bilgisayarın tam denetimini alabilir. Zararlı bir değişiklikten önceki son uyarıyı kaybedersin.'
            Targets = @((New-RegTarget 'HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System' 'ConsentPromptBehaviorAdmin' 0))
        }
        @{
            Group = $security; Id = 'smartscreen'; Level = 'Advanced'; Admin = $true
            Title = T 'Turn off SmartScreen for apps and files' 'Uygulama ve dosyalar için SmartScreen''i kapat'
            Info = T 'Removes the "Windows protected your PC" warning for unknown downloads.' 'Tanınmayan dosyalarda çıkan "Windows kişisel bilgisayarınızı korudu" uyarısını kaldırır.'
            Risk = T 'Windows no longer warns you about unknown or known-harmful programs from the internet. Opening a fake installer by mistake becomes much easier.' 'Windows, internetten indirilen tanınmayan veya zararlı olduğu bilinen programlar için uyarmaz. Sahte bir kurulum dosyasını yanlışlıkla açmak çok kolaylaşır.'
            Targets = @((New-RegTarget "$policies\Windows\System" 'EnableSmartScreen' 0))
        }
        @{
            Group = $updates; Id = 'auto-updates'; Level = 'Advanced'; Admin = $true
            Title = T 'Turn off automatic Windows updates' 'Otomatik Windows güncellemelerini kapat'
            Info = T 'Windows installs updates only when you check for them in Settings.' 'Windows, yalnızca Ayarlar''dan sen denetlediğinde güncellenir.'
            Risk = T 'Security fixes no longer arrive on their own, and known holes stay open until you update by hand. Defender updates may also fall behind.' 'Güvenlik yamaları kendiliğinden gelmez; bilinen açıklar sen elle güncelleyene kadar kalır. Defender tanımları da geride kalabilir.'
            Targets = @((New-RegTarget "$policies\Windows\WindowsUpdate\AU" 'NoAutoUpdate' 1))
        }
        @{
            Group = $serviceGroup; Id = 'onedrive-sync'; Level = 'Advanced'; Admin = $true; Reboot = $true
            Title = T 'Turn off OneDrive' 'OneDrive''ı kapat'
            Info = T 'Stops OneDrive from running and syncing. Does not uninstall it or delete files.' 'OneDrive''ın çalışmasını ve eşitlemesini durdurur. Programı kaldırmaz, dosya silmez.'
            Risk = $(
                $text = T 'Your files are no longer backed up to the cloud. Files that exist only online cannot be opened until you undo this.' 'Dosyaların artık buluta yedeklenmez. Yalnızca çevrimiçi duran dosyalar, bunu geri alana kadar açılmaz.'
                if (Test-DesktopInOneDrive) { $text += ' ' + (T 'The Desktop on this PC is inside OneDrive, so files on it are affected.' 'Bu bilgisayarda Masaüstü OneDrive''ın içinde, yani oradaki dosyalar da etkilenir.') }
                $text
            )
            Targets = @((New-RegTarget "$policies\Windows\OneDrive" 'DisableFileSyncNGSC' 1))
        }
        foreach ($s in @(
                @{
                    Id = 'search-index'; Service = 'WSearch'
                    Title = T 'Turn off search indexing' 'Arama dizinini kapat'
                    Info = T 'Stops the background service that indexes your files.' 'Dosyalarını dizine ekleyen arka plan hizmetini durdurur.'
                    Risk = T 'Searching in Start, File Explorer and Outlook becomes slow or incomplete. Start may miss some apps and settings.' 'Başlat, Dosya Gezgini ve Outlook''ta arama yavaşlar veya eksik sonuç verir. Başlat bazı uygulama ve ayarları bulamayabilir.'
                }
                @{
                    Id = 'sysmain'; Service = 'SysMain'
                    Title = T 'Turn off SysMain (Superfetch)' 'SysMain''i kapat (Superfetch)'
                    Info = T 'Stops the service that preloads apps you use often. Can help if it keeps an old hard disk busy.' 'Sık kullandığın uygulamaları önceden yükleyen hizmeti durdurur. Eski bir sabit diski sürekli meşgul ediyorsa işe yarayabilir.'
                    Risk = T 'Apps may open more slowly. Memory compression can also stop working, which makes PCs with little memory stutter.' 'Uygulamalar daha yavaş açılabilir. Bellek sıkıştırma da durabilir; bu, belleği az olan bilgisayarlarda takılma yapar.'
                }
                @{
                    Id = 'print-spooler'; Service = 'Spooler'
                    Title = T 'Turn off printing' 'Yazdırmayı kapat'
                    Info = T 'Stops the print service. Only for PCs that never print.' 'Yazdırma hizmetini durdurur. Yalnızca hiç yazdırma yapılmayan bilgisayarlar için.'
                    Risk = T 'Printers disappear and you cannot print from any app. "Print to PDF" stops working too.' 'Yazıcılar görünmez olur ve hiçbir uygulamadan yazdıramazsın. "PDF olarak yazdır" da çalışmaz.'
                }
            )) {
            $key = Open-RegKey "$services\$($s.Service)"
            if ($key) {
                $key.Close()
                @{ Group = $serviceGroup; Id = $s.Id; Level = 'Advanced'; Admin = $true; Reboot = $true; Title = $s.Title; Info = $s.Info; Risk = $s.Risk; Targets = @((New-RegTarget "$services\$($s.Service)" 'Start' 4)) }
            }
        }
    )
}

# Only apps on this list can be removed. All of them can be reinstalled from the Microsoft Store.
function Get-RemovableCatalog {
    @(
        @{ Id = 'Microsoft.Copilot'; Level = 'Recommended'; Title = 'Copilot'; Info = T 'Microsoft''s AI assistant.' 'Microsoft''un yapay zekâ asistanı.' }
        @{ Id = 'Microsoft.BingSearch'; Level = 'Recommended'; Title = T 'Bing Search' 'Bing Arama'; Info = T 'Bing web results in Start.' 'Başlat menüsündeki Bing web sonuçları.' }
        @{ Id = 'Microsoft.BingNews'; Level = 'Recommended'; Title = T 'News' 'Haberler'; Info = T 'Microsoft news app.' 'Microsoft haber uygulaması.' }
        @{ Id = 'Microsoft.MicrosoftSolitaireCollection'; Level = 'Recommended'; Title = 'Solitaire'; Info = T 'Card games with ads.' 'Reklamlı kart oyunları.' }
        @{ Id = 'Microsoft.MicrosoftOfficeHub'; Level = 'Recommended'; Title = T 'Microsoft 365 (promo app)' 'Microsoft 365 (tanıtım uygulaması)'; Info = T 'Does not remove installed Word or Excel.' 'Kurulu Word ve Excel programlarını silmez.' }
        @{ Id = 'Microsoft.WindowsFeedbackHub'; Level = 'Recommended'; Title = T 'Feedback Hub' 'Geri Bildirim Merkezi'; Info = T 'Sends feedback to Microsoft.' 'Microsoft''a geri bildirim gönderme uygulaması.' }
        @{ Id = 'Microsoft.Windows.DevHome'; Level = 'Recommended'; Title = 'Dev Home'; Info = T 'Dashboard for developers.' 'Yazılımcılar için pano.' }
        @{ Id = '7EE7776C.LinkedInforWindows'; Level = 'Recommended'; Title = 'LinkedIn'; Info = T 'LinkedIn app.' 'LinkedIn uygulaması.' }
        @{ Id = 'Clipchamp.Clipchamp'; Level = 'Optional'; Title = 'Clipchamp'; Info = T 'Video editor.' 'Video düzenleyici.' }
        @{ Id = 'Microsoft.PowerAutomateDesktop'; Level = 'Optional'; Title = 'Power Automate'; Info = T 'Automation tool.' 'Otomasyon aracı.' }
        @{ Id = 'Microsoft.BingWeather'; Level = 'Optional'; Title = T 'Weather' 'Hava Durumu'; Info = T 'Weather app.' 'Hava durumu uygulaması.' }
        @{ Id = 'Microsoft.Todos'; Level = 'Optional'; Title = 'Microsoft To Do'; Info = T 'To-do lists.' 'Yapılacaklar listesi.' }
        @{ Id = 'Microsoft.OutlookForWindows'; Level = 'Optional'; Title = T 'Outlook (new)' 'Outlook (yeni)'; Info = T 'Email app.' 'E-posta uygulaması.' }
        @{ Id = 'MSTeams'; Level = 'Optional'; Title = 'Microsoft Teams'; Info = T 'Keep it if you use it for school or work.' 'Okul veya iş için kullanıyorsan kalsın.' }
        @{ Id = 'Microsoft.YourPhone'; Level = 'Optional'; Title = T 'Phone Link' 'Telefon Bağlantısı'; Info = T 'Connects your phone to the PC.' 'Telefonunu bilgisayara bağlar.' }
        @{ Id = 'MicrosoftCorporationII.QuickAssist'; Level = 'Optional'; Title = T 'Quick Assist' 'Hızlı Yardım'; Info = T 'Remote help tool.' 'Uzaktan yardım aracı.' }
        @{ Id = 'Microsoft.GetHelp'; Level = 'Optional'; Title = T 'Get Help' 'Yardım Al'; Info = T 'Some Windows troubleshooters use this app.' 'Bazı Windows sorun gidericileri bu uygulamayı kullanır.' }
        @{ Id = 'Microsoft.WindowsMaps'; Level = 'Optional'; Title = T 'Maps' 'Haritalar'; Info = T 'Maps app.' 'Harita uygulaması.' }
        @{ Id = 'Microsoft.MicrosoftStickyNotes'; Level = 'Optional'; Title = T 'Sticky Notes' 'Yapışkan Notlar'; Info = T 'Notes that are not synced will be deleted.' 'Eşitlenmemiş notların silinir.' }
        @{ Id = 'Microsoft.WindowsSoundRecorder'; Level = 'Optional'; Title = T 'Sound Recorder' 'Ses Kaydedici'; Info = T 'Copy your recordings somewhere else first.' 'Kayıtlarını önce başka bir yere kopyala.' }
    )
}

# Ids are exactly those in the winget repository. Match is compared with the names in the list of installed programs.
function Get-ProgramCatalog {
    $browser = T 'Browser.' 'Tarayıcı.'
    @(
        @{ Id = 'Microsoft.VCRedist.2015+.x64'; Match = '^Microsoft Visual C\+\+ (v14|2015-20\d\d) Redistributable \(x64\)'; Level = 'Recommended'; Title = 'Visual C++ (x64)'; Info = T 'Needed by many programs and games.' 'Birçok program ve oyun için gerekir.' }
        @{ Id = 'Microsoft.VCRedist.2015+.x86'; Match = '^Microsoft Visual C\+\+ (v14|2015-20\d\d) Redistributable \(x86\)'; Level = 'Recommended'; Title = 'Visual C++ (x86)'; Info = T 'Needed by 32-bit programs and games.' '32 bit program ve oyunlar için gerekir.' }
        @{ Id = '7zip.7zip'; Match = '^7-Zip'; Level = 'Recommended'; Title = '7-Zip'; Info = T 'Opens archive files.' 'Arşiv dosyalarını açar.' }
        @{ Id = 'Google.Chrome'; Match = '^Google Chrome$'; Level = 'Optional'; Title = 'Google Chrome'; Info = $browser }
        @{ Id = 'Brave.Brave'; Match = '^Brave$'; Level = 'Optional'; Title = 'Brave'; Info = $browser }
        @{ Id = 'Mozilla.Firefox'; Match = '^Mozilla Firefox'; Level = 'Optional'; Title = 'Firefox'; Info = $browser }
        @{ Id = 'VideoLAN.VLC'; Match = '^VLC media player'; Level = 'Optional'; Title = 'VLC'; Info = T 'Video player.' 'Video oynatıcı.' }
        @{ Id = 'Spotify.Spotify'; Match = '^Spotify$'; Level = 'Optional'; Title = 'Spotify'; Info = T 'May not install while this app runs as administrator.' 'Yönetici olarak açıkken kurulmayabilir.' }
        @{ Id = 'Discord.Discord'; Match = '^Discord$'; Level = 'Optional'; Title = 'Discord'; Info = T 'Voice and text chat.' 'Sesli ve yazılı sohbet.' }
        @{ Id = 'Telegram.TelegramDesktop'; Match = '^Telegram Desktop'; Level = 'Optional'; Title = 'Telegram'; Info = T 'Messaging.' 'Mesajlaşma.' }
        @{ Id = 'TheDocumentFoundation.LibreOffice'; Match = '^LibreOffice \d'; Level = 'Optional'; Title = 'LibreOffice'; Info = T 'Free office programs.' 'Ücretsiz ofis programları.' }
        @{ Id = 'Notepad++.Notepad++'; Match = '^Notepad\+\+'; Level = 'Optional'; Title = 'Notepad++'; Info = T 'Text editor.' 'Metin düzenleyici.' }
        @{ Id = 'Microsoft.VisualStudioCode'; Match = '^Microsoft Visual Studio Code'; Level = 'Optional'; Title = 'Visual Studio Code'; Info = T 'Code editor.' 'Kod düzenleyici.' }
        @{ Id = 'Microsoft.PowerToys'; Match = '^PowerToys'; Level = 'Optional'; Title = 'PowerToys'; Info = T 'Extra Windows tools from Microsoft.' 'Microsoft''un ek Windows araçları.' }
        @{ Id = 'OBSProject.OBSStudio'; Match = '^OBS Studio'; Level = 'Optional'; Title = 'OBS Studio'; Info = T 'Streaming and screen recording.' 'Yayın ve ekran kaydı.' }
        @{ Id = 'Valve.Steam'; Match = '^Steam$'; Level = 'Optional'; Title = 'Steam'; Info = T 'Game launcher.' 'Oyun başlatıcı.' }
        @{ Id = 'EpicGames.EpicGamesLauncher'; Match = '^Epic Games Launcher'; Level = 'Optional'; Title = 'Epic Games'; Info = T 'Game launcher.' 'Oyun başlatıcı.' }
        @{ Id = 'SteelSeries.GG'; Match = '^SteelSeries GG'; Level = 'Optional'; Title = 'SteelSeries GG'; Info = T 'For SteelSeries hardware.' 'SteelSeries donanımı için.' }
        @{ Id = 'Logitech.GHUB'; Match = '^Logitech G HUB'; Level = 'Optional'; Title = 'Logitech G HUB'; Info = T 'For Logitech hardware.' 'Logitech donanımı için.' }
    )
}
