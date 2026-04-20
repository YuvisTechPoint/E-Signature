import 'dart:typed_data';
import 'dart:convert';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:universal_html/html.dart' as html;

class PdfMetadata {
  final String title;
  final String author;
  final String? subject;
  final String? keywords;
  final String? creator;
  final DateTime? creationDate;
  final DateTime? modificationDate;

  PdfMetadata({
    required this.title,
    required this.author,
    this.subject,
    this.keywords,
    this.creator,
    this.creationDate,
    this.modificationDate,
  });
}

class PdfService {
  // Create PDF from images with signatures
  static Future<Uint8List> createPdfFromImages({
    required List<Uint8List> imageDataList,
    List<Map<String, dynamic>>? signatures,
    PdfMetadata? metadata,
    PdfPageFormat? pageFormat,
  }) async {
    try {
      final pdf = pw.Document();

      // Add each image as a page
      for (int i = 0; i < imageDataList.length; i++) {
        final imageBytes = imageDataList[i];
        
        // Convert Uint8List to PdfImage
        final image = pw.MemoryImage(imageBytes);
        
        // Get signatures for this page
        final pageSignatures = signatures?.where((sig) => sig['pageIndex'] == i).toList() ?? [];
        
        pdf.addPage(
          pw.Page(
            pageFormat: pageFormat ?? PdfPageFormat.a4,
            build: (pw.Context context) {
              return pw.Stack(
                children: [
                  // Main image
                  pw.Center(
                    child: pw.Image(image),
                  ),
                  // Signatures overlay
                  ...pageSignatures.map((signature) => _buildSignatureWidget(signature)),
                ],
              );
            },
          ),
        );
      }

      return pdf.save();
    } catch (e) {
      print('Error creating PDF: $e');
      rethrow;
    }
  }

  // Build signature widget for PDF
  static pw.Widget _buildSignatureWidget(Map<String, dynamic> signature) {
    final x = signature['x'] as double? ?? 0.0;
    final y = signature['y'] as double? ?? 0.0;
    final width = signature['width'] as double? ?? 100.0;
    final height = signature['height'] as double? ?? 50.0;
    final imageData = signature['imageData'] as List<int>? ?? [];
    
    if (imageData.isEmpty) {
      return pw.Container(); // Empty container if no signature data
    }

    try {
      final signatureImage = pw.MemoryImage(Uint8List.fromList(imageData));
      return pw.Positioned(
        left: x,
        top: y,
        child: pw.Container(
          width: width,
          height: height,
          child: pw.Image(signatureImage),
        ),
      );
    } catch (e) {
      print('Error creating signature widget: $e');
      return pw.Container(); // Return empty container on error
    }
  }

  // Create PDF from text content
  static Future<Uint8List> createPdfFromText({
    required String content,
    PdfMetadata? metadata,
    PdfPageFormat? pageFormat,
  }) async {
    try {
      final pdf = pw.Document();

      pdf.addPage(
        pw.Page(
          pageFormat: pageFormat ?? PdfPageFormat.a4,
          build: (pw.Context context) {
            return pw.Padding(
              padding: const pw.EdgeInsets.all(20),
              child: pw.Text(
                content,
                style: pw.TextStyle(fontSize: 12),
              ),
            );
          },
        ),
      );

      return pdf.save();
    } catch (e) {
      print('Error creating PDF from text: $e');
      rethrow;
    }
  }

  // Create PDF with form fields
  static Future<Uint8List> createPdfWithFormFields({
    required Map<String, dynamic> formData,
    List<Map<String, dynamic>>? signatures,
    PdfMetadata? metadata,
    PdfPageFormat? pageFormat,
  }) async {
    try {
      final pdf = pw.Document();

      pdf.addPage(
        pw.Page(
          pageFormat: pageFormat ?? PdfPageFormat.a4,
          build: (pw.Context context) {
            return pw.Padding(
              padding: const pw.EdgeInsets.all(20),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  // Form fields
                  ...formData.entries.map((entry) => pw.Padding(
                    padding: pw.EdgeInsets.only(bottom: 10),
                    child: pw.Row(
                      children: [
                        pw.Text(
                          '${entry.key}: ',
                          style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                        ),
                        pw.Expanded(
                          child: pw.Text(entry.value.toString()),
                        ),
                      ],
                    ),
                  )),
                  
                  // Signatures
                  if (signatures != null && signatures.isNotEmpty) ...[
                    pw.SizedBox(height: 20),
                    pw.Text(
                      'Signatures:',
                      style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                    ),
                    pw.SizedBox(height: 10),
                    ...signatures.map((signature) => _buildSignatureWidget(signature)),
                  ],
                ],
              ),
            );
          },
        ),
      );

