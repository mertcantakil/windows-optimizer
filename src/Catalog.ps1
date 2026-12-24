# Uygulamanın sunduğu ayarlar, kaldırılabilir uygulamalar ve kurulabilir programlar.

function New-RegTarget($Path, $Name, $Value, $Type = 'DWord', $DefaultIsOptimal = $false) {
    @{ Kind = 'Reg'; Path = $Path; Name = $Name; Value = $Value; Type = $Type; DefaultIsOptimal = $DefaultIsOptimal }
}

# Kablolu ağ kartının enerji tasarrufu değerleri. Yalnızca sürücünün zaten sunduğu değerler alınır.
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

function Get-OptimizerSettings {
    $cdm = 'HKCU\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager'
    $advanced = 'HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced'
    $policies = 'HKLM\SOFTWARE\Policies\Microsoft'
    $network = @(Get-NetworkTargets)

    @(
        # --- Performans
        @{
            Group = 'Performans'; Id = 'power-plan'; Title = 'Yüksek performanslı güç ayarı'; Recommended = $true
            Info = 'İşlemcinin oyun sırasında hız düşürmesini azaltır. Windows ayarlarında güç modu "En iyi performans" ise bu zaten ayarlıdır. Dizüstünde pil daha çabuk biter.'
            Targets = @(@{ Kind = 'Plan'; Value = $script:HighPerformance })
        }
        @{
            Group = 'Performans'; Id = 'usb-suspend'; Title = 'USB uyku modunu kapat'; Recommended = $true
            Info = 'Fare, klavye ve kulaklığın bağlı olduğu USB bağlantı noktalarının uykuya geçmesini engeller. Etkin güç planına uygulanır.'
            Targets = @(@{ Kind = 'PowerIndex'; Sub = $script:UsbSubgroup; Setting = $script:UsbSuspend; Value = 0 })
        }
        @{
            Group = 'Performans'; Id = 'game-mode'; Title = 'Oyun Modu açık'; Recommended = $true
            Info = 'Oyun sırasında Windows Update sürücü kurulumlarını ve yeniden başlatma bildirimlerini erteler.'
            Targets = @((New-RegTarget 'HKCU\Software\Microsoft\GameBar' 'AutoGameModeEnabled' 1 'DWord' $true))
        }
        @{
            Group = 'Performans'; Id = 'game-dvr'; Title = 'Game Bar kayıt özelliğini kapat'; Recommended = $true
            Info = 'Xbox Game Bar''ın ekran kaydını tümüyle kapatır. O an kayıt yapmıyorsan etkisi çok küçüktür. Game Bar ile klip alıyorsan bunu seçme. NVIDIA ve OBS kayıtları etkilenmez.'
            Targets = @(
                (New-RegTarget 'HKCU\System\GameConfigStore' 'GameDVR_Enabled' 0)
                (New-RegTarget 'HKCU\Software\Microsoft\Windows\CurrentVersion\GameDVR' 'AppCaptureEnabled' 0)
            )
        }
        @{
            Group = 'Performans'; Id = 'mouse-accel'; Title = 'Fare ivmesini kapat'; Recommended = $true; After = 'Mouse'
            Info = '"İşaretçi hassasiyetini artır" seçeneğini kapatır. CS2 fareyi zaten doğrudan okur; fark masaüstünde ve diğer oyunlarda hissedilir.'
            Targets = @(
                (New-RegTarget 'HKCU\Control Panel\Mouse' 'MouseSpeed' '0' 'String')
                (New-RegTarget 'HKCU\Control Panel\Mouse' 'MouseThreshold1' '0' 'String')
                (New-RegTarget 'HKCU\Control Panel\Mouse' 'MouseThreshold2' '0' 'String')
            )
        }
        @{
            Group = 'Performans'; Id = 'sticky-keys'; Title = 'Yapışkan Tuşlar kısayolunu kapat'; Recommended = $true; Relogin = $true
            Info = 'Oyunda Shift''e beş kez basınca çıkan pencereyi engeller. Yapışkan Tuşlar özelliğini kullanıyorsan seçme.'
            Targets = @((New-RegTarget 'HKCU\Control Panel\Accessibility\StickyKeys' 'Flags' '506' 'String'))
        }
        @{
            Group = 'Performans'; Id = 'hags'; Title = 'Donanım hızlandırmalı GPU zamanlaması'; Recommended = $false; Admin = $true; Reboot = $true
            Info = 'Sonucu sisteme göre değişir. Açıp CS2''de kare sürelerini karşılaştır; takılma olursa geri al. Ekran kartı desteklemiyorsa etkisi olmaz.'
            Targets = @((New-RegTarget 'HKLM\SYSTEM\CurrentControlSet\Control\GraphicsDrivers' 'HwSchMode' 2 'DWord' (Get-HagsEnabled)))
        }
        @{
            Group = 'Performans'; Id = 'background-apps'; Title = 'Mağaza uygulamaları arka planda çalışmasın'; Recommended = $false; Admin = $true
            Info = 'Yalnızca Microsoft Store uygulamalarını etkiler; Discord ve Steam etkilenmez. Bu uygulamaların bildirimleri gecikebilir veya gelmeyebilir.'
            Targets = @((New-RegTarget "$policies\Windows\AppPrivacy" 'LetAppsRunInBackground' 2))
        }
        @{
            Group = 'Performans'; Id = 'fast-startup'; Title = 'Hızlı Başlatma''yı kapat'; Recommended = $false; Admin = $true
            Info = 'Bilgisayarın her kapanışta tam kapanmasını sağlar; açılış biraz uzar. Kapatıp açınca geçmeyen sürücü sorunlarında işe yarar.'
            Targets = @((New-RegTarget 'HKLM\SYSTEM\CurrentControlSet\Control\Session Manager\Power' 'HiberbootEnabled' 0))
        }

        # --- Gizlilik ve yapay zekâ
        @{
            Group = 'Gizlilik ve yapay zekâ'; Id = 'recall'; Title = 'Windows Recall''ı kapat'; Recommended = $true; Admin = $true; Reboot = $true
            Info = 'Destekleyen bilgisayarlarda ekran görüntüsü alıp saklayan Recall özelliğini engeller. Copilot uygulamasını Uygulama kaldır sayfasından silebilirsin.'
            Targets = @(
                (New-RegTarget "$policies\Windows\WindowsAI" 'DisableAIDataAnalysis' 1)
                (New-RegTarget "$policies\Windows\WindowsAI" 'AllowRecallEnablement' 0)
            )
        }
        @{
            Group = 'Gizlilik ve yapay zekâ'; Id = 'edge'; Title = 'Edge Copilot çubuğunu ve arka planını kapat'; Recommended = $true; Admin = $true
            Info = 'Edge''in kenar çubuğunu, Windows ile önceden açılmasını ve kapattıktan sonra arka planda kalmasını engeller. Edge''i kaldırmaz.'
            Targets = @(
                (New-RegTarget "$policies\Edge" 'HubsSidebarEnabled' 0)
                (New-RegTarget "$policies\Edge" 'StartupBoostEnabled' 0)
                (New-RegTarget "$policies\Edge" 'BackgroundModeEnabled' 0)
            )
        }
        @{
            Group = 'Gizlilik ve yapay zekâ'; Id = 'suggestions'; Title = 'Windows önerilerini kapat'; Recommended = $true
            Info = 'Başlat menüsü ve Ayarlar''daki önerileri, ipucu bildirimlerini ve önerilen uygulamaların sessizce kurulmasını kapatır.'
            Targets = @(
                foreach ($n in 'SilentInstalledAppsEnabled', 'SystemPaneSuggestionsEnabled', 'SoftLandingEnabled', 'SubscribedContent-338389Enabled',
                    'SubscribedContent-310093Enabled', 'SubscribedContent-338393Enabled', 'SubscribedContent-353694Enabled', 'SubscribedContent-353696Enabled') { New-RegTarget $cdm $n 0 }
            )
        }
        @{
            Group = 'Gizlilik ve yapay zekâ'; Id = 'advertising'; Title = 'Reklam kimliğini kapat'; Recommended = $true
            Info = 'Uygulamaların sana özel reklam göstermek için kullandığı kimliği ve kişiselleştirilmiş önerileri kapatır.'
            Targets = @(
                (New-RegTarget 'HKCU\Software\Microsoft\Windows\CurrentVersion\AdvertisingInfo' 'Enabled' 0)
                (New-RegTarget 'HKCU\Software\Microsoft\Windows\CurrentVersion\Privacy' 'TailoredExperiencesWithDiagnosticDataEnabled' 0)
            )
        }
        @{
            Group = 'Gizlilik ve yapay zekâ'; Id = 'telemetry'; Title = 'Tanılama verilerini en aza indir'; Recommended = $true; Admin = $true
            Info = 'Windows''un yalnızca zorunlu tanılama verilerini göndermesini sağlar. Home ve Pro sürümlerinde tamamen kapatılamaz.'
            Targets = @((New-RegTarget "$policies\Windows\DataCollection" 'AllowTelemetry' 1))
        }
        @{
            Group = 'Gizlilik ve yapay zekâ'; Id = 'activity'; Title = 'Etkinlik geçmişini kapat'; Recommended = $true; Admin = $true
            Info = 'Açtığın uygulama ve belgelerin etkinlik geçmişine kaydedilmesini durdurur.'
            Targets = @((New-RegTarget "$policies\Windows\System" 'PublishUserActivities' 0))
        }

        # --- Başlat ve görev çubuğu
        @{
            Group = 'Başlat ve görev çubuğu'; Id = 'web-search'; Title = 'Başlat menüsünde web aramasını kapat'; Recommended = $true; Admin = $true; Relogin = $true
            Info = 'Başlat''ta arama yapınca Bing sonuçları yerine yalnızca bilgisayarındaki uygulama ve dosyalar çıkar.'
            Targets = @((New-RegTarget 'HKCU\Software\Policies\Microsoft\Windows\Explorer' 'DisableSearchBoxSuggestions' 1))
        }
        @{
            Group = 'Başlat ve görev çubuğu'; Id = 'widgets'; Title = 'Widget''ları kapat'; Recommended = $true; Admin = $true; Relogin = $true
            Info = 'Hava durumu ve haber panelini kapatır, arka planda çalışan parçalarını durdurur.'
            Targets = @((New-RegTarget "$policies\Dsh" 'AllowNewsAndInterests' 0))
        }
        @{
            Group = 'Başlat ve görev çubuğu'; Id = 'start-recommendations'; Title = 'Başlat menüsü tavsiyelerini kapat'; Recommended = $true; Relogin = $true
            Info = 'Başlat menüsünün "Önerilen" bölümündeki uygulama tavsiyelerini ve ipuçlarını kapatır.'
            Targets = @((New-RegTarget $advanced 'Start_IrisRecommendations' 0))
        }
        @{
            Group = 'Başlat ve görev çubuğu'; Id = 'end-task'; Title = 'Sağ tıkla "Görevi sonlandır"'; Recommended = $true; Relogin = $true
            Info = 'Donan bir oyunu veya uygulamayı görev çubuğundan sağ tıklayıp kapatabilirsin.'
            Targets = @((New-RegTarget "$advanced\TaskbarDeveloperSettings" 'TaskbarEndTask' 1))
        }
        @{
            Group = 'Başlat ve görev çubuğu'; Id = 'task-view'; Title = 'Görev Görünümü düğmesini gizle'; Recommended = $false; Relogin = $true
            Info = 'Yalnızca düğmeyi kaldırır; Windows + Tab kısayolu çalışmaya devam eder.'
            Targets = @((New-RegTarget $advanced 'ShowTaskViewButton' 0))
        }
        @{
            Group = 'Başlat ve görev çubuğu'; Id = 'search-box'; Title = 'Görev çubuğundaki aramayı gizle'; Recommended = $false; Relogin = $true
            Info = 'Windows tuşuna basıp yazarak arama yapmaya devam edebilirsin.'
            Targets = @((New-RegTarget 'HKCU\Software\Microsoft\Windows\CurrentVersion\Search' 'SearchboxTaskbarMode' 0))
        }
        @{
            Group = 'Başlat ve görev çubuğu'; Id = 'taskbar-left'; Title = 'Görev çubuğunu sola hizala'; Recommended = $false; Relogin = $true
            Info = 'Başlat düğmesini Windows 10''daki gibi sola alır. Yalnızca Windows 11''de etkilidir.'
            Targets = @((New-RegTarget $advanced 'TaskbarAl' 0))
        }

        # --- Masaüstü ve Dosya Gezgini
        @{
            Group = 'Masaüstü ve Dosya Gezgini'; Id = 'file-extensions'; Title = 'Dosya uzantılarını göster'; Recommended = $true; Relogin = $true
            Info = '"resim.jpg.exe" gibi sahte dosyaları fark etmeni kolaylaştırır.'
            Targets = @((New-RegTarget $advanced 'HideFileExt' 0))
        }
        @{
            Group = 'Masaüstü ve Dosya Gezgini'; Id = 'this-pc'; Title = 'Dosya Gezgini "Bu bilgisayar" ile açılsın'; Recommended = $false; Relogin = $true
            Info = 'Dosya Gezgini, Giriş sayfası yerine disklerin listesiyle açılır.'
            Targets = @((New-RegTarget $advanced 'LaunchTo' 1))
        }
        @{
            Group = 'Masaüstü ve Dosya Gezgini'; Id = 'classic-menu'; Title = 'Klasik sağ tık menüsü'; Recommended = $false; Relogin = $true
            Info = 'Windows 11''de "Diğer seçenekleri göster" demeden tüm seçenekleri gösterir.'
            Targets = @((New-RegTarget 'HKCU\Software\Classes\CLSID\{86ca1aa0-34aa-4e8b-a509-50c905bae2a2}\InprocServer32' '' '' 'String'))
        }
        @{
            Group = 'Masaüstü ve Dosya Gezgini'; Id = 'dark-theme'; Title = 'Koyu tema'; Recommended = $false; Relogin = $true
            Info = 'Windows''u ve destekleyen uygulamaları koyu renge geçirir.'
            Targets = @(
                (New-RegTarget 'HKCU\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize' 'AppsUseLightTheme' 0)
                (New-RegTarget 'HKCU\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize' 'SystemUsesLightTheme' 0)
            )
        }
        @{
            Group = 'Masaüstü ve Dosya Gezgini'; Id = 'transparency'; Title = 'Saydamlık efektlerini kapat'; Recommended = $false
            Info = 'Görev çubuğu ve menülerdeki saydamlığı kapatır. Kazancı çok küçüktür; daha çok zayıf ekran kartlarında işe yarar.'
            Targets = @((New-RegTarget 'HKCU\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize' 'EnableTransparency' 0))
        }

        # --- Güncelleme ve ağ
        @{
            Group = 'Güncelleme ve ağ'; Id = 'delivery'; Title = 'Güncellemeleri başkalarıyla paylaşma'; Recommended = $true; Admin = $true
            Info = 'Windows''un indirdiği güncellemeleri internetteki başka bilgisayarlara göndermesini engeller. Güncellemeler normal gelmeye devam eder.'
            Targets = @((New-RegTarget "$policies\Windows\DeliveryOptimization" 'DODownloadMode' 0))
        }
        @{
            Group = 'Güncelleme ve ağ'; Id = 'driver-updates'; Title = 'Windows Update sürücü kurmasın'; Recommended = $false; Admin = $true
            Info = 'Ekran kartı sürücünün üzerine eskisinin kurulmasını önler. Format sonrası bunu seçmeden önce tüm sürücülerinin kurulu olduğundan emin ol.'
            Targets = @((New-RegTarget "$policies\Windows\WindowsUpdate" 'ExcludeWUDriversInQualityUpdate' 1))
        }
        if ($network) {
            @{
                Group = 'Güncelleme ve ağ'; Id = 'ethernet-power'; Title = 'Ethernet enerji tasarrufunu kapat'; Recommended = $false; Admin = $true; Reboot = $true
                Info = 'Bazı ağ kartlarında görülen kısa kopmaları önleyebilir. Bağlantın sorunsuzsa gerekmez; ping düşürmez.'
                Targets = $network
            }
        }
    )
}

