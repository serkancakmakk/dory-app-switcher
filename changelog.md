# Changelog

Bu projedeki tüm önemli değişiklikler bu dosyada belgelenir.
Format [Keep a Changelog](https://keepachangelog.com/tr/1.0.0/) temellidir.

## [Unreleased]

### Eklenenler (v1.0.0)

#### Radyal Switcher (ana özellik — zero-config, ⌘+Tab)
- **⌘ basılıyken Tab** → ekranda en çok kullanılan uygulamaların kart-yelpaze
  şeklinde açılması; sistem app switcher'ının yerini alır (`CGEvent` tap ile Tab
  yakalanır).
- Tab ile ileri, ⇧Tab ile geri seçim; ⌘ bırakılınca seçili uygulamaya geçiş.
- Kısayol atamaya gerek yok: her uygulama otomatik bir harf alır, harfe basınca
  anında geçiş.
- Mouse ile üzerine gelip seçme/tıklama; ←/→ ile gezinme; Esc ile iptal.
- Alışkanlık öğrenme: uygulamalar kullanım sıklığı + yakınlığına göre sıralanır
  (`UsageTracker`).
- Görseldeki gibi döndürülmüş petal kartlar + üzerinde dik duran ikonlar; ortadaki
  hub seçili uygulamanın adını gösterir.
- Ayarlanabilir tetik (⌘/⌥/⌃ + Tab) ve gösterilen uygulama sayısı (Radial sekmesi).
- **Görünüm varyasyonları:** Arc (yelpaze), Ring (tam halka/donut), Peacock
  (tek pivottan açılan kart destesi) ve Grid (AltTab tarzı kart şeridi) düzenleri.
- **Konumlandırma:** Switcher'ı ekranda Merkez/Üst/Alt/Sol/Sağ kenara sabitleme
  (AltTab gibi). Grid düzeni sol/sağda dikey sütuna döner.
- **Kenara yapışık yarım-radyal:** Sol/Sağ/Üst/Alt seçilince Arc/Ring düzeni,
  düz tarafı kenara dayalı yarım daireye dönüşüp içeri doğru açılır; Peacock da
  açılma yönüne göre döner.
- **Giriş animasyonu:** Menü açılırken yumuşak ölçek + sönümleme (spring) geçişi.
- **Açma kısayolu + tıklama modu:** Radyal switcher'a özel global kısayol atanabilir
  (Radial sekmesi). Bu kısayolla açılınca panel "tıklama modunda" gelir: mouse ile
  üzerine gelip tıklayarak veya harf yazarak uygulamaya geçilir; dışarı tıklayınca
  ya da Esc ile kapanır. (⌘+Tab "bas-bırak" modu olarak kalır.)

#### Çekirdek
- Menü çubuğu agent uygulaması (Dock ikonu yok, `NSApplicationPolicy.accessory`).
- Uygulama başına atanabilen global klavye kısayolları (Carbon `RegisterEventHotKey`).
- Kısayola basınca uygulamayı öne getirme; çalışmıyorsa otomatik başlatma.
- Toggle modu: aynı kısayola tekrar basınca uygulamayı gizle/öne getir.
- Pencereler arası geçiş: aynı uygulamanın açık pencereleri arasında döngü
  (Accessibility API ile).

#### Arama Paleti
- Tek kısayolla açılan Spotlight benzeri arama paleti (floating `NSPanel`).
- Kurulu ve çalışan uygulamalarda fuzzy arama, ikonlu sonuç listesi.
- Ok tuşlarıyla gezinme, Enter ile geçiş, Esc ile kapatma, focus kaybında kapanma.

#### Profiller
- Birden fazla kısayol profili oluşturma ve aralarında geçiş (menü çubuğundan da).
- Profilleri JSON olarak içe/dışa aktarma ve yedekleme.

#### Sistem Entegrasyonu
- Açılışta otomatik başlatma (`SMAppService`).
- Accessibility izni yönetimi (pencere döngüsü için) ve Sistem Ayarları'na yönlendirme.
- Ayarlar ekranı: kısayol atama (çakışma uyarısıyla), genel ayarlar, profiller (SwiftUI).
- Kısayollar Application Support altında `profiles.json` olarak kalıcı saklanır.

### Gelecek Fikirler (v1 sonrası)
- iCloud ile profil senkronizasyonu.
- Uygulama yerine belge/URL/komut kısayolları.
- "Son kullanılan uygulama"ya hızlı geçiş.
- Palet için son kullanılanlara öncelik veren akıllı sıralama.
