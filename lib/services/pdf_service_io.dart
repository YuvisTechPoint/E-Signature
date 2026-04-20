import 'dart:io';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:path_provider/path_provider.dart';
import 'package:image/image.dart' as img;

class PdfServiceIO {
  static Future<String> createPdfFromImages(
    List<String> imagePaths,
    String fileName,
  ) async {
    final pdf = pw.Document();

    for (String imagePath in imagePaths) {
      final imageFile = File(imagePath);
      final imageBytes = await imageFile.readAsBytes();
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

    // Save to Documents folder
    final directory = Directory('/storage/emulated/0/Documents/PDFScanner');
    if (!await directory.exists()) {
      await directory.create(recursive: true);
    }

    final filePath = '${directory.path}/$fileName.pdf';
    final file = File(filePath);
    await file.writeAsBytes(await pdf.save());

    return filePath;
  }

  static Future<String> saveImageToDocuments(String imagePath, String fileName) async {
    final directory = Directory('/storage/emulated/0/Documents/PDFScanner/Images');
    if (!await directory.exists()) {
      await directory.create(recursive: true);
    }

    final file = File(imagePath);
    final newPath = '${directory.path}/$fileName.jpg';
    await file.copy(newPath);

    return newPath;
  }
}
