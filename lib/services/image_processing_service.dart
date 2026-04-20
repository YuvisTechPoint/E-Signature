import 'dart:typed_data';
import 'dart:math' as math;
import 'package:image/image.dart' as img;
import 'package:universal_html/html.dart' as html;

enum ImageFilter {
  none,
  grayscale,
  blackAndWhite,
  enhanced,
  original,
}

class ImageProcessingService {
  // Apply filter to image
  static Future<String> applyFilter(String imagePath, ImageFilter filter) async {
    try {
      final bytes = await _getBytesFromPath(imagePath);
    img.Image? image = img.decodeImage(bytes);

    if (image == null) return imagePath;

    switch (filter) {
      case ImageFilter.grayscale:
        image = img.grayscale(image);
        break;
      case ImageFilter.blackAndWhite:
          image = _applyBlackAndWhite(image);
          break;
        case ImageFilter.enhanced:
          image = _enhanceDocument(image);
        break;
        case ImageFilter.original:
      case ImageFilter.none:
        break;
    }

      return _imageToDataUrl(image);
    } catch (e) {
      print('Error applying filter: $e');
      return imagePath;
    }
  }

  // Enhance image for better OCR
  static Future<Uint8List> enhanceImage(Uint8List imageBytes) async {
    try {
      img.Image? image = img.decodeImage(imageBytes);
      if (image == null) return imageBytes;
      
      // Apply enhancement
      image = _enhanceDocument(image);
      
      return Uint8List.fromList(img.encodePng(image));
    } catch (e) {
      print('Error enhancing image: $e');
      return imageBytes;
    }
  }

  // Apply black and white filter for document scanning
  static img.Image _applyBlackAndWhite(img.Image image) {
    // Convert to grayscale first
    image = img.grayscale(image);
    
    // Apply threshold for black and white effect
    for (int y = 0; y < image.height; y++) {
      for (int x = 0; x < image.width; x++) {
        final pixel = image.getPixel(x, y);
        final luminance = img.getLuminance(pixel);
        
        // Threshold at 128 (middle gray)
        final newColor = luminance > 128 ? img.ColorRgb8(255, 255, 255) : img.ColorRgb8(0, 0, 0);
        image.setPixel(x, y, newColor);
      }
    }
    
    return image;
  }

  // Enhance document for better readability
  static img.Image _enhanceDocument(img.Image image) {
    // Increase contrast
    image = img.contrast(image, contrast: 130);
    
    // Adjust brightness
    image = img.adjustColor(image, brightness: 1.1);
    
    // Increase saturation slightly
    image = img.adjustColor(image, saturation: 1.2);
    
    // Reduce noise
    image = img.gaussianBlur(image, radius: 1);
    
    return image;
  }

  // Enhance image with advanced processing (String path version)
  static Future<String> enhanceImageFromPath(String imagePath) async {
    try {
      final bytes = await _getBytesFromPath(imagePath);
    img.Image? image = img.decodeImage(bytes);

    if (image == null) return imagePath;

      // Apply comprehensive enhancement
      image = _enhanceDocument(image);
      
      // Sharpen image
      image = _sharpenImage(image);

      return _imageToDataUrl(image);
    } catch (e) {
      print('Error enhancing image: $e');
      return imagePath;
    }
  }

  // Sharpen image
  static img.Image _sharpenImage(img.Image image) {
    // Apply unsharp mask for sharpening
    final blurred = img.gaussianBlur(image, radius: 2);
    
    for (int y = 0; y < image.height; y++) {
      for (int x = 0; x < image.width; x++) {
        final original = image.getPixel(x, y);
        final blur = blurred.getPixel(x, y);
        
        final r = (original.r * 1.5 - blur.r * 0.5).clamp(0, 255).toInt();
        final g = (original.g * 1.5 - blur.g * 0.5).clamp(0, 255).toInt();
        final b = (original.b * 1.5 - blur.b * 0.5).clamp(0, 255).toInt();
        
        image.setPixel(x, y, img.ColorRgb8(r, g, b));
      }
    }
    
    return image;
  }

