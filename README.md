# CS2 FACEIT Optimizer

CS2 ve FACEIT oynayanlar için Türkçe arayüzlü Windows ayar aracı. Format sonrası kurulumu hızlandırmak için hazırlandı.

![Ayarlar ekranı](docs/ayarlar.png)

- Onaylamadan hiçbir şey değişmez. Önce ne yapacağını gösterir.
- Ayarların eski değerlerini yedekler; tek tek veya topluca geri alır.
- Kullanmadığın Windows uygulamalarını kaldırır, seçtiğin programları kurar.
- Windows'un güvenlik korumalarına, CS2 dosyalarına ve FACEIT'e dokunmaz.
- Arka planda çalışmaz. İnterneti yalnızca **Program kur** sayfasında, sen onaylayınca kullanır.

## Kurulum

Gereken: Windows 10 veya 11. Ek program kurman gerekmez.

1. Bu sayfada **Code > Download ZIP** ile dosyayı indir.
2. ZIP'e sağ tıkla, **Tümünü ayıkla** de. ZIP'in içinden çalıştırma.
3. Ayıklanan klasörde **`Baslat.cmd`** dosyasına çift tıkla.

Windows, internetten indirilen dosyalar için uyarı gösterebilir. Kodun tamamı bu depoda açık; çalıştırmadan önce inceleyebilirsin.

Kaldırmak için önce uygulamada **Tümünü geri al** de, sonra klasörü sil. Klasörü önce silersen ayarlar değişmiş olarak kalır.

## Format sonrası sıra

1. Windows Update'i bitir ve bilgisayarı yeniden başlat.
2. Anakart ve ekran kartı sürücülerini üreticinin sitesinden kur. Bağlantılar **Program kur** sayfasında.
3. `Baslat.cmd` dosyasını aç ve sol alttan **Yönetici olarak aç** de.
4. **Ayarlar:** geri yükleme noktası kutusunu işaretle, **Önerilenleri seç > Önizle > Uygula**.
5. **Uygulama kaldır:** Copilot gibi istemediklerini seçip kaldır.
6. **FACEIT kontrolü:** "Kontrol et" yazan bir şey varsa önce onu düzelt.
7. **Program kur:** Steam, FACEIT ve diğerlerini seçip kur.
8. Bilgisayarı yeniden başlat.

## Ayarlar

### Performans

| Ayar | Ne yapar | Durum |
|---|---|---|
| Yüksek performanslı güç ayarı | İşlemcinin oyun sırasında hız düşürmesini azaltır. Windows ayarlarında güç modu "En iyi performans" ise bu zaten ayarlıdır. Dizüstünde pil daha çabuk biter. | Önerilen |
| USB uyku modunu kapat | Fare, klavye ve kulaklığın bağlı olduğu USB bağlantı noktalarının uykuya geçmesini engeller. Etkin güç planına uygulanır. | Önerilen |
| Oyun Modu açık | Oyun sırasında Windows Update sürücü kurulumlarını ve yeniden başlatma bildirimlerini erteler. | Önerilen |
| Game Bar kayıt özelliğini kapat | Xbox Game Bar'ın ekran kaydını tümüyle kapatır. O an kayıt yapmıyorsan etkisi çok küçüktür. Game Bar ile klip alıyorsan bunu seçme. NVIDIA ve OBS kayıtları etkilenmez. | Önerilen |
| Fare ivmesini kapat | "İşaretçi hassasiyetini artır" seçeneğini kapatır. CS2 fareyi zaten doğrudan okur; fark masaüstünde ve diğer oyunlarda hissedilir. | Önerilen |
| Yapışkan Tuşlar kısayolunu kapat | Oyunda Shift'e beş kez basınca çıkan pencereyi engeller. Yapışkan Tuşlar özelliğini kullanıyorsan seçme. | Önerilen |
| Donanım hızlandırmalı GPU zamanlaması | Sonucu sisteme göre değişir. Açıp CS2'de kare sürelerini karşılaştır; takılma olursa geri al. Ekran kartı desteklemiyorsa etkisi olmaz. | İsteğe bağlı, yönetici |
| Mağaza uygulamaları arka planda çalışmasın | Yalnızca Microsoft Store uygulamalarını etkiler; Discord ve Steam etkilenmez. Bu uygulamaların bildirimleri gecikebilir veya gelmeyebilir. | İsteğe bağlı, yönetici |
| Hızlı Başlatma'yı kapat | Bilgisayarın her kapanışta tam kapanmasını sağlar; açılış biraz uzar. Kapatıp açınca geçmeyen sürücü sorunlarında işe yarar. | İsteğe bağlı, yönetici |