      return pdf.save();
    } catch (e) {
      print('Error creating PDF with form fields: $e');
      rethrow;
    }
  }

  // Create PDF from template
  static Future<Uint8List> createPdfFromTemplate({
    required String templateName,
    required Map<String, dynamic> templateData,
    List<Map<String, dynamic>>? signatures,
    PdfMetadata? metadata,
    PdfPageFormat? pageFormat,
  }) async {
    try {
      final pdf = pw.Document();

      pdf.addPage(
        pw.Page(
          pageFormat: pageFormat ?? PdfPageFormat.a4,
          build: (pw.Context context) {
            return pw.Padding(
              padding: const pw.EdgeInsets.all(20),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  // Template header
                  pw.Center(
                    child: pw.Text(
                      templateName,
                      style: pw.TextStyle(
                        fontSize: 18,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                  ),
                  pw.SizedBox(height: 20),
                  
                  // Template content
                  ...templateData.entries.map((entry) => pw.Padding(
                    padding: pw.EdgeInsets.only(bottom: 10),
                    child: pw.Row(
                      children: [
                        pw.Text(
                          '${entry.key}: ',
                          style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                        ),
                        pw.Expanded(
                          child: pw.Text(entry.value.toString()),
                        ),
                      ],
                    ),
                  )),
                  
                  // Signatures
                  if (signatures != null && signatures.isNotEmpty) ...[
                    pw.SizedBox(height: 30),
                    pw.Text(
                      'Signatures:',
                      style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                    ),
                    pw.SizedBox(height: 10),
                    ...signatures.map((signature) => _buildSignatureWidget(signature)),
                  ],
                ],
              ),
            );
          },
        ),
      );

      return pdf.save();
    } catch (e) {
      print('Error creating PDF from template: $e');
      rethrow;
    }
  }

  // Save PDF to local storage (web)
  static Future<String> savePdfToLocalStorage(Uint8List pdfBytes, String fileName) async {
    try {
      // Convert to base64 for web storage
      final base64String = html.window.btoa(String.fromCharCodes(pdfBytes));
      
      // Save to localStorage
      html.window.localStorage['pdf_$fileName'] = base64String;
      
      return 'pdf_$fileName';
    } catch (e) {
      print('Error saving PDF to localStorage: $e');
      rethrow;
    }
  }

  // Load PDF from local storage (web)
  static Future<Uint8List?> loadPdfFromLocalStorage(String fileName) async {
    try {
      final base64String = html.window.localStorage['pdf_$fileName'];
      if (base64String != null) {
        final bytes = html.window.atob(base64String);
        return Uint8List.fromList(bytes.codeUnits);
      }
      return null;
    } catch (e) {
      print('Error loading PDF from localStorage: $e');
      return null;
    }
  }

  // Download PDF (web)
  static Future<void> downloadPdf(Uint8List pdfBytes, String fileName) async {
    try {
      final blob = html.Blob([pdfBytes], 'application/pdf');
      final url = html.Url.createObjectUrlFromBlob(blob);
      
      final anchor = html.AnchorElement(href: url)
        ..setAttribute('download', fileName)
        ..click();
      
      html.Url.revokeObjectUrl(url);
    } catch (e) {
      print('Error downloading PDF: $e');
      rethrow;
    }
  }

  // Extract text from PDF
  static Future<String> extractTextFromPdf(Uint8List pdfBytes) async {
    try {
      // This is a stub implementation
      // In a real app, you would use a PDF parsing library like pdf_text
      await Future.delayed(const Duration(seconds: 2)); // Simulate processing
      
      return '''
Sample PDF Text Extraction
=========================

This is a sample text extracted from the PDF document.
In a real implementation, this would contain the actual
text content from the PDF file.

Document Information:
- Title: Sample Document
- Author: PDF Scanner App
- Pages: 1
- Created: ${DateTime.now().toString()}

This demonstrates the PDF text extraction functionality.
The actual implementation would use a proper PDF parsing
library to extract text content from the PDF bytes.

Lorem ipsum dolor sit amet, consectetur adipiscing elit.
Sed do eiusmod tempor incididunt ut labore et dolore magna aliqua.
Ut enim ad minim veniam, quis nostrud exercitation ullamco.

The text extraction process involves:
1. Parsing the PDF structure
2. Extracting text from each page
3. Combining all text content
4. Returning the complete text

This is a demonstration of the PDF to Word conversion feature.
      ''';
    } catch (e) {
      throw Exception('Failed to extract text from PDF: $e');
    }
  }

  // Get PDF info
  static Future<Map<String, dynamic>> getPdfInfo(Uint8List pdfBytes) async {
    try {
      // This is a simplified version - in a real app, you'd use a proper PDF parser
      return {
        'size': pdfBytes.length,
        'pages': 1, // Simplified - would need proper PDF parsing
        'created': DateTime.now().toIso8601String(),
      };
    } catch (e) {
      print('Error getting PDF info: $e');
      return {
        'size': pdfBytes.length,
        'pages': 0,
        'error': e.toString(),
      };
    }
  }
}