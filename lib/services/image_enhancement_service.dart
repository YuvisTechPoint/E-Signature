import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:image/image.dart' as img;

class ImageEnhancementService {
  static Future<Uint8List> enhanceImage(Uint8List imageBytes) async {
    try {
      // Decode the image
      final image = img.decodeImage(imageBytes);
      if (image == null) return imageBytes;

      // Apply enhancements
      img.Image enhancedImage = image;

      // 1. Adjust brightness and contrast
      enhancedImage = img.adjustColor(
        enhancedImage,
        brightness: 0.1,
        contrast: 1.2,
      );

      // 2. Adjust saturation
      enhancedImage = img.adjustColor(
        enhancedImage,
        saturation: 1.3,
      );

      // 3. Apply noise reduction (simple blur)
      enhancedImage = img.gaussianBlur(enhancedImage, radius: 1);

      // Encode back to bytes
      return Uint8List.fromList(img.encodeJpg(enhancedImage, quality: 95));
    } catch (e) {
      print('Error enhancing image: $e');
      return imageBytes; // Return original if enhancement fails
    }
  }

  static Future<Uint8List> applyFilter(Uint8List imageBytes, String filterType) async {
    try {
      final image = img.decodeImage(imageBytes);
      if (image == null) return imageBytes;

      img.Image filteredImage = image;

      switch (filterType.toLowerCase()) {
        case 'grayscale':
          filteredImage = img.grayscale(image);
          break;
        case 'black & white':
          filteredImage = img.grayscale(image);
          filteredImage = img.adjustColor(
            filteredImage,
            brightness: 0.5,
          );
          break;
        case 'enhanced':
          filteredImage = img.adjustColor(
            image,
            brightness: 0.15,
            contrast: 1.3,
            saturation: 1.2,
          );
          break;
        case 'original':
        default:
          // No changes
          break;
      }

      return Uint8List.fromList(img.encodeJpg(filteredImage, quality: 95));
    } catch (e) {
      print('Error applying filter: $e');
      return imageBytes;
    }
  }

  static Future<Uint8List> adjustQuality(Uint8List imageBytes, int quality) async {
    try {
      final image = img.decodeImage(imageBytes);
      if (image == null) return imageBytes;

      // Re-encode with specified quality
      return Uint8List.fromList(img.encodeJpg(image, quality: quality));
    } catch (e) {
      print('Error adjusting quality: $e');
      return imageBytes;
    }
  }
}
