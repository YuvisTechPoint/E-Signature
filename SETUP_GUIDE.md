# PDF Scanner App - Setup Guide

## Quick Start Guide (हिंदी में भी)

### Step 1: Install Dependencies

Open terminal in the project folder and run:

```bash
flutter pub get
```

यह सभी required packages install करेगा।

### Step 2: Check Android Configuration

Verify these files have been updated:

✅ **android/app/build.gradle.kts**
- minSdk = 21
- multiDexEnabled = true

✅ **android/app/src/main/AndroidManifest.xml**
- Camera permission added
- Storage permissions added
- AdMob App ID added

### Step 3: Connect Android Device or Emulator

```bash
# Check connected devices
flutter devices

# If no device, start Android emulator
```

### Step 4: Run the App

```bash
# Debug mode
flutter run

# Release mode (optimized)
flutter run --release
```

### Step 5: Build APK

```bash
# Build APK file
flutter build apk --release

# APK location:
# build/app/outputs/flutter-apk/app-release.apk
```

---

## Important Notes बहुत महत्वपूर्ण

### 📱 Storage Location

PDF files save होंगे यहाँ:
```
/storage/emulated/0/Documents/PDFScanner/
```

Images save होंगे यहाँ:
```
/storage/emulated/0/Documents/PDFScanner/Images/
```

### 🔐 Permissions

App पहली बार खुलने पर ये permissions मांगेगी:
- **Camera** - Documents scan करने के लिए
- **Storage** - Files save करने के लिए
- **Media Images** - Gallery से photos import करने के लिए

सभी permissions को **Allow** करें।

### 📢 AdMob Configuration (Optional)

Currently, app में **test AdMob IDs** use हो रहे हैं।

**Production के लिए:**

1. Google AdMob account बनाएं: https://admob.google.com
2. New app register करें
3. Banner और Interstitial ad units बनाएं
4. अपने IDs से replace करें:

**File:** `lib/services/admob_service.dart`
```dart
// Replace test IDs with your own
static String get bannerAdUnitId {
  return 'ca-app-pub-XXXXX/XXXXX'; // Your Banner ID
}

static String get interstitialAdUnitId {
  return 'ca-app-pub-XXXXX/XXXXX'; // Your Interstitial ID
}
```

**File:** `android/app/src/main/AndroidManifest.xml`
```xml
<meta-data
    android:name="com.google.android.gms.ads.APPLICATION_ID"
    android:value="ca-app-pub-XXXXX~XXXXX"/> <!-- Your App ID -->
```

---

## Features Usage गाइड

### 1. कैमरा से स्कैन करें
- Home screen पर नीला + button दबाएं
- Photo लें
- Filter apply करें (Grayscale, B&W)
- Crop/Rotate करें
- "Add More" या "Done" चुनें

### 2. गैलरी से इम्पोर्ट करें
- हरा + button दबाएं
- Single या Multiple images चुनें

### 3. PDF बनाएं
- सभी pages scan करने के बाद
- Document name दें
- "Save as PDF" दबाएं
- File Documents folder में save हो जाएगी

### 4. OCR (Text निकालें)
- Scanned document खोलें
- "OCR" button दबाएं
- Text automatically extract होगा
- Text edit, copy या clear कर सकते हैं

### 5. Signature जोड़ें
- Document खोलें
- "Sign" button दबाएं
- Screen पर signature draw करें
- ✓ button दबाकर save करें

---

## Troubleshooting समस्या समाधान

### ❌ Problem: "Camera permission denied"
**Solution:** 
- Settings > Apps > PDF Scanner > Permissions
- Camera को Allow करें

### ❌ Problem: "PDF not saving"
**Solution:**
- Storage permission check करें
- Phone में space है या नहीं देखें
- File manager में Documents folder बनाएं

### ❌ Problem: "Text not extracting (OCR)"
**Solution:**
- अच्छी lighting में photo लें
- Text clear और readable हो
- Auto-enhance filter try करें

### ❌ Problem: "App crash on startup"
**Solution:**
```bash
# Clean and rebuild
flutter clean
flutter pub get
flutter run
```

---

## Testing Checklist टेस्टिंग

Before release, test करें:

- [ ] Camera से photo ले सकते हैं
- [ ] Gallery से image import हो रहा है
- [ ] Multiple pages add हो रहे हैं
- [ ] Filters काम कर रहे हैं
- [ ] PDF save हो रहा है Documents folder में
- [ ] OCR text extract कर रहा है
- [ ] Signature add हो रहा है
- [ ] Document delete हो रहा है
- [ ] Document rename हो रहा है
- [ ] Ads दिख रहे हैं (banner + interstitial)

---

## Build Commands

### Debug Build
```bash
flutter build apk --debug
```

### Release Build (signed)
```bash
flutter build apk --release
```

### App Bundle (for Play Store)
```bash
flutter build appbundle --release
```

---

## File Structure

```
pdf_scanner_app/
├── android/                  # Android configuration
├── lib/
│   ├── main.dart            # Entry point
│   ├── models/              # Data models
│   ├── providers/           # State management
│   ├── screens/             # All UI screens
│   └── services/            # Business logic
├── pubspec.yaml             # Dependencies
└── README.md                # Documentation
```

---

## Dependencies Used

```yaml
camera: ^0.10.5+5              # Camera functionality
image_picker: ^1.0.4           # Gallery import
image: ^4.1.3                  # Image processing
pdf: ^3.10.7                   # PDF generation
printing: ^5.11.1              # PDF utilities
edge_detection: ^1.1.1         # Auto-crop (optional)
opencv_dart: ^1.0.4            # Advanced processing (optional)
google_mlkit_text_recognition: ^0.11.0  # OCR
path_provider: ^2.1.1          # File paths
permission_handler: ^11.0.1    # Permissions
signature: ^5.4.1              # Digital signature
provider: ^6.1.1               # State management
google_mobile_ads: ^4.0.0      # AdMob ads
flutter_speed_dial: ^7.0.0     # FAB (optional)
image_cropper: ^5.0.1          # Cropping
```

---

## Support

For help:
1. Check README.md
2. Check this SETUP_GUIDE.md
3. Search error message online
4. Check Flutter documentation: https://flutter.dev

---

**🎉 App ready hai! Happy Scanning! 📱📄**
