import 'dart:io';
import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';

enum ImageFilter {
  none,
  grayscale,
  blackAndWhite,
}

class ImageProcessingService {
  static Future<String> applyFilter(String imagePath, ImageFilter filter) async {
    final imageFile = File(imagePath);
    final bytes = await imageFile.readAsBytes();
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

    // Save processed image
    final tempDir = await getTemporaryDirectory();
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final newPath = '${tempDir.path}/processed_$timestamp.jpg';
    final newFile = File(newPath);
    await newFile.writeAsBytes(img.encodeJpg(image, quality: 95));

    return newPath;
  }

  static Future<String> enhanceImage(String imagePath) async {
    final imageFile = File(imagePath);
    final bytes = await imageFile.readAsBytes();
    img.Image? image = img.decodeImage(bytes);

    if (image == null) return imagePath;

    // Auto-enhance: adjust contrast
    image = img.contrast(image, contrast: 120);

    // Save enhanced image
    final tempDir = await getTemporaryDirectory();
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final newPath = '${tempDir.path}/enhanced_$timestamp.jpg';
    final newFile = File(newPath);
    await newFile.writeAsBytes(img.encodeJpg(image, quality: 95));

    return newPath;
  }

  static Future<String> rotateImage(String imagePath, int angle) async {
    final imageFile = File(imagePath);
    final bytes = await imageFile.readAsBytes();
    img.Image? image = img.decodeImage(bytes);

    if (image == null) return imagePath;

    image = img.copyRotate(image, angle: angle);

    final tempDir = await getTemporaryDirectory();
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final newPath = '${tempDir.path}/rotated_$timestamp.jpg';
    final newFile = File(newPath);
    await newFile.writeAsBytes(img.encodeJpg(image, quality: 95));

    return newPath;
  }
}
