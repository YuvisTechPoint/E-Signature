import 'dart:convert';
import 'dart:typed_data';
import 'package:crypto/crypto.dart';
import 'package:universal_html/html.dart' as html;
import '../models/signature.dart';

class SimpleDigitalSignature {
  final String id;
  final String signerName;
  final String signerEmail;
  final String documentId;
  final String signatureData; // Base64 encoded signature image
  final String verificationCode; // Simple hash-based verification
  final DateTime timestamp;
  final String deviceId;
  final Map<String, dynamic> metadata;

  SimpleDigitalSignature({
    required this.id,
    required this.signerName,
    required this.signerEmail,
    required this.documentId,
    required this.signatureData,
    required this.verificationCode,
    required this.timestamp,
    required this.deviceId,
    this.metadata = const {},
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'signerName': signerName,
      'signerEmail': signerEmail,
      'documentId': documentId,
      'signatureData': signatureData,
      'verificationCode': verificationCode,
      'timestamp': timestamp.toIso8601String(),
      'deviceId': deviceId,
      'metadata': metadata,
    };
  }

  factory SimpleDigitalSignature.fromJson(Map<String, dynamic> json) {
    return SimpleDigitalSignature(
      id: json['id'],
      signerName: json['signerName'],
      signerEmail: json['signerEmail'],
      documentId: json['documentId'],
      signatureData: json['signatureData'],
      verificationCode: json['verificationCode'],
      timestamp: DateTime.parse(json['timestamp']),
      deviceId: json['deviceId'],
      metadata: Map<String, dynamic>.from(json['metadata'] ?? {}),
    );
  }

  // Get authenticity proof as requested
  Map<String, dynamic> getAuthenticityProof() {
    return {
      'signerName': signerName,
      'deviceId': deviceId,
      'timestamp': timestamp.toIso8601String(),
      'verificationCode': verificationCode,
    };
  }
}

class SimpleDigitalSignatureService {
  static const String _signaturesKey = 'simple_digital_signatures';
  
  // Create a simple digital signature
  static Future<SimpleDigitalSignature> createSignature({
    required String signerName,
    required String signerEmail,
    required String documentId,
    required Uint8List signatureImageData,
    Map<String, dynamic>? metadata,
  }) async {
    // Generate simple verification code
    final verificationCode = _generateVerificationCode(
      signerName: signerName,
      signatureData: signatureImageData,
      timestamp: DateTime.now(),
    );
    
    // Get device ID
    final deviceId = _getDeviceId();
    
    // Create signature
    final signature = SimpleDigitalSignature(
      id: _generateId(),
      signerName: signerName,
      signerEmail: signerEmail,
      documentId: documentId,
      signatureData: _bytesToBase64(signatureImageData),
      verificationCode: verificationCode,
      timestamp: DateTime.now(),
      deviceId: deviceId,
      metadata: metadata ?? {},
    );

    // Save signature
    await _saveSignature(signature);
    
    return signature;
  }

  // Verify a signature
  static Future<bool> verifySignature(String signatureId) async {
    try {
      final signature = await _getSignatureById(signatureId);
      if (signature == null) return false;

      // Simple verification - check if signature exists and is not too old
      final age = DateTime.now().difference(signature.timestamp);
      return age.inDays < 365; // Valid for 1 year
    } catch (e) {
      return false;
    }
  }

  // Verify signature authenticity
  static Future<Map<String, dynamic>> verifySignatureAuthenticity(String signatureId) async {
    try {
      final signature = await _getSignatureById(signatureId);
      if (signature == null) {
        return {
          'isValid': false,
          'error': 'Signature not found',
          'verificationCode': null,
          'timestamp': null,
          'signerName': null,
        };
      }

      // Check if signature is not too old
      final age = DateTime.now().difference(signature.timestamp);
      final isValid = age.inDays < 365;

      return {
        'isValid': isValid,
        'verificationCode': signature.verificationCode,
        'timestamp': signature.timestamp.toIso8601String(),
        'signerName': signature.signerName,
        'signerEmail': signature.signerEmail,
        'deviceId': signature.deviceId,
        'ageInDays': age.inDays,
        'authenticityProof': signature.getAuthenticityProof(),
      };
    } catch (e) {
      return {
        'isValid': false,
        'error': e.toString(),
        'verificationCode': null,
        'timestamp': null,
        'signerName': null,
      };
    }
  }

  // Get signature by ID (public method)
  static Future<SimpleDigitalSignature?> getSignatureById(String signatureId) async {
    return await _getSignatureById(signatureId);
  }

  // Get all signatures (public method)
  static Future<List<SimpleDigitalSignature>> getAllSignatures() async {
    return await _getAllSignatures();
  }

