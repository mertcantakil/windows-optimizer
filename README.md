# CS2 FACEIT Optimizer

CS2 ve FACEIT oynayanlar için Türkçe arayüzlü, geri alınabilir Windows ayar aracı.

![Ayarlar ekranı](docs/ayarlar.png)

- Onaylamadan hiçbir ayar değişmez. Önce hangi değerin neye dönüşeceğini gösterir.
- Eski değerleri yedekler; tek tek veya topluca geri alır.
- İnternete bağlanmaz, program indirmez, arka planda çalışmaz.
- Windows'un güvenlik korumalarına, CS2 dosyalarına ve FACEIT'e dokunmaz.

## Kurulum

Gereken: Windows 10 veya 11. Ek program kurman gerekmez.

1. Bu sayfada **Code > Download ZIP** ile dosyayı indir.
2. ZIP'e sağ tıkla, **Tümünü ayıkla** de. ZIP'in içinden çalıştırma.
3. Ayıklanan klasörde **`Baslat.cmd`** dosyasına çift tıkla.

Windows, internetten indirilen dosyalar için uyarı gösterebilir. Kodun tamamı bu depoda açık; çalıştırmadan önce inceleyebilirsin.

Kaldırmak için önce uygulamada **Tümünü geri al** de, sonra klasörü sil. Klasörü önce silersen ayarlar değişmiş olarak kalır.

## Kullanım

1. **Önerilenleri seç** düğmesine bas veya ayarları tek tek işaretle.
2. **Önizle** ile değişecek değerleri gör.
3. **Uygula** ile onayla.

Çoğu ayar yönetici izni istemez. Geri yükleme noktası ve GPU zamanlaması için sol alttaki **Yönetici olarak aç** düğmesini kullan.

## Ayarlar

| Ayar | Ne yapar | Durum |
|---|---|---|
| Yüksek performanslı güç ayarı | İşlemcinin oyunda hız düşürmesini azaltır. Windows güç modu "En iyi performans" ise zaten ayarlı görünür. | Önerilen |
| USB uyku modunu kapat | Fare, klavye ve kulaklık bağlantılarının uykuya geçmesini engeller. | Önerilen |
| Game Bar kayıt özelliğini kapat | Xbox Game Bar ekran kaydını tümüyle kapatır. Klip alıyorsan seçme. | Önerilen |
| Oyun Modu açık | Oyun sırasında Windows Update kesintilerini azaltır. | Önerilen |
| Fare ivmesini kapat | "İşaretçi hassasiyetini artır" seçeneğini kapatır. | Önerilen |
| Windows önerilerini kapat | Önerileri ve sessiz uygulama kurulumlarını kapatır. FPS artırmaz. | Önerilen |
| Saydamlık efektlerini kapat | Menü ve görev çubuğu saydamlığını kapatır. | İsteğe bağlı |
| Donanım hızlandırmalı GPU zamanlaması | Etkisi sisteme göre değişir. Yönetici izni ve yeniden başlatma ister. | İsteğe bağlı |

Büyük bir FPS artışı bekleme. Bu ayarlar daha çok kararlılık içindir; sonuç donanıma göre değişir.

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
| Bellek sıkıştırmayı kapatma | Belleği dolu sistemlerde takılmayı artırabilir. |
| Zamanlayıcı servisi, çekirdek kapatma, "gerçek zamanlı" öncelik | Kazancı belirsizdir, takılma yapabilir. |

## Yedek ve geri alma

Yedek `%LOCALAPPDATA%\CS2FaceitOptimizer\backup.json` dosyasındadır. İlk değer korunur; aynı ayarı tekrar uygulamak yedeği bozmaz. Bu dosyayı silersen uygulama eski değerlere dönemez.

## Geliştirme

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -STA -File tests\Run-Tests.ps1
```

Testler gerçek ayarları değiştirmez; geçici bir kayıt defteri anahtarı ve geçici bir güç planı kopyası kullanıp siler.

---

Bu proje FACEIT veya Valve ile bağlantılı değildir. Kendi sorumluluğunda kullan.
