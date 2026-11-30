# Uykugeç

Ultra hafif bir macOS menü çubuğu **keep-awake** uygulaması. Saf Swift + AppKit + IOKit; sıfır harici bağımlılık, SwiftUI yok, arka plan polling timer'ı yok.

## Özellikler

- Menü çubuğunda `cup.and.saucer` / `cup.and.saucer.fill` SF Symbol'ü (template image).
- **Süresiz Açık Tut**, **15 Dakika**, **30 Dakika**, **1 Saat**, **2 Saat** ve **Kapat**.
- Süreli modlarda tek bir one-shot `DispatchWorkItem`; kalan dakika yalnızca menü açıldığında (`menuWillOpen`) hedef bitiş zamanından hesaplanır.
- `IOPMAssertionCreateWithName(kIOPMAssertionTypePreventUserIdleDisplaySleep)` ile ekran uykusunu engeller; çıkışta assertion her zaman serbest bırakılır.
- **Girişte Başlat**: `SMAppService.mainApp` ile aç/kapat (onay işaretli satır).
- `LSUIElement = true` — Dock'ta görünmez.

## Gereksinimler

- macOS 13 (Ventura) veya üzeri, Apple Silicon (arm64)

## Kurulum

### Homebrew

```sh
brew install --cask skyeso/tap/uykugec
```

### Elle

`v1.0.0` sürümündeki `Uykugec-1.0.0.zip` dosyasını indirip `Uykugeç.app`'i `/Applications` içine taşıyın.

## Kaynaktan derleme

```sh
swift build -c release
./build.sh          # /Applications/Uykugeç.app paketini oluşturur ve imzalar
open /Applications/Uykugeç.app
```

## Yapı

| Dosya | Açıklama |
| --- | --- |
| `Sources/Uykugec/main.swift` | `NSApplication` başlatma, `.accessory` activation policy |
| `Sources/Uykugec/AppDelegate.swift` | `NSStatusItem` + `NSMenu`, mod yönetimi, `menuWillOpen` |
| `Sources/Uykugec/SleepBlocker.swift` | IOKit power assertion sarmalayıcı |
| `Resources/AppIcon.icns` | Uygulama ikonu |
| `Info.plist` | Bundle tanımı (`com.skyeso.uykugec`, `LSUIElement`) |
| `build.sh` | Release derleme + bundle + codesign |

## Lisans

MIT
