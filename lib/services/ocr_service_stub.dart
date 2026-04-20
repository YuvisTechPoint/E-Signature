import 'dart:typed_data';

class OCRServiceStub {
  static Future<String> extractText(Uint8List imageBytes) async {
    // Stub implementation - returns sample text
    await Future.delayed(const Duration(seconds: 2)); // Simulate processing time
    return '''
Sample Document Text
====================

This is a sample text extracted from the scanned document.
The actual OCR functionality would be implemented here using
Google ML Kit or similar OCR service.

Document Type: Driver's License
Name: John Doe
License Number: DL123456789
Date of Birth: 01/01/1990
Address: 123 Main Street, City, State 12345

Expiration Date: 01/01/2025
Class: C
Restrictions: None

This is a demonstration of the OCR text extraction feature.
In a real implementation, this would contain the actual
text extracted from the scanned image.
    ''';
  }

  static Future<List<String>> extractTextBlocks(Uint8List imageBytes) async {
    // Stub implementation - returns sample text blocks
    await Future.delayed(const Duration(seconds: 1));
    return [
      'Sample Document Text',
      '====================',
      'This is a sample text extracted from the scanned document.',
      'Document Type: Driver\'s License',
      'Name: John Doe',
      'License Number: DL123456789',
    ];
  }

  static Future<Map<String, dynamic>> extractStructuredData(Uint8List imageBytes) async {
    // Stub implementation - returns sample structured data
    await Future.delayed(const Duration(seconds: 1));
    return {
      'documentType': 'Driver\'s License',
      'confidence': 0.95,
      'fields': {
        'name': 'John Doe',
        'licenseNumber': 'DL123456789',
        'dateOfBirth': '01/01/1990',
        'address': '123 Main Street, City, State 12345',
        'expirationDate': '01/01/2025',
        'class': 'C',
        'restrictions': 'None',
      },
      'rawText': 'Sample Document Text...',
    };
  }
}