### Gizlilik ve yapay zekâ

| Ayar | Ne yapar | Durum |
|---|---|---|
| Windows Recall'ı kapat | Destekleyen bilgisayarlarda ekran görüntüsü alıp saklayan Recall özelliğini engeller. Copilot uygulamasını Uygulama kaldır sayfasından silebilirsin. | Önerilen, yönetici |
| Edge Copilot çubuğunu ve arka planını kapat | Edge'in kenar çubuğunu, Windows ile önceden açılmasını ve kapattıktan sonra arka planda kalmasını engeller. Edge'i kaldırmaz. | Önerilen, yönetici |
| Windows önerilerini kapat | Başlat menüsü ve Ayarlar'daki önerileri, ipucu bildirimlerini ve önerilen uygulamaların sessizce kurulmasını kapatır. | Önerilen |
| Reklam kimliğini kapat | Uygulamaların sana özel reklam göstermek için kullandığı kimliği ve kişiselleştirilmiş önerileri kapatır. | Önerilen |
| Tanılama verilerini en aza indir | Windows'un yalnızca zorunlu tanılama verilerini göndermesini sağlar. Home ve Pro sürümlerinde tamamen kapatılamaz. | Önerilen, yönetici |
| Etkinlik geçmişini kapat | Açtığın uygulama ve belgelerin etkinlik geçmişine kaydedilmesini durdurur. | Önerilen, yönetici |

### Başlat ve görev çubuğu

| Ayar | Ne yapar | Durum |
|---|---|---|
| Başlat menüsünde web aramasını kapat | Başlat'ta arama yapınca Bing sonuçları yerine yalnızca bilgisayarındaki uygulama ve dosyalar çıkar. | Önerilen, yönetici |
| Widget'ları kapat | Hava durumu ve haber panelini kapatır, arka planda çalışan parçalarını durdurur. | Önerilen, yönetici |
| Başlat menüsü tavsiyelerini kapat | Başlat menüsünün "Önerilen" bölümündeki uygulama tavsiyelerini ve ipuçlarını kapatır. | Önerilen |
| Sağ tıkla "Görevi sonlandır" | Donan bir oyunu veya uygulamayı görev çubuğundan sağ tıklayıp kapatabilirsin. | Önerilen |
| Görev Görünümü düğmesini gizle | Yalnızca düğmeyi kaldırır; Windows + Tab kısayolu çalışmaya devam eder. | İsteğe bağlı |
| Görev çubuğundaki aramayı gizle | Windows tuşuna basıp yazarak arama yapmaya devam edebilirsin. | İsteğe bağlı |
| Görev çubuğunu sola hizala | Başlat düğmesini Windows 10'daki gibi sola alır. Yalnızca Windows 11'de etkilidir. | İsteğe bağlı |

### Masaüstü ve Dosya Gezgini

| Ayar | Ne yapar | Durum |
|---|---|---|
| Dosya uzantılarını göster | "resim.jpg.exe" gibi sahte dosyaları fark etmeni kolaylaştırır. | Önerilen |
| Dosya Gezgini "Bu bilgisayar" ile açılsın | Dosya Gezgini, Giriş sayfası yerine disklerin listesiyle açılır. | İsteğe bağlı |
| Klasik sağ tık menüsü | Windows 11'de "Diğer seçenekleri göster" demeden tüm seçenekleri gösterir. | İsteğe bağlı |
| Koyu tema | Windows'u ve destekleyen uygulamaları koyu renge geçirir. | İsteğe bağlı |
| Saydamlık efektlerini kapat | Görev çubuğu ve menülerdeki saydamlığı kapatır. Kazancı çok küçüktür; daha çok zayıf ekran kartlarında işe yarar. | İsteğe bağlı |

### Güncelleme ve ağ

| Ayar | Ne yapar | Durum |
|---|---|---|
| Güncellemeleri başkalarıyla paylaşma | Windows'un indirdiği güncellemeleri internetteki başka bilgisayarlara göndermesini engeller. Güncellemeler normal gelmeye devam eder. | Önerilen, yönetici |
| Windows Update sürücü kurmasın | Ekran kartı sürücünün üzerine eskisinin kurulmasını önler. Format sonrası bunu seçmeden önce tüm sürücülerinin kurulu olduğundan emin ol. | İsteğe bağlı, yönetici |
| Ethernet enerji tasarrufunu kapat | Bazı ağ kartlarında görülen kısa kopmaları önleyebilir. Bağlantın sorunsuzsa gerekmez; ping düşürmez. | İsteğe bağlı, yönetici |

