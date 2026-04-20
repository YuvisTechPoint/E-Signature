import 'dart:typed_data';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:universal_html/html.dart' as html;

class PdfServiceWeb {
  static Future<String> createPdfFromImages(
    List<String> imagePaths,
    String fileName,
  ) async {
    final pdf = pw.Document();

    for (String imagePath in imagePaths) {
      final imageBytes = await _getBytesFromPath(imagePath);
      final image = pw.MemoryImage(imageBytes);

      pdf.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          build: (pw.Context context) {
            return pw.Center(
              child: pw.Image(image, fit: pw.BoxFit.contain),
            );
          },
        ),
      );
    }

    // For web, trigger download
    final pdfBytes = await pdf.save();
    final blob = html.Blob([pdfBytes], 'application/pdf');
    final url = html.Url.createObjectUrlFromBlob(blob);
    
    final anchor = html.AnchorElement(href: url)
      ..setAttribute('download', '$fileName.pdf')
      ..click();
    
    html.Url.revokeObjectUrl(url);

    return 'Downloaded: $fileName.pdf';
  }

  static Future<String> saveImageToDocuments(String imagePath, String fileName) async {
    // For web, trigger image download
    final imageBytes = await _getBytesFromPath(imagePath);
    final blob = html.Blob([imageBytes], 'image/jpeg');
    final url = html.Url.createObjectUrlFromBlob(blob);
    
    final anchor = html.AnchorElement(href: url)
      ..setAttribute('download', '$fileName.jpg')
      ..click();
    
    html.Url.revokeObjectUrl(url);

    return 'Downloaded: $fileName.jpg';
  }

  static Future<Uint8List> _getBytesFromPath(String path) async {
    if (path.startsWith('data:')) {
      // Handle data URL
      final base64 = path.split(',')[1];
      final bytes = html.window.atob(base64).codeUnits;
      return Uint8List.fromList(bytes);
    } else {
      // Handle file path (for web, this would be a blob URL)
      throw UnimplementedError('File path handling not implemented for web');
    }
  }
}