  // Delete signature
  static Future<bool> deleteSignature(String signatureId) async {
    try {
      final signatures = await _getAllSignatures();
      final originalLength = signatures.length;
      signatures.removeWhere((sig) => sig.id == signatureId);
      
      if (signatures.length < originalLength) {
        final jsonString = jsonEncode(signatures.map((s) => s.toJson()).toList());
        _saveToLocalStorage(_signaturesKey, jsonString);
        return true;
      }
      return false;
    } catch (e) {
      print('Error deleting signature: $e');
      return false;
    }
  }

  // Update signature metadata
  static Future<bool> updateSignatureMetadata(String signatureId, Map<String, dynamic> metadata) async {
    try {
      final signatures = await _getAllSignatures();
      final index = signatures.indexWhere((sig) => sig.id == signatureId);
      
      if (index != -1) {
        final signature = signatures[index];
        final updatedSignature = SimpleDigitalSignature(
          id: signature.id,
          signerName: signature.signerName,
          signerEmail: signature.signerEmail,
          documentId: signature.documentId,
          signatureData: signature.signatureData,
          verificationCode: signature.verificationCode,
          timestamp: signature.timestamp,
          deviceId: signature.deviceId,
          metadata: {...signature.metadata, ...metadata},
        );
        
        signatures[index] = updatedSignature;
        final jsonString = jsonEncode(signatures.map((s) => s.toJson()).toList());
        _saveToLocalStorage(_signaturesKey, jsonString);
        return true;
      }
      return false;
    } catch (e) {
      print('Error updating signature metadata: $e');
      return false;
    }
  }

  // Get signature by ID
  static Future<SimpleDigitalSignature?> _getSignatureById(String signatureId) async {
    final signatures = await _getAllSignatures();
    try {
      return signatures.firstWhere((sig) => sig.id == signatureId);
    } catch (e) {
      return null;
    }
  }

  // Get all signatures
  static Future<List<SimpleDigitalSignature>> _getAllSignatures() async {
    try {
      final jsonString = _getFromLocalStorage(_signaturesKey);
      if (jsonString != null && jsonString.isNotEmpty) {
        final List<dynamic> jsonList = jsonDecode(jsonString);
        return jsonList.map((json) => SimpleDigitalSignature.fromJson(json)).toList();
      }
    } catch (e) {
      print('Error loading signatures: $e');
    }
    
    return [];
  }

  // Get signatures by document
  static Future<List<SimpleDigitalSignature>> getSignaturesByDocument(String documentId) async {
    final allSignatures = await _getAllSignatures();
    return allSignatures.where((sig) => sig.documentId == documentId).toList();
  }

  // Generate simple verification code
  static String _generateVerificationCode({
    required String signerName,
    required Uint8List signatureData,
    required DateTime timestamp,
  }) {
    final data = '$signerName-${signatureData.length}-${timestamp.millisecondsSinceEpoch}';
    final bytes = utf8.encode(data);
    final digest = sha256.convert(bytes);
    return digest.toString().substring(0, 16); // Short verification code
  }

  // Get device ID (simplified)
  static String _getDeviceId() {
    try {
      final userAgent = html.window.navigator.userAgent;
      if (userAgent.contains('Mobile')) {
        return 'Mobile_${DateTime.now().millisecondsSinceEpoch % 10000}';
      } else {
        return 'Desktop_${DateTime.now().millisecondsSinceEpoch % 10000}';
      }
    } catch (e) {
      return 'Unknown_${DateTime.now().millisecondsSinceEpoch % 10000}';
    }
  }

  // Convert bytes to base64
  static String _bytesToBase64(Uint8List bytes) {
    return html.window.btoa(String.fromCharCodes(bytes));
  }

  // Generate unique ID
  static String _generateId() {
    return DateTime.now().millisecondsSinceEpoch.toString() + 
           (DateTime.now().microsecond % 1000).toString();
  }

  // Save signature
  static Future<void> _saveSignature(SimpleDigitalSignature signature) async {
    final signatures = await _getAllSignatures();
    signatures.add(signature);
    
    final jsonString = jsonEncode(signatures.map((s) => s.toJson()).toList());
    _saveToLocalStorage(_signaturesKey, jsonString);
  }

  // Get signature statistics
  static Future<Map<String, dynamic>> getStatistics() async {
    final signatures = await _getAllSignatures();
    
    return {
      'totalSignatures': signatures.length,
      'recentSignatures': signatures.where((s) => 
          DateTime.now().difference(s.timestamp).inDays < 7).length,
      'signaturesThisMonth': signatures.where((s) => 
          s.timestamp.month == DateTime.now().month).length,
    };
  }

  // Local storage helpers
  static String? _getFromLocalStorage(String key) {
    try {
      return html.window.localStorage[key];
    } catch (e) {
      return null;
    }
  }

  static void _saveToLocalStorage(String key, String value) {
    try {
      html.window.localStorage[key] = value;
    } catch (e) {
      print('Error saving to localStorage: $e');
    }
  }
}