"Yönetici" yazan bazı ayarlar Windows ilkesi olarak kaydedilir. Bu yüzden Ayarlar'da "Bazı ayarlar kuruluşunuz tarafından yönetiliyor" yazısı görünebilir; geri alınca kaybolur.

Büyük bir FPS artışı bekleme. Bu ayarlar daha çok temiz ve kararlı bir kurulum içindir.

## Uygulama kaldır

- **Önerilenler:** Copilot, Bing Arama, Haberler, Solitaire, Microsoft 365 (tanıtım uygulaması), Geri Bildirim Merkezi, Dev Home, LinkedIn
- **Kullanmıyorsan:** Clipchamp, Power Automate, Hava Durumu, Microsoft To Do, Outlook (yeni), Microsoft Teams, Telefon Bağlantısı, Hızlı Yardım, Yardım Al, Haritalar, Yapışkan Notlar, Ses Kaydedici

Yalnızca senin hesabından kaldırılır ve uygulamanın verileri silinir. Geri yüklemek için sayfanın altındaki **Mağazada aç** düğmesini kullan. **Tümünü geri al** uygulamaları geri kurmaz.

## Program kur

- **Önerilenler:** Visual C++ (x64), Visual C++ (x86), Steam, FACEIT, FACEIT Anti-Cheat, Discord, 7-Zip
- **İsteğe bağlı:** Google Chrome, Brave, Firefox, Spotify, OBS Studio, VLC, Notepad++, SteelSeries GG, Logitech G HUB, Epic Games

Programlar Windows'un paket yöneticisi `winget` ile ayrı bir pencerede kurulur. Zaten kurulu olanlar "Kurulu" görünür ve seçilemez.

## Diğer sayfalar

- **FACEIT kontrolü:** Secure Boot, TPM, VBS, bellek bütünlüğü, IOMMU, Defender ve FACEIT Anti-Cheat durumunu gösterir. Hiçbirini değiştirmez.
- **Sistem:** Yenileme hızı, Resizable BAR (NVIDIA), bellek, disk ve en çok bellek kullanan uygulamalar.
- **CS2 önerileri:** Oyunun içinden kendin yapabileceğin ayarlar.

## Bilerek eklenmeyenler

| Ayar | Neden yok |
|---|---|
| Defender, güvenlik duvarı, UAC veya SmartScreen'i kapatma | Bilgisayarı korumasız bırakır. |
| Bellek bütünlüğü, VBS veya Secure Boot'u kapatma | Güvenliği düşürür ve FACEIT'e girişi engelleyebilir. |
| Toplu servis kapatma | Güncelleme, ağ, Bluetooth veya yazıcı bozulabilir. |
| Windows güncellemelerini engelleme | Güvenlik yamaları gelmez. |
| OneDrive'ı kaldırma | Masaüstü ve Belgeler OneDrive'da olabilir; dosyalarına ulaşamayabilirsin. |
| Edge, WebView, Store veya Xbox bileşenlerini kaldırma | Başka uygulama ve oyunlar bunları kullanır. |
| Tüm uygulamaları toplu silme | Fotoğraflar, Hesap Makinesi gibi gerekli uygulamalar da gider. |
| Bellek sıkıştırmayı kapatma | Belleği dolu sistemlerde takılmayı artırabilir. |
| Zamanlayıcı servisi, çekirdek kapatma, "gerçek zamanlı" öncelik | Kazancı belirsizdir, takılma yapabilir. |

## Yedek ve geri alma

Yedek `%LOCALAPPDATA%\CS2FaceitOptimizer\backup.json` dosyasındadır. İlk değer korunur; aynı ayarı tekrar uygulamak yedeği bozmaz. Bu dosyayı silersen uygulama eski değerlere dönemez.

## Geliştirme

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -STA -File tests\Run-Tests.ps1
```

Testler gerçek ayarları değiştirmez; geçici bir kayıt defteri anahtarı, geçici bir güç planı kopyası ve sahte uygulama paketleri kullanır.

---

Bu proje FACEIT veya Valve ile bağlantılı değildir. Kendi sorumluluğunda kullan.
