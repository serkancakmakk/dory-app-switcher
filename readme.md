# SwapApp

> Dory benzeri, sıfır-konfigürasyonlu bir macOS app switcher. ⌘+Tab'a bastığında
> en çok kullandığın uygulamalar ekranda **radyal bir yelpaze** olarak açılır —
> harf yaz, tıkla ya da tutup bırak, anında geç.

![platform](https://img.shields.io/badge/platform-macOS%2013%2B-blue)
![language](https://img.shields.io/badge/Swift-5.9%2B-orange)
![ui](https://img.shields.io/badge/UI-SwiftUI%20%2B%20AppKit-purple)

Menü çubuğunda yaşar (Dock'ta görünmez), hafiftir ve anlık tepki verir.

---

## ✨ Öne çıkan: Radyal Switcher (zero-config)

Kısayol atamana gerek yok — uygulamalar **kullanım alışkanlığına göre** sıralanır.

- **⌘ + Tab** → yelpaze açılır, bir sonraki uygulamaya geçer. Tab ile ilerle,
  ⇧Tab ile geri git, **⌘'yi bırak** → seçili uygulamaya geç (klasik "flick").
- **Harf yaz** → her ikonun üstündeki harfe basınca o uygulamaya anında atla.
- **Açma kısayolu + tıklama modu** → kendi global kısayolunu ata; bu kısayolla
  açılınca panel kalır, **mouse ile tıklayarak** seçebilirsin. Dışarı tıkla / Esc ile kapan.
- **Alışkanlık öğrenme** → en sık + en yakın zamanda kullandıkların öne çıkar.

### Görünüm varyasyonları

| Layout | Açıklama |
|--------|----------|
| **Arc** | Yukarı açılan yelpaze |
| **Ring** | Tam halka / donut |
| **Peacock** | Tek pivottan açılan kart destesi |
| **Grid** | AltTab tarzı kart şeridi |

### Konumlandırma

**Center / Top / Bottom / Left / Right** — switcher'ı ekran kenarına sabitle
(AltTab gibi). Kenara alınınca radyal düzenler düz tarafı kenara dayalı **yarım
daireye** döner; Grid sol/sağda dikey sütuna geçer.

---

## Diğer özellikler

- **Uygulama başına global hotkey** — `⌥S` → Safari gibi. Bas, öne gelsin; kapalıysa açılsın.
- **Toggle** — aynı kısayola tekrar basınca uygulamayı gizle.
- **Pencere döngüsü** — aynı uygulamanın pencereleri arasında geçiş (Accessibility izni gerekir).
- **Arama paleti** — tek kısayolla açılan, fuzzy aramalı Spotlight benzeri uygulama seçici.
- **Profiller** — birden çok kısayol seti; JSON içe/dışa aktarma.
- **Açılışta başlat** — `SMAppService` ile login item.

## Gereksinimler

- macOS 13.0 (Ventura) veya üzeri
- Swift 5.9+ toolchain (Xcode veya Command Line Tools)

## Derleme ve Çalıştırma

Geliştirme için hızlı çalıştırma:

```bash
swift run
```

Tam `.app` paketi (Accessibility izni ve açılışta başlat'ın doğru çalışması için önerilir):

```bash
./build-app.sh release
open build/SwapApp.app
```

### Kalıcı imzalama (izni her derlemede tekrar vermemek için)

Ad-hoc imza her derlemede değiştiğinden verdiğin Accessibility izni geçersiz olur.
Tek seferlik sabit bir geliştirme kimliği oluştur:

```bash
./setup-signing.sh      # "SwapApp Dev" kod imzalama kimliği oluşturur
./build-app.sh release  # artık bu sabit kimlikle imzalanır
```

> **Accessibility izni:** Radyal switcher (⌘+Tab) ve pencere döngüsü, tuşları
> global yakalamak için **Accessibility** izni gerektirir. Sistem Ayarları →
> Gizlilik ve Güvenlik → Erişilebilirlik altından SwapApp'e izin ver.

## Kullanım

1. Menü çubuğundaki SwapApp ikonundan **Settings…**'i aç.
2. **Radial** sekmesinden tetik tuşunu, düzeni (Arc/Ring/Peacock/Grid), konumu ve
   açma kısayolunu ayarla.
3. **Shortcuts** sekmesinde **Add App** ile uygulamalara özel kısayollar ata.
4. **General** ve **Profiles** sekmelerinden palet kısayolu, açılışta başlatma ve
   profilleri yönet.

## Mimari

| Katman | Dosya |
|--------|-------|
| Giriş / yaşam döngüsü | `SwapAppApp.swift`, `AppDelegate.swift` |
| Radyal switcher | `Radial/RadialMenuController.swift`, `RadialMenuView.swift`, `RadialMenuModel.swift` |
| Alışkanlık öğrenme | `Radial/UsageTracker.swift` |
| Global hotkey (Carbon) | `Core/HotKeyManager.swift` |
| Uygulama aktivasyon/toggle | `Core/AppActivator.swift` |
| Pencere döngüsü (AX) | `Core/WindowCycler.swift`, `Core/AccessibilityPermission.swift` |
| Açılışta başlat | `Core/LoginItemManager.swift` |
| Veri & kalıcılık | `Models/`, `Store/ProfileStore.swift` |
| Menü çubuğu | `MenuBar/StatusItemController.swift` |
| Arama paleti | `Palette/` |
| Ayarlar UI | `Settings/` |

Değişiklik geçmişi için [changelog.md](changelog.md).

## Lisans

MIT