# Yalnızca bu listedekiler kaldırılabilir. Hepsi Microsoft Store'dan yeniden kurulabilir.
function Get-RemovableCatalog {
    @(
        @{ Id = 'Microsoft.Copilot'; Title = 'Copilot'; Recommended = $true; Info = 'Microsoft''un yapay zekâ asistanı.' }
        @{ Id = 'Microsoft.BingSearch'; Title = 'Bing Arama'; Recommended = $true; Info = 'Başlat menüsündeki Bing web sonuçları.' }
        @{ Id = 'Microsoft.BingNews'; Title = 'Haberler'; Recommended = $true; Info = 'Microsoft haber uygulaması.' }
        @{ Id = 'Microsoft.MicrosoftSolitaireCollection'; Title = 'Solitaire'; Recommended = $true; Info = 'Reklamlı kart oyunları.' }
        @{ Id = 'Microsoft.MicrosoftOfficeHub'; Title = 'Microsoft 365 (tanıtım uygulaması)'; Recommended = $true; Info = 'Kurulu Word ve Excel programlarını silmez.' }
        @{ Id = 'Microsoft.WindowsFeedbackHub'; Title = 'Geri Bildirim Merkezi'; Recommended = $true; Info = 'Microsoft''a geri bildirim gönderme uygulaması.' }
        @{ Id = 'Microsoft.Windows.DevHome'; Title = 'Dev Home'; Recommended = $true; Info = 'Yazılımcılar için pano.' }
        @{ Id = '7EE7776C.LinkedInforWindows'; Title = 'LinkedIn'; Recommended = $true; Info = 'LinkedIn uygulaması.' }
        @{ Id = 'Clipchamp.Clipchamp'; Title = 'Clipchamp'; Recommended = $false; Info = 'Video düzenleyici. Klip düzenliyorsan kalsın.' }
        @{ Id = 'Microsoft.PowerAutomateDesktop'; Title = 'Power Automate'; Recommended = $false; Info = 'Otomasyon aracı.' }
        @{ Id = 'Microsoft.BingWeather'; Title = 'Hava Durumu'; Recommended = $false; Info = 'Hava durumu uygulaması.' }
        @{ Id = 'Microsoft.Todos'; Title = 'Microsoft To Do'; Recommended = $false; Info = 'Yapılacaklar listesi.' }
        @{ Id = 'Microsoft.OutlookForWindows'; Title = 'Outlook (yeni)'; Recommended = $false; Info = 'E-posta uygulaması. Kullanıyorsan kalsın.' }
        @{ Id = 'MSTeams'; Title = 'Microsoft Teams'; Recommended = $false; Info = 'Okul veya iş için kullanıyorsan kalsın.' }
        @{ Id = 'Microsoft.YourPhone'; Title = 'Telefon Bağlantısı'; Recommended = $false; Info = 'Telefonunu bilgisayara bağlar.' }
        @{ Id = 'MicrosoftCorporationII.QuickAssist'; Title = 'Hızlı Yardım'; Recommended = $false; Info = 'Uzaktan yardım aracı.' }
        @{ Id = 'Microsoft.GetHelp'; Title = 'Yardım Al'; Recommended = $false; Info = 'Bazı Windows sorun gidericileri bu uygulamayı kullanır.' }
        @{ Id = 'Microsoft.WindowsMaps'; Title = 'Haritalar'; Recommended = $false; Info = 'Harita uygulaması.' }
        @{ Id = 'Microsoft.MicrosoftStickyNotes'; Title = 'Yapışkan Notlar'; Recommended = $false; Info = 'Eşitlenmemiş notların silinir. Kullanıyorsan kalsın.' }
        @{ Id = 'Microsoft.WindowsSoundRecorder'; Title = 'Ses Kaydedici'; Recommended = $false; Info = 'Kayıtlarını önce başka bir yere kopyala.' }
    )
}