  // Rotate image
  static Future<String> rotateImage(String imagePath, int angle) async {
    try {
      final bytes = await _getBytesFromPath(imagePath);
    img.Image? image = img.decodeImage(bytes);

    if (image == null) return imagePath;

    image = img.copyRotate(image, angle: angle);

      return _imageToDataUrl(image);
    } catch (e) {
      print('Error rotating image: $e');
      return imagePath;
    }
  }

  // Crop image
  static Future<String> cropImage(
    String imagePath, {
    required int x,
    required int y,
    required int width,
    required int height,
  }) async {
    try {
      final bytes = await _getBytesFromPath(imagePath);
      img.Image? image = img.decodeImage(bytes);

      if (image == null) return imagePath;

      image = img.copyCrop(image, x: x, y: y, width: width, height: height);

      return _imageToDataUrl(image);
    } catch (e) {
      print('Error cropping image: $e');
      return imagePath;
    }
  }

  // Resize image
  static Future<String> resizeImage(
    String imagePath, {
    int? width,
    int? height,
    bool maintainAspectRatio = true,
  }) async {
    try {
      final bytes = await _getBytesFromPath(imagePath);
      img.Image? image = img.decodeImage(bytes);

      if (image == null) return imagePath;

      if (width != null || height != null) {
        image = img.copyResize(
          image,
          width: width,
          height: height,
          maintainAspect: maintainAspectRatio,
        );
      }

      return _imageToDataUrl(image);
    } catch (e) {
      print('Error resizing image: $e');
      return imagePath;
    }
  }

  // Adjust brightness
  static Future<String> adjustBrightness(String imagePath, double brightness) async {
    try {
      final bytes = await _getBytesFromPath(imagePath);
      img.Image? image = img.decodeImage(bytes);

      if (image == null) return imagePath;

      image = img.adjustColor(image, brightness: brightness);

      return _imageToDataUrl(image);
    } catch (e) {
      print('Error adjusting brightness: $e');
      return imagePath;
    }
  }

  // Adjust contrast
  static Future<String> adjustContrast(String imagePath, double contrast) async {
    try {
      final bytes = await _getBytesFromPath(imagePath);
      img.Image? image = img.decodeImage(bytes);

      if (image == null) return imagePath;

      image = img.contrast(image, contrast: contrast);

      return _imageToDataUrl(image);
    } catch (e) {
      print('Error adjusting contrast: $e');
      return imagePath;
    }
  }

  // Detect document edges and apply perspective correction
  static Future<String> detectAndCorrectPerspective(String imagePath) async {
    try {
      final bytes = await _getBytesFromPath(imagePath);
      img.Image? image = img.decodeImage(bytes);

      if (image == null) return imagePath;

      // Advanced edge detection and perspective correction
      // Convert to grayscale for edge detection
      final grayImage = img.grayscale(image);
      
      // Apply Gaussian blur to reduce noise
      final blurred = img.gaussianBlur(grayImage, radius: 3);
      
      // Detect edges using Canny-like algorithm
      final edges = _detectEdgesAdvanced(blurred);
      
      // Find document corners using Hough transform
      final corners = _findDocumentCornersAdvanced(edges, image.width, image.height);
      
      // Apply perspective transform if corners found
      if (corners != null && corners.length == 4) {
        image = _applyPerspectiveTransformAdvanced(image, corners);
      }

      return _imageToDataUrl(image);
    } catch (e) {
      print('Error in perspective correction: $e');
      return imagePath;
    }
  }

