import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:universal_html/html.dart' as html;

class ShareService {
  // Share document via various methods
  static Future<void> shareDocument({
    required String documentPath,
    required String documentName,
    required String shareMethod,
    String? message,
  }) async {
    try {
      switch (shareMethod) {
        case 'email':
          await _shareViaEmail(documentPath, documentName, message);
          break;
        case 'whatsapp':
          await _shareViaWhatsApp(documentPath, documentName, message);
          break;
        case 'save_to_device':
          await _saveToDevice(documentPath, documentName);
          break;
        case 'qr_code':
          await _generateQRCode(documentPath, documentName);
          break;
        case 'link':
          await _shareViaLink(documentPath, documentName);
          break;
        case 'print':
          await _printDocument(documentPath, documentName);
          break;
        default:
          await _shareViaSystem(documentPath, documentName, message);
      }
    } catch (e) {
      throw Exception('Failed to share document: $e');
    }
  }

  // Share via system share sheet
  static Future<void> _shareViaSystem(
    String documentPath,
    String documentName,
    String? message,
  ) async {
    if (Platform.isAndroid || Platform.isIOS) {
      await Share.shareXFiles(
        [XFile(documentPath)],
        text: message ?? 'Check out this document: $documentName',
        subject: documentName,
      );
    } else {
      // Web fallback
      await _shareViaWeb(documentPath, documentName, message);
    }
  }

  // Share via email
  static Future<void> _shareViaEmail(
    String documentPath,
    String documentName,
    String? message,
  ) async {
    final subject = 'Document: $documentName';
    final body = message ?? 'Please find attached the document: $documentName';
    
    if (Platform.isAndroid || Platform.isIOS) {
      await Share.shareXFiles(
        [XFile(documentPath)],
        text: 'mailto:?subject=${Uri.encodeComponent(subject)}&body=${Uri.encodeComponent(body)}',
      );
    } else {
      // Web email sharing
      final emailUrl = 'mailto:?subject=${Uri.encodeComponent(subject)}&body=${Uri.encodeComponent(body)}';
      html.window.open(emailUrl, '_blank');
    }
  }

  // Share via WhatsApp
  static Future<void> _shareViaWhatsApp(
    String documentPath,
    String documentName,
    String? message,
  ) async {
    final text = message ?? 'Check out this document: $documentName';
    
    if (Platform.isAndroid || Platform.isIOS) {
      await Share.shareXFiles(
        [XFile(documentPath)],
        text: 'whatsapp://send?text=${Uri.encodeComponent(text)}',
      );
    } else {
      // Web WhatsApp sharing
      final whatsappUrl = 'https://wa.me/?text=${Uri.encodeComponent(text)}';
      html.window.open(whatsappUrl, '_blank');
    }
  }

  // Save to device
  static Future<String> _saveToDevice(
    String documentPath,
    String documentName,
  ) async {
    if (Platform.isAndroid || Platform.isIOS) {
      final directory = await getApplicationDocumentsDirectory();
      final downloadsDir = Directory('${directory.path}/Downloads');
      
      if (!await downloadsDir.exists()) {
        await downloadsDir.create(recursive: true);
      }
      
      final file = File(documentPath);
      final newPath = '${downloadsDir.path}/$documentName';
      await file.copy(newPath);
      
      return newPath;
    } else {
      // Web download
      await _downloadFile(documentPath, documentName);
      return 'Downloaded to device';
    }
  }

  // Generate QR Code
  static Future<void> _generateQRCode(
    String documentPath,
    String documentName,
  ) async {
    // In a real implementation, you would:
    // 1. Upload the document to a cloud service
    // 2. Generate a shareable link
    // 3. Create QR code for that link
    // 4. Show QR code dialog
    
    // For now, we'll create a QR code for a placeholder link
    final qrData = 'https://yourapp.com/document/${DateTime.now().millisecondsSinceEpoch}';
    
    // This would typically show a dialog with the QR code
    print('QR Code generated for: $qrData');
  }

  // Share via link
  static Future<void> _shareViaLink(
    String documentPath,
    String documentName,
  ) async {
    // In a real implementation, you would:
    // 1. Upload document to cloud storage
    // 2. Generate a shareable link
    // 3. Copy link to clipboard or share it
    
    final link = 'https://yourapp.com/document/${DateTime.now().millisecondsSinceEpoch}';
    
    if (Platform.isAndroid || Platform.isIOS) {
      await Share.share(link, subject: 'Document: $documentName');
    } else {
      // Web - copy to clipboard
      html.window.navigator.clipboard?.writeText(link);
    }
  }