# Kimlikler winget deposundakilerle birebir aynıdır. Match, Windows'un kurulu programlar kaydındaki ada uyan ifadedir.
function Get-ProgramCatalog {
    @(
        @{ Id = 'Microsoft.VCRedist.2015+.x64'; Match = '^Microsoft Visual C\+\+ (v14|2015-20\d\d) Redistributable \(x64\)'; Title = 'Visual C++ (x64)'; Recommended = $true; Info = 'Birçok oyun ve program için gerekir.' }
        @{ Id = 'Microsoft.VCRedist.2015+.x86'; Match = '^Microsoft Visual C\+\+ (v14|2015-20\d\d) Redistributable \(x86\)'; Title = 'Visual C++ (x86)'; Recommended = $true; Info = '32 bit oyun ve programlar için gerekir.' }
        @{ Id = 'Valve.Steam'; Match = '^Steam$'; Title = 'Steam'; Recommended = $true; Info = 'CS2 için gerekir.' }
        @{ Id = 'FACEITLTD.FACEITClient'; Match = '^FACEIT(?! Anti)'; Title = 'FACEIT'; Recommended = $true; Info = 'FACEIT istemcisi.' }
        @{ Id = 'FACEITLTD.FACEITAC'; Match = '^FACEIT Anti-Cheat'; Title = 'FACEIT Anti-Cheat'; Recommended = $true; Info = 'Kurulumdan sonra yeniden başlatma gerekir. Önce FACEIT kontrolü sayfasına bak.' }
        @{ Id = 'Discord.Discord'; Match = '^Discord$'; Title = 'Discord'; Recommended = $true; Info = 'Sesli sohbet.' }
        @{ Id = '7zip.7zip'; Match = '^7-Zip'; Title = '7-Zip'; Recommended = $true; Info = 'Arşiv açma programı.' }
        @{ Id = 'Google.Chrome'; Match = '^Google Chrome$'; Title = 'Google Chrome'; Recommended = $false; Info = 'Tarayıcı.' }
        @{ Id = 'Brave.Brave'; Match = '^Brave$'; Title = 'Brave'; Recommended = $false; Info = 'Tarayıcı.' }
        @{ Id = 'Mozilla.Firefox'; Match = '^Mozilla Firefox'; Title = 'Firefox'; Recommended = $false; Info = 'Tarayıcı.' }
        @{ Id = 'Spotify.Spotify'; Match = '^Spotify$'; Title = 'Spotify'; Recommended = $false; Info = 'Yönetici olarak açıkken kurulmayabilir.' }
        @{ Id = 'OBSProject.OBSStudio'; Match = '^OBS Studio'; Title = 'OBS Studio'; Recommended = $false; Info = 'Yayın ve ekran kaydı.' }
        @{ Id = 'VideoLAN.VLC'; Match = '^VLC media player'; Title = 'VLC'; Recommended = $false; Info = 'Video oynatıcı.' }
        @{ Id = 'Notepad++.Notepad++'; Match = '^Notepad\+\+'; Title = 'Notepad++'; Recommended = $false; Info = 'Metin düzenleyici.' }
        @{ Id = 'SteelSeries.GG'; Match = '^SteelSeries GG'; Title = 'SteelSeries GG'; Recommended = $false; Info = 'SteelSeries donanımı için.' }
        @{ Id = 'Logitech.GHUB'; Match = '^Logitech G HUB'; Title = 'Logitech G HUB'; Recommended = $false; Info = 'Logitech donanımı için.' }
        @{ Id = 'EpicGames.EpicGamesLauncher'; Match = '^Epic Games Launcher'; Title = 'Epic Games'; Recommended = $false; Info = 'Oyun başlatıcı.' }
    )
}