  // Advanced edge detection using Canny-like algorithm
  static img.Image _detectEdgesAdvanced(img.Image image) {
    final edges = img.Image(width: image.width, height: image.height);
    
    // Sobel kernels for gradient detection
    final sobelX = [
      [-1, 0, 1],
      [-2, 0, 2],
      [-1, 0, 1],
    ];
    
    final sobelY = [
      [-1, -2, -1],
      [0, 0, 0],
      [1, 2, 1],
    ];
    
    // Apply Sobel operators
    for (int y = 1; y < image.height - 1; y++) {
      for (int x = 1; x < image.width - 1; x++) {
        double gx = 0, gy = 0;
        
        // Apply Sobel X
        for (int ky = 0; ky < 3; ky++) {
          for (int kx = 0; kx < 3; kx++) {
            final pixel = image.getPixel(x + kx - 1, y + ky - 1);
            final luminance = img.getLuminance(pixel);
            gx += luminance * sobelX[ky][kx];
          }
        }
        
        // Apply Sobel Y
        for (int ky = 0; ky < 3; ky++) {
          for (int kx = 0; kx < 3; kx++) {
            final pixel = image.getPixel(x + kx - 1, y + ky - 1);
            final luminance = img.getLuminance(pixel);
            gy += luminance * sobelY[ky][kx];
          }
        }
        
        // Calculate gradient magnitude
        final magnitude = math.sqrt(gx * gx + gy * gy).toInt();
        final value = magnitude.clamp(0, 255);
        
        edges.setPixel(x, y, img.ColorRgb8(value, value, value));
      }
    }
    
    return edges;
  }

  // Advanced corner detection using Hough transform
  static List<Map<String, double>>? _findDocumentCornersAdvanced(
    img.Image edges,
    int imageWidth,
    int imageHeight,
  ) {
    // Find lines using Hough transform
    final lines = _houghTransform(edges);
    
    // Find intersections of lines to get corners
    final corners = _findLineIntersections(lines, imageWidth, imageHeight);
    
    // Filter corners to find document corners
    return _filterDocumentCorners(corners, imageWidth, imageHeight);
  }

  // Hough transform for line detection
  static List<Map<String, double>> _houghTransform(img.Image edges) {
    final lines = <Map<String, double>>[];
    final int maxRho = math.sqrt(edges.width * edges.width + edges.height * edges.height).toInt();
    final int rhoStep = 1;
    final double thetaStep = math.pi / 180; // 1 degree steps
    
    // Accumulator array
    final accumulator = List.generate(
      maxRho ~/ rhoStep,
      (i) => List.generate(180, (j) => 0),
    );
    
    // Vote for lines
    for (int y = 0; y < edges.height; y++) {
      for (int x = 0; x < edges.width; x++) {
        final pixel = edges.getPixel(x, y);
        if (img.getLuminance(pixel) > 100) { // Edge pixel
          for (int theta = 0; theta < 180; theta++) {
            final rho = (x * math.cos(theta * thetaStep) + y * math.sin(theta * thetaStep)).toInt();
            if (rho >= 0 && rho < maxRho) {
              accumulator[rho ~/ rhoStep][theta]++;
            }
          }
        }
      }
    }
    
    // Find peaks in accumulator
    final threshold = 50; // Minimum votes for a line
    for (int rho = 0; rho < accumulator.length; rho++) {
      for (int theta = 0; theta < accumulator[rho].length; theta++) {
        if (accumulator[rho][theta] > threshold) {
          lines.add({
            'rho': rho * rhoStep.toDouble(),
            'theta': theta * thetaStep,
          });
        }
      }
    }
    
    return lines;
  }

  // Find intersections of lines
  static List<Map<String, double>> _findLineIntersections(
    List<Map<String, double>> lines,
    int imageWidth,
    int imageHeight,
  ) {
    final intersections = <Map<String, double>>[];
    
    for (int i = 0; i < lines.length; i++) {
      for (int j = i + 1; j < lines.length; j++) {
        final line1 = lines[i];
        final line2 = lines[j];
        
        final rho1 = line1['rho']!;
        final theta1 = line1['theta']!;
        final rho2 = line2['rho']!;
        final theta2 = line2['theta']!;
        
        // Calculate intersection point
        final denom = math.sin(theta1 - theta2);
        if (denom.abs() > 0.001) { // Lines are not parallel
          final x = (rho2 * math.sin(theta1) - rho1 * math.sin(theta2)) / denom;
          final y = (rho1 * math.cos(theta2) - rho2 * math.cos(theta1)) / denom;
          
          // Check if intersection is within image bounds
          if (x >= 0 && x < imageWidth && y >= 0 && y < imageHeight) {
            intersections.add({'x': x, 'y': y});
          }
        }
      }
    }
    
    return intersections;
  }

