# SwapApp

Dory benzeri, hafif bir macOS app switcher. Menü çubuğunda yaşar (Dock'ta görünmez),
her uygulamaya global bir kısayol atamanı ve Spotlight tarzı bir arama paletiyle hızlıca
uygulamalar arasında geçiş yapmanı sağlar.

## Özellikler

- **Uygulama başına global hotkey** — `⌥S` → Safari gibi. Bas, öne gelsin; kapalıysa açılsın.
- **Toggle** — aynı kısayola tekrar basınca uygulamayı gizle.
- **Pencere döngüsü** — aynı uygulamanın pencereleri arasında geçiş (Accessibility izni gerekir).
- **Arama paleti** — tek kısayolla açılan, fuzzy aramalı uygulama seçici.
- **Profiller** — birden çok kısayol seti; JSON içe/dışa aktarma.
- **Açılışta başlat** — `SMAppService` ile login item.

## Gereksinimler

- macOS 13.0 (Ventura) veya üzeri
- Swift 5.9+ toolchain (Xcode veya Command Line Tools)

## Derleme ve Çalıştırma

Geliştirme için hızlı çalıştırma (bare executable):

```bash
swift run
```

Tam `.app` paketi (Accessibility izni ve açılışta başlat'ın doğru çalışması için önerilir):

```bash
./build-app.sh release
open build/SwapApp.app
```

> **Not:** Pencere döngüsü ve bazı pencere yönetimi işlemleri **Accessibility** izni
> gerektirir. İlk kullanımda Sistem Ayarları → Gizlilik ve Güvenlik → Erişilebilirlik
> altından SwapApp'e izin ver. Geliştirme sırasında her yeniden derlemede izin
> sıfırlanabilir; `build-app.sh` ad-hoc imzalama yaparak bunu azaltır.

## Kullanım

1. Menü çubuğundaki SwapApp ikonundan **Settings…**'i aç.
2. **Shortcuts** sekmesinde **Add App** ile uygulama ekle, satırdaki **Record Shortcut**'a
   tıklayıp kısayolu bas.
3. **General** sekmesinden arama paleti kısayolunu ve açılışta başlatmayı ayarla.
4. **Profiles** sekmesinden farklı kısayol setleri oluştur, içe/dışa aktar.

## Mimari

| Katman | Dosya |
|--------|-------|
| Giriş / yaşam döngüsü | `SwapAppApp.swift`, `AppDelegate.swift` |
| Global hotkey (Carbon) | `Core/HotKeyManager.swift` |
| Uygulama aktivasyon/toggle | `Core/AppActivator.swift` |
| Pencere döngüsü (AX) | `Core/WindowCycler.swift`, `Core/AccessibilityPermission.swift` |
| Açılışta başlat | `Core/LoginItemManager.swift` |
| Veri & kalıcılık | `Models/`, `Store/ProfileStore.swift` |
| Menü çubuğu | `MenuBar/StatusItemController.swift` |
| Arama paleti | `Palette/` |
| Ayarlar UI | `Settings/` |

Değişiklik geçmişi için [changelog.md](changelog.md).
