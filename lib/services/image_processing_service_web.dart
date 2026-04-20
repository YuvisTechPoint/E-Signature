import 'dart:typed_data';
import 'package:image/image.dart' as img;
import 'package:universal_html/html.dart' as html;

enum ImageFilter {
  none,
  grayscale,
  blackAndWhite,
}

class ImageProcessingService {
  static Future<String> applyFilter(String imagePath, ImageFilter filter) async {
    // For web, we'll work with base64 data URLs
    final bytes = await _getBytesFromPath(imagePath);
    img.Image? image = img.decodeImage(bytes);

    if (image == null) return imagePath;

    switch (filter) {
      case ImageFilter.grayscale:
        image = img.grayscale(image);
        break;
      case ImageFilter.blackAndWhite:
        image = img.grayscale(image);
        // Adjust contrast for black and white effect
        image = img.contrast(image, contrast: 150);
        break;
      case ImageFilter.none:
        break;
    }

    // Return processed image as data URL
    final processedBytes = img.encodeJpg(image, quality: 95);
    final base64 = html.window.btoa(String.fromCharCodes(processedBytes));
    return 'data:image/jpeg;base64,$base64';
  }

  static Future<String> enhanceImage(String imagePath) async {
    final bytes = await _getBytesFromPath(imagePath);
    img.Image? image = img.decodeImage(bytes);

    if (image == null) return imagePath;

    // Auto-enhance: adjust contrast
    image = img.contrast(image, contrast: 120);

    // Return enhanced image as data URL
    final processedBytes = img.encodeJpg(image, quality: 95);
    final base64 = html.window.btoa(String.fromCharCodes(processedBytes));
    return 'data:image/jpeg;base64,$base64';
  }

  static Future<String> rotateImage(String imagePath, int angle) async {
    final bytes = await _getBytesFromPath(imagePath);
    img.Image? image = img.decodeImage(bytes);

    if (image == null) return imagePath;

    image = img.copyRotate(image, angle: angle);

    // Return rotated image as data URL
    final processedBytes = img.encodeJpg(image, quality: 95);
    final base64 = html.window.btoa(String.fromCharCodes(processedBytes));
    return 'data:image/jpeg;base64,$base64';
  }

  static Future<Uint8List> _getBytesFromPath(String path) async {
    if (path.startsWith('data:')) {
      // Handle data URL
      final base64 = path.split(',')[1];
      final bytes = html.window.atob(base64).codeUnits;
      return Uint8List.fromList(bytes);
    } else {
      // Handle file path (for web, this would be a blob URL)
      // This is a simplified implementation
      throw UnimplementedError('File path handling not implemented for web');
    }
  }
}