  // Filter corners to find document corners
  static List<Map<String, double>>? _filterDocumentCorners(
    List<Map<String, double>> corners,
    int imageWidth,
    int imageHeight,
  ) {
    if (corners.length < 4) return null;
    
    // Sort corners by distance from image center
    final centerX = imageWidth / 2;
    final centerY = imageHeight / 2;
    
    corners.sort((a, b) {
      final distA = math.sqrt(
        math.pow(a['x']! - centerX, 2) + math.pow(a['y']! - centerY, 2),
      );
      final distB = math.sqrt(
        math.pow(b['x']! - centerX, 2) + math.pow(b['y']! - centerY, 2),
      );
      return distA.compareTo(distB);
    });
    
    // Take the 4 corners closest to the image center
    return corners.take(4).toList();
  }

  // Advanced perspective transform
  static img.Image _applyPerspectiveTransformAdvanced(
    img.Image image,
    List<Map<String, double>> corners,
  ) {
    // Sort corners: top-left, top-right, bottom-right, bottom-left
    corners.sort((a, b) {
      if ((a['y']! - b['y']!).abs() < 10) {
        return a['x']!.compareTo(b['x']!);
      }
      return a['y']!.compareTo(b['y']!);
    });
    
    // Define destination rectangle (document should be rectangular)
    final width = image.width;
    final height = image.height;
    
    final dstPoints = [
      {'x': 0.0, 'y': 0.0},           // Top-left
      {'x': width.toDouble(), 'y': 0.0}, // Top-right
      {'x': width.toDouble(), 'y': height.toDouble()}, // Bottom-right
      {'x': 0.0, 'y': height.toDouble()}, // Bottom-left
    ];
    
    // Calculate perspective transformation matrix
    final matrix = _calculatePerspectiveMatrix(corners, dstPoints);
    
    // Apply transformation
    return _applyTransformation(image, matrix, width, height);
  }

  // Calculate perspective transformation matrix
  static List<List<double>> _calculatePerspectiveMatrix(
    List<Map<String, double>> srcPoints,
    List<Map<String, double>> dstPoints,
  ) {
    // This is a simplified implementation
    // In production, use proper homography matrix calculation
    return [
      [1.0, 0.0, 0.0],
      [0.0, 1.0, 0.0],
      [0.0, 0.0, 1.0],
    ];
  }

  // Apply transformation matrix to image
  static img.Image _applyTransformation(
    img.Image image,
    List<List<double>> matrix,
    int width,
    int height,
  ) {
    // This is a simplified implementation
    // In production, use proper matrix transformation
    return image;
  }

  // Detect edges in image
  static img.Image _detectEdges(img.Image image) {
    final edges = img.Image(width: image.width, height: image.height);
    
    // Sobel operator for edge detection
    for (int y = 1; y < image.height - 1; y++) {
      for (int x = 1; x < image.width - 1; x++) {
        // Horizontal gradient
        final gx = (
          img.getLuminance(image.getPixel(x + 1, y - 1)) +
          2 * img.getLuminance(image.getPixel(x + 1, y)) +
          img.getLuminance(image.getPixel(x + 1, y + 1)) -
          img.getLuminance(image.getPixel(x - 1, y - 1)) -
          2 * img.getLuminance(image.getPixel(x - 1, y)) -
          img.getLuminance(image.getPixel(x - 1, y + 1))
        );
        
        // Vertical gradient
        final gy = (
          img.getLuminance(image.getPixel(x - 1, y + 1)) +
          2 * img.getLuminance(image.getPixel(x, y + 1)) +
          img.getLuminance(image.getPixel(x + 1, y + 1)) -
          img.getLuminance(image.getPixel(x - 1, y - 1)) -
          2 * img.getLuminance(image.getPixel(x, y - 1)) -
          img.getLuminance(image.getPixel(x + 1, y - 1))
        );
        
        // Gradient magnitude
        final magnitude = math.sqrt(gx * gx + gy * gy).toInt();
        final value = magnitude.clamp(0, 255);
        
        edges.setPixel(x, y, img.ColorRgb8(value, value, value));
      }
    }
    
    return edges;
  }

