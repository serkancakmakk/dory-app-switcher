# SwapApp

> Sıfır-konfigürasyonlu bir macOS app switcher. **⌘ + Tab**'a bastığında en çok
> kullandığın uygulamalar ekranda **radyal bir yelpaze** olarak açılır — harf yaz,
> tıkla ya da tutup bırak, anında geç.

![platform](https://img.shields.io/badge/platform-macOS%2013%2B-blue)
![language](https://img.shields.io/badge/Swift-5.9%2B-orange)
![ui](https://img.shields.io/badge/UI-SwiftUI%20%2B%20AppKit-purple)
![license](https://img.shields.io/badge/license-MIT-green)

Menü çubuğunda yaşar, Dock'ta görünmez. Hafiftir ve anlık tepki verir.

---

## İçindekiler

- [Radyal Switcher](#radyal-switcher)
- [Diğer özellikler](#diğer-özellikler)
- [Kurulum](#kurulum)
- [Kullanım](#kullanım)
- [Mimari](#mimari)
- [Lisans](#lisans)

---

## Radyal Switcher

Kısayol atamana gerek yok. Uygulamalar **kullanım alışkanlığına göre** sıralanır —
en sık ve en yakın zamanda kullandıkların öne çıkar.

| Etkileşim | Ne yapar |
|-----------|----------|
| **⌘ + Tab** | Yelpazeyi açar ve bir sonraki uygulamaya geçer. `Tab` ileri, `⇧Tab` geri. **⌘'yi bırak** → seçili uygulamaya geç (klasik "flick"). |
| **Harf yaz** | Her ikonun üstündeki harfe basınca o uygulamaya anında atla. |
| **Açma kısayolu** | Kendi global kısayolunu ata; bu kısayolla açılınca panel kalır ve **mouse ile tıklayarak** seçersin. Dışarı tıkla veya `Esc` ile kapat. |

### Görünüm

Dört farklı yerleşim ve beş konum arasında seçim yapabilirsin.

| Layout | Açıklama |
|--------|----------|
| **Arc** | Yukarı açılan yelpaze |
| **Ring** | Tam halka / donut |
| **Peacock** | Tek pivottan açılan kart destesi |
| **Grid** | AltTab tarzı kart şeridi |

**Konum:** Center · Top · Bottom · Left · Right. Switcher'ı ekran kenarına
sabitleyebilirsin (AltTab gibi) — kenara alınınca radyal düzenler **yarım daireye**
döner, Grid ise dikey sütuna geçer.

---

## Diğer özellikler

- **Uygulama başına global hotkey** — örneğin `⌥S` → Safari. Bas, öne gelsin; kapalıysa açılsın.
- **Toggle** — aynı kısayola tekrar basınca uygulamayı gizle.
- **Pencere döngüsü** — aynı uygulamanın pencereleri arasında geçiş (Accessibility izni gerekir).
- **Arama paleti** — tek kısayolla açılan, fuzzy aramalı, Spotlight benzeri uygulama seçici.
- **Profiller** — birden çok kısayol seti; JSON içe/dışa aktarma.
- **Açılışta başlat** — `SMAppService` ile login item.

---

## Kurulum

**Gereksinimler:** macOS 13.0 (Ventura)+ ve Swift 5.9+ toolchain (Xcode ya da Command Line Tools).

Geliştirme sırasında hızlı çalıştırmak için:

```bash
swift run
```

Tam `.app` paketi için (Accessibility izni ve açılışta başlatmanın doğru çalışması için önerilir):

```bash
./build-app.sh release
open build/SwapApp.app
```

### Kalıcı imzalama

Ad-hoc imza her derlemede değiştiği için verdiğin Accessibility izni geçersiz olur.
Tek seferlik sabit bir geliştirme kimliği oluşturursan bu sorun ortadan kalkar:

```bash
./setup-signing.sh      # "SwapApp Dev" kod imzalama kimliği oluşturur
./build-app.sh release  # artık bu sabit kimlikle imzalanır
```

> **Accessibility izni gerekli.** Radyal switcher (⌘ + Tab) ve pencere döngüsü
> tuşları global yakalayabilmek için bu izne ihtiyaç duyar.
> **Sistem Ayarları → Gizlilik ve Güvenlik → Erişilebilirlik** altından SwapApp'e izin ver.

---

## Kullanım

1. Menü çubuğundaki SwapApp ikonundan **Settings…**'i aç.
2. **Radial** sekmesinden tetik tuşunu, düzeni (Arc/Ring/Peacock/Grid), konumu ve açma kısayolunu ayarla.
3. **Shortcuts** sekmesinde **Add App** ile uygulamalara özel kısayollar ata.
4. **General** ve **Profiles** sekmelerinden palet kısayolunu, açılışta başlatmayı ve profilleri yönet.

---

## Mimari

| Katman | Dosya |
|--------|-------|
| Giriş / yaşam döngüsü | `SwapAppApp.swift`, `AppDelegate.swift` |
| Radyal switcher | `Radial/RadialMenuController.swift`, `RadialMenuView.swift`, `RadialMenuModel.swift` |
| Alışkanlık öğrenme | `Radial/UsageTracker.swift` |
| Global hotkey (Carbon) | `Core/HotKeyManager.swift` |
| Uygulama aktivasyon / toggle | `Core/AppActivator.swift` |
| Pencere döngüsü (AX) | `Core/WindowCycler.swift`, `Core/AccessibilityPermission.swift` |
| Açılışta başlat | `Core/LoginItemManager.swift` |
| Veri & kalıcılık | `Models/`, `Store/ProfileStore.swift` |
| Menü çubuğu | `MenuBar/StatusItemController.swift` |
| Arama paleti | `Palette/` |
| Ayarlar UI | `Settings/` |

Değişiklik geçmişi için [changelog.md](changelog.md).

---

## Lisans

MIT
