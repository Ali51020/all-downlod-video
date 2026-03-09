# All Video Downloader 🎬

Modern, güzel tasarımlı Android video indirici uygulaması.

## Özellikler

- 🌐 **Dahili Tarayıcı** - Google ve tüm sitelerde gezinebilirsiniz
- 🎥 **Otomatik Video Tespiti** - Sayfadaki videolar otomatik algılanır
- 📥 **Kalite Seçimi** - 1080p, 720p, 480p, 360p kalite seçenekleri
- 📁 **İndirilenler Galerisi** - Tüm indirilen videolar liste halinde
- ⏸️ **Duraklat / Devam Et** - İndirme yönetimi
- 📤 **Paylaş / Aç** - Tamamlanan videoları paylaşın
- 🌙 **Karanlık Tema** - Tam karanlık, modern UI

## Kurulum

### Gereksinimler
- Flutter 3.19.0 veya üzeri
- Android Studio veya VS Code
- Android SDK 21+

### Adımlar

```bash
# 1. Bağımlılıkları yükleyin
flutter pub get

# 2. Debug APK oluşturun
flutter build apk --debug

# 3. Release APK oluşturun (imzalanmamış)
flutter build apk --release

# 4. Cihaza yükleyin
flutter install
```

### APK konumu
```
build/app/outputs/flutter-apk/app-release.apk
```

## Proje Yapısı

```
lib/
├── main.dart                    # Giriş noktası
├── models/
│   └── video_download.dart      # Veri modelleri
├── screens/
│   ├── home_screen.dart         # Ana ekran (tab navigasyon)
│   ├── browser_screen.dart      # WebView tarayıcı
│   └── downloads_screen.dart    # İndirilenler galerisi
├── services/
│   ├── download_service.dart    # İndirme yönetimi
│   └── video_detector_service.dart  # Video URL tespiti
├── widgets/
│   ├── quality_picker_dialog.dart   # Kalite seçici
│   └── video_detected_banner.dart   # Video bulundu bildirimi
└── utils/
    └── constants.dart           # Renkler, stringler, config
```

## Desteklenen Siteler

| Site | Durum |
|------|-------|
| Genel MP4/WebM/MKV URL | ✅ |
| HLS/M3U8 akışları | ✅ |
| Sayfadaki `<video>` elementleri | ✅ |
| Script içindeki video URL'leri | ✅ |
| Dinamik yüklenen videolar | ✅ |

> **Not:** YouTube, Facebook, Instagram gibi platformlar özel koruma mekanizmaları kullandığından direkt indirilmesi için ek kütüphane gerekebilir (örn: `youtube_explode_dart`).

## Teknik Notlar

- Video tespiti JavaScript injection ile yapılır
- `flutter_downloader` arka planda indirme yönetir
- İndirmeler `/storage/emulated/0/Download/VideoDownloader/` konumuna kaydedilir
- Android 13+ için `READ_MEDIA_VIDEO` izni gerekebilir

## Lisans
MIT License
