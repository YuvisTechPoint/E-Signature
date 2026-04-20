import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter/services.dart';
import 'dart:io';

class QRCodeService {
  // Generate QR code widget
  static Widget generateQRCodeWidget({
    required String data,
    double size = 200,
    Color? foregroundColor,
    Color? backgroundColor,
    String? errorCorrectionLevel,
  }) {
    return QrImageView(
      data: data,
      version: QrVersions.auto,
      size: size,
      eyeStyle: QrEyeStyle(
        eyeShape: QrEyeShape.square,
        color: foregroundColor ?? Colors.black,
      ),
      dataModuleStyle: QrDataModuleStyle(
        dataModuleShape: QrDataModuleShape.square,
        color: foregroundColor ?? Colors.black,
      ),
      backgroundColor: backgroundColor ?? Colors.white,
      errorCorrectionLevel: _getErrorCorrectionLevel(errorCorrectionLevel),
    );
  }

  // Generate QR code as image bytes
  static Future<Uint8List> generateQRCodeImage({
    required String data,
    double size = 200,
    Color? foregroundColor,
    Color? backgroundColor,
    String? errorCorrectionLevel,
  }) async {
    try {
      final qrValidationResult = QrValidator.validate(
        data: data,
        version: QrVersions.auto,
        errorCorrectionLevel: _getErrorCorrectionLevel(errorCorrectionLevel),
      );

      if (qrValidationResult.status == QrValidationStatus.valid) {
        final qrCode = qrValidationResult.qrCode!;
        final painter = QrPainter.withQr(
          qr: qrCode,
          eyeStyle: QrEyeStyle(
            eyeShape: QrEyeShape.square,
            color: foregroundColor ?? Colors.black,
          ),
          dataModuleStyle: QrDataModuleStyle(
            dataModuleShape: QrDataModuleShape.square,
            color: foregroundColor ?? Colors.black,
          ),
        );

        final picData = await painter.toImageData(size);
        return picData!.buffer.asUint8List();
      } else {
        throw Exception('Invalid QR code data: ${qrValidationResult.error}');
      }
    } catch (e) {
      throw Exception('Failed to generate QR code: $e');
    }
  }

  // Save QR code to file
  static Future<String> saveQRCodeToFile({
    required String data,
    required String fileName,
    double size = 200,
    Color? foregroundColor,
    Color? backgroundColor,
    String? errorCorrectionLevel,
  }) async {
    try {
      final bytes = await generateQRCodeImage(
        data: data,
        size: size,
        foregroundColor: foregroundColor,
        backgroundColor: backgroundColor,
        errorCorrectionLevel: errorCorrectionLevel,
      );

      final directory = await getApplicationDocumentsDirectory();
      final qrDir = Directory('${directory.path}/QR Codes');
      
      if (!await qrDir.exists()) {
        await qrDir.create(recursive: true);
      }

      final file = File('${qrDir.path}/$fileName.png');
      await file.writeAsBytes(bytes);

      return file.path;
    } catch (e) {
      throw Exception('Failed to save QR code: $e');
    }
  }

  // Generate QR code for document sharing
  static Future<String> generateDocumentQRCode({
    required String documentId,
    required String documentName,
    String? customMessage,
  }) async {
    final qrData = {
      'type': 'document_share',
      'documentId': documentId,
      'documentName': documentName,
      'timestamp': DateTime.now().toIso8601String(),
      'message': customMessage ?? 'Check out this document: $documentName',
      'app': 'PDF Scanner App',
    };

    final qrString = qrData.entries
        .map((e) => '${e.key}:${e.value}')
        .join('|');

    return qrString;
  }

  // Generate QR code for contact sharing
  static Future<String> generateContactQRCode({
    required String name,
    required String email,
    String? phone,
    String? company,
  }) async {
    final vcard = StringBuffer();
    vcard.writeln('BEGIN:VCARD');
    vcard.writeln('VERSION:3.0');
    vcard.writeln('FN:$name');
    vcard.writeln('EMAIL:$email');
    if (phone != null) vcard.writeln('TEL:$phone');
    if (company != null) vcard.writeln('ORG:$company');
    vcard.writeln('END:VCARD');

    return vcard.toString();
  }

  // Generate QR code for URL
  static String generateURLQRCode(String url) {
    return url;
  }

  // Generate QR code for WiFi credentials
  static String generateWiFiQRCode({
    required String ssid,
    required String password,
    String security = 'WPA',
  }) {
    return 'WIFI:T:$security;S:$ssid;P:$password;;';
  }

  // Parse QR code data
  static Map<String, String> parseQRCodeData(String qrData) {
    final Map<String, String> result = {};
    
    if (qrData.startsWith('WIFI:')) {
      // WiFi QR code
      final parts = qrData.substring(5).split(';');
      for (final part in parts) {
        if (part.contains(':')) {
          final keyValue = part.split(':');
          if (keyValue.length == 2) {
            result[keyValue[0]] = keyValue[1];
          }
        }
      }
      result['type'] = 'wifi';
    } else if (qrData.startsWith('BEGIN:VCARD')) {
      // Contact QR code
      final lines = qrData.split('\n');
      for (final line in lines) {
        if (line.contains(':')) {
          final keyValue = line.split(':');
          if (keyValue.length == 2) {
            result[keyValue[0]] = keyValue[1];
          }
        }
      }
      result['type'] = 'contact';
    } else if (qrData.startsWith('http')) {
      // URL QR code
      result['type'] = 'url';
      result['url'] = qrData;
    } else if (qrData.contains('|')) {
      // Custom document QR code
      final parts = qrData.split('|');
      for (final part in parts) {
        if (part.contains(':')) {
          final keyValue = part.split(':');
          if (keyValue.length == 2) {
            result[keyValue[0]] = keyValue[1];
          }
        }
      }
    } else {
      // Plain text
      result['type'] = 'text';
      result['text'] = qrData;
    }

    return result;
  }

  // Get error correction level
  static int _getErrorCorrectionLevel(String? level) {
    switch (level?.toLowerCase()) {
      case 'l':
        return 1;
      case 'm':
        return 0;
      case 'q':
        return 3;
      case 'h':
        return 2;
      default:
        return 0;
    }
  }

  // Copy text to clipboard
  static Future<void> copyToClipboard(String text) async {
    await Clipboard.setData(ClipboardData(text: text));
  }

  // Open URL in browser
  static Future<bool> openInBrowser(String url) async {
    try {
      final uri = Uri.parse(url);
      if (await canLaunchUrl(uri)) {
        return await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
      return false;
    } catch (e) {
      return false;
    }
  }

  // Get QR code statistics
  static Future<Map<String, dynamic>> getQRCodeStatistics() async {
    try {
      final directory = await getApplicationDocumentsDirectory();
      final qrDir = Directory('${directory.path}/QR Codes');
      
      if (!await qrDir.exists()) {
        return {
          'totalGenerated': 0,
          'documentQRCodes': 0,
          'contactQRCodes': 0,
          'urlQRCodes': 0,
          'wifiQRCodes': 0,
        };
      }

      final files = await qrDir.list().toList();
      final totalGenerated = files.length;

      return {
        'totalGenerated': totalGenerated,
        'documentQRCodes': 0, // Would need to track this in real implementation
        'contactQRCodes': 0,
        'urlQRCodes': 0,
        'wifiQRCodes': 0,
      };
    } catch (e) {
      return {
        'totalGenerated': 0,
        'documentQRCodes': 0,
        'contactQRCodes': 0,
        'urlQRCodes': 0,
        'wifiQRCodes': 0,
      };
    }
  }
}
