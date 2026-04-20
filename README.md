# PDF Scanner App

A complete offline PDF scanner app for Android built with Flutter.

## Features

✅ **Camera Capture & Gallery Import**
- Capture documents using device camera
- Import images from gallery (single or multiple)

✅ **Image Processing**
- Auto-crop and edge detection
- Enhancement filters (Grayscale, Black & White)
- Rotate and crop images
- Auto-enhance functionality

✅ **Multi-page Scanning**
- Scan multiple pages in one session
- Preview all pages before saving
- Reorder and delete pages

✅ **Save Options**
- Save as PDF (stored in Documents/PDFScanner/)
- Save as JPG images (stored in Documents/PDFScanner/Images/)
- All files saved directly to phone storage

✅ **OCR (Optical Character Recognition)**
- Extract text from scanned images
- Edit extracted text
- Copy text to clipboard
- Erase and modify text

✅ **Digital Signature**
- Add handwritten signatures to documents
- Place signature on any page
- Signature automatically positioned

✅ **Document Management**
- View all scanned documents
- Rename documents
- Delete documents
- View document details

✅ **AdMob Integration**
- Banner ads on home screen
- Interstitial ads after saving documents

## Technical Stack

- **Framework**: Flutter 3.9.0+
- **State Management**: Provider
- **Image Processing**: image, opencv_dart
- **PDF Generation**: pdf, printing
- **OCR**: google_mlkit_text_recognition
- **Ads**: google_mobile_ads
- **Storage**: path_provider, permission_handler

## Important Notes

🔒 **Completely Offline**
- No login required
- No cloud storage
- No server needed
- All data stored locally

📱 **Android Only**
- Minimum SDK: 21 (Android 5.0)
- Target SDK: Latest

📁 **Storage**
- PDFs saved to: `/storage/emulated/0/Documents/PDFScanner/`
- Images saved to: `/storage/emulated/0/Documents/PDFScanner/Images/`

## Setup Instructions

1. **Install Flutter**
   ```bash
   # Verify Flutter installation
   flutter doctor
   ```

2. **Install Dependencies**
   ```bash
   cd pdf_scanner_app
   flutter pub get
   ```

3. **Configure AdMob (Optional)**
   - Replace test AdMob IDs in `lib/services/admob_service.dart` with your own
   - Update AdMob App ID in `android/app/src/main/AndroidManifest.xml`

4. **Build & Run**
   ```bash
   # Run in debug mode
   flutter run
   
   # Build APK
   flutter build apk --release
   
   # Build App Bundle
   flutter build appbundle --release
   ```

## Permissions Required

The app requests the following permissions:
- **Camera**: For capturing documents
- **Storage**: For reading/writing files
- **Media Images**: For Android 13+ gallery access

All permissions are handled at runtime.

## Project Structure

```
lib/
├── main.dart                 # App entry point
├── models/
│   └── scanned_document.dart # Document data model
├── providers/
│   └── document_provider.dart # State management
├── screens/
│   ├── home_screen.dart
│   ├── camera_screen.dart
│   ├── image_preview_screen.dart
│   ├── scan_complete_screen.dart
│   ├── gallery_import_screen.dart
│   ├── document_list_screen.dart
│   ├── document_detail_screen.dart
│   ├── ocr_screen.dart
│   └── signature_screen.dart
└── services/
    ├── admob_service.dart
    ├── image_processing_service.dart
    ├── ocr_service.dart
    ├── pdf_service.dart
    └── permission_service.dart
```

## Features in Detail

### 1. Camera Capture
- Real-time camera preview
- Capture button with visual feedback
- Automatic image quality optimization
- Page counter display

### 2. Image Enhancement
- **Original**: No filter applied
- **Grayscale**: Convert to black and white tones
- **B&W**: High contrast black and white
- **Auto-enhance**: Automatic brightness and contrast adjustment

### 3. OCR Text Recognition
- Powered by Google ML Kit
- Multi-page text extraction
- Editable text output
- Copy all or selected text
- Re-scan capability

### 4. Digital Signature
- Draw signature with touch
- Transparent background
- Automatic placement (bottom right)
- Clear and redo functionality

### 5. Document Management
- List view with thumbnails
- Sort by date (newest first)
- Quick access to document options
- Delete with confirmation
- Rename documents

## Known Limitations

- Android only (iOS not supported)
- Edge detection works best with good lighting
- OCR accuracy depends on image quality
- Signature is placed at fixed position (bottom right)

## Future Enhancements

- Cloud backup integration (optional)
- Multiple signature positions
- PDF password protection
- Document sharing via email/WhatsApp
- Advanced cropping with perspective correction
- QR code scanning

## Troubleshooting

**Issue**: Camera not working
- Ensure camera permissions are granted
- Check if device has a camera

**Issue**: PDF not saving
- Check storage permissions
- Ensure sufficient storage space
- Verify Documents folder access

**Issue**: OCR not detecting text
- Ensure good image quality
- Check lighting conditions
- Try auto-enhance filter

## License

This project is for educational purposes. Please ensure you have proper licenses for all dependencies before commercial use.

## Support

For issues and feature requests, please create an issue in the repository.

---

**Made with ❤️ using Flutter**
# E-Signature