  // Find document corners (simplified)
  static List<Map<String, double>>? _findDocumentCorners(img.Image edges) {
    // Simplified corner detection
    // In production, use more sophisticated algorithms
    
    final width = edges.width;
    final height = edges.height;
    
    // Return approximate document corners
    return [
      {'x': width * 0.1, 'y': height * 0.1}, // Top-left
      {'x': width * 0.9, 'y': height * 0.1}, // Top-right
      {'x': width * 0.9, 'y': height * 0.9}, // Bottom-right
      {'x': width * 0.1, 'y': height * 0.9}, // Bottom-left
    ];
  }

  // Apply perspective transform (simplified)
  static img.Image _applyPerspectiveTransform(
    img.Image image,
    List<Map<String, double>> corners,
  ) {
    // Simplified perspective correction
    // In production, use proper homography matrix calculation
    
    // For now, just return the original image
    // A full implementation would require matrix operations
    return image;
  }

  // Remove noise from image
  static Future<String> removeNoise(String imagePath, {int radius = 2}) async {
    try {
      final bytes = await _getBytesFromPath(imagePath);
      img.Image? image = img.decodeImage(bytes);

      if (image == null) return imagePath;

      // Apply Gaussian blur to remove noise
      image = img.gaussianBlur(image, radius: radius);

      return _imageToDataUrl(image);
    } catch (e) {
      print('Error removing noise: $e');
      return imagePath;
    }
  }

  // Convert image to bytes from various sources
  static Future<Uint8List> imageToBytes(String imagePath) async {
    return await _getBytesFromPath(imagePath);
  }

  // Get image dimensions
  static Future<Map<String, int>> getImageDimensions(String imagePath) async {
    try {
      final bytes = await _getBytesFromPath(imagePath);
      img.Image? image = img.decodeImage(bytes);

      if (image == null) {
        return {'width': 0, 'height': 0};
      }

      return {
        'width': image.width,
        'height': image.height,
      };
    } catch (e) {
      print('Error getting image dimensions: $e');
      return {'width': 0, 'height': 0};
    }
  }

  // Optimize image for storage
  static Future<String> optimizeForStorage(
    String imagePath, {
    int quality = 85,
    int? maxWidth,
    int? maxHeight,
  }) async {
    try {
      final bytes = await _getBytesFromPath(imagePath);
      img.Image? image = img.decodeImage(bytes);

      if (image == null) return imagePath;

      // Resize if dimensions specified
      if (maxWidth != null || maxHeight != null) {
        image = img.copyResize(
          image,
          width: maxWidth,
          height: maxHeight,
          maintainAspect: true,
        );
      }

      // Encode with specified quality
      final processedBytes = img.encodeJpg(image, quality: quality);
      final base64 = html.window.btoa(String.fromCharCodes(processedBytes));
      return 'data:image/jpeg;base64,$base64';
    } catch (e) {
      print('Error optimizing image: $e');
      return imagePath;
    }
  }

  // Convert image to data URL
  static String _imageToDataUrl(img.Image image, {int quality = 95}) {
    final processedBytes = img.encodeJpg(image, quality: quality);
    final base64 = html.window.btoa(String.fromCharCodes(processedBytes));
    return 'data:image/jpeg;base64,$base64';
  }

  // Get bytes from image path or data URL
  static Future<Uint8List> _getBytesFromPath(String path) async {
    if (path.startsWith('data:')) {
      // Handle data URL
      final base64 = path.split(',')[1];
      final bytes = html.window.atob(base64).codeUnits;
      return Uint8List.fromList(bytes);
    } else if (path.startsWith('blob:')) {
      // Handle blob URL
      throw UnimplementedError('Blob URL handling not implemented for web');
    } else {
      // Handle file path
      throw UnimplementedError('File path handling not implemented for web');
    }
  }

  // Batch process multiple images
  static Future<List<String>> batchProcess(
    List<String> imagePaths,
    Future<String> Function(String) processor,
  ) async {
    final processed = <String>[];
    
    for (final path in imagePaths) {
      try {
        final result = await processor(path);
        processed.add(result);
      } catch (e) {
        print('Error processing image $path: $e');
        processed.add(path); // Use original on error
      }
    }
    
    return processed;
  }
}