  // Print document
  static Future<void> _printDocument(
    String documentPath,
    String documentName,
  ) async {
    if (Platform.isAndroid || Platform.isIOS) {
      await Share.shareXFiles(
        [XFile(documentPath)],
        text: 'Print: $documentName',
      );
    } else {
      // Web printing
      html.window.print();
    }
  }

  // Web sharing fallback
  static Future<void> _shareViaWeb(
    String documentPath,
    String documentName,
    String? message,
  ) async {
    // For web, we'll trigger a download
    await _downloadFile(documentPath, documentName);
  }

  // Download file (web)
  static Future<void> _downloadFile(
    String documentPath,
    String documentName,
  ) async {
    try {
      final file = File(documentPath);
      final bytes = await file.readAsBytes();
      final blob = html.Blob([bytes]);
      final url = html.Url.createObjectUrlFromBlob(blob);
      
      final anchor = html.AnchorElement(href: url)
        ..setAttribute('download', documentName)
        ..click();
      
      html.Url.revokeObjectUrl(url);
    } catch (e) {
      print('Error downloading file: $e');
    }
  }

  // Get available share methods
  static List<ShareMethod> getAvailableShareMethods() {
    return [
      ShareMethod(
        id: 'system',
        name: 'Share',
        icon: Icons.share,
        color: Colors.blue,
        description: 'Share via system options',
      ),
      ShareMethod(
        id: 'email',
        name: 'Email',
        icon: Icons.email,
        color: Colors.red,
        description: 'Send via email',
      ),
      ShareMethod(
        id: 'whatsapp',
        name: 'WhatsApp',
        icon: Icons.chat,
        color: Colors.green,
        description: 'Share via WhatsApp',
      ),
      ShareMethod(
        id: 'save_to_device',
        name: 'Save to Device',
        icon: Icons.download,
        color: Colors.orange,
        description: 'Save to device storage',
      ),
      ShareMethod(
        id: 'qr_code',
        name: 'QR Code',
        icon: Icons.qr_code,
        color: Colors.purple,
        description: 'Generate QR code',
      ),
      ShareMethod(
        id: 'link',
        name: 'Share Link',
        icon: Icons.link,
        color: Colors.teal,
        description: 'Generate shareable link',
      ),
      ShareMethod(
        id: 'print',
        name: 'Print',
        icon: Icons.print,
        color: Colors.grey,
        description: 'Print document',
      ),
    ];
  }

  // Share multiple documents
  static Future<void> shareMultipleDocuments({
    required List<String> documentPaths,
    required String title,
    String? message,
  }) async {
    try {
      if (Platform.isAndroid || Platform.isIOS) {
        final files = documentPaths.map((path) => XFile(path)).toList();
        await Share.shareXFiles(
          files,
          text: message ?? 'Check out these documents: $title',
          subject: title,
        );
      } else {
        // Web fallback - download as zip
        await _downloadMultipleFiles(documentPaths, title);
      }
    } catch (e) {
      throw Exception('Failed to share documents: $e');
    }
  }

  // Download multiple files as zip (web)
  static Future<void> _downloadMultipleFiles(
    List<String> documentPaths,
    String title,
  ) async {
    // In a real implementation, you would:
    // 1. Create a zip file containing all documents
    // 2. Download the zip file
    
    print('Downloading multiple files: $title');
    for (final path in documentPaths) {
      await _downloadFile(path, path.split('/').last);
    }
  }

  // Get share statistics
  static Future<Map<String, dynamic>> getShareStatistics() async {
    // In a real implementation, you would track sharing statistics
    return {
      'totalShares': 0,
      'emailShares': 0,
      'whatsappShares': 0,
      'qrCodeGenerations': 0,
      'linkShares': 0,
    };
  }
}

class ShareMethod {
  final String id;
  final String name;
  final IconData icon;
  final Color color;
  final String description;

  ShareMethod({
    required this.id,
    required this.name,
    required this.icon,
    required this.color,
    required this.description,
  });
}
