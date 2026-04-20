import 'dart:convert';
import 'dart:typed_data';
import 'dart:math';
import 'package:crypto/crypto.dart';
import 'package:universal_html/html.dart' as html;

class DigitalCertificate {
  final String id;
  final String signerName;
  final String signerEmail;
  final String deviceId;
  final DateTime timestamp;
  final String documentId;
  final String signatureHash;
  final String verificationCode;
  final String publicKey;
  final Map<String, dynamic> metadata;

  DigitalCertificate({
    required this.id,
    required this.signerName,
    required this.signerEmail,
    required this.deviceId,
    required this.timestamp,
    required this.documentId,
    required this.signatureHash,
    required this.verificationCode,
    required this.publicKey,
    this.metadata = const {},
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'signerName': signerName,
      'signerEmail': signerEmail,
      'deviceId': deviceId,
      'timestamp': timestamp.toIso8601String(),
      'documentId': documentId,
      'signatureHash': signatureHash,
      'verificationCode': verificationCode,
      'publicKey': publicKey,
      'metadata': metadata,
    };
  }

  factory DigitalCertificate.fromJson(Map<String, dynamic> json) {
    return DigitalCertificate(
      id: json['id'],
      signerName: json['signerName'],
      signerEmail: json['signerEmail'],
      deviceId: json['deviceId'],
      timestamp: DateTime.parse(json['timestamp']),
      documentId: json['documentId'],
      signatureHash: json['signatureHash'],
      verificationCode: json['verificationCode'],
      publicKey: json['publicKey'],
      metadata: Map<String, dynamic>.from(json['metadata'] ?? {}),
    );
  }

  // Generate verification URL
  String get verificationUrl {
    return 'https://yourapp.com/verify?code=$verificationCode&doc=$documentId';
  }

  // Check if certificate is valid
  bool get isValid {
    final now = DateTime.now();
    final age = now.difference(timestamp);
    return age.inDays < 365; // Valid for 1 year
  }
}

class SignatureVerification {
  final bool isValid;
  final String? errorMessage;
  final DigitalCertificate? certificate;
  final DateTime verifiedAt;

  SignatureVerification({
    required this.isValid,
    this.errorMessage,
    this.certificate,
    required this.verifiedAt,
  });
}

class DigitalCertificateService {
  static const String _certificatesKey = 'digital_certificates';
  
  // Create digital certificate for signature
  static Future<DigitalCertificate> createCertificate({
    required String signerName,
    required String signerEmail,
    required String documentId,
    required Uint8List signatureData,
    Map<String, dynamic>? metadata,
  }) async {
    final deviceId = await _getDeviceId();
    final timestamp = DateTime.now();
    final signatureHash = _generateSignatureHash(signatureData);
    final verificationCode = _generateVerificationCode();
    final publicKey = _generatePublicKey();
    
    final certificate = DigitalCertificate(
      id: _generateId(),
      signerName: signerName,
      signerEmail: signerEmail,
      deviceId: deviceId,
      timestamp: timestamp,
      documentId: documentId,
      signatureHash: signatureHash,
      verificationCode: verificationCode,
      publicKey: publicKey,
      metadata: metadata ?? {},
    );

    await _saveCertificate(certificate);
    return certificate;
  }

  // Verify signature certificate
  static Future<SignatureVerification> verifySignature({
    required String verificationCode,
    required String documentId,
  }) async {
    try {
      final certificate = await _getCertificateByCode(verificationCode);
      
      if (certificate == null) {
        return SignatureVerification(
          isValid: false,
          errorMessage: 'Certificate not found',
          verifiedAt: DateTime.now(),
        );
      }

      if (certificate.documentId != documentId) {
        return SignatureVerification(
          isValid: false,
          errorMessage: 'Certificate does not match document',
          verifiedAt: DateTime.now(),
        );
      }

      if (!certificate.isValid) {
        return SignatureVerification(
          isValid: false,
          errorMessage: 'Certificate has expired',
          verifiedAt: DateTime.now(),
        );
      }

      return SignatureVerification(
        isValid: true,
        certificate: certificate,
        verifiedAt: DateTime.now(),
      );
    } catch (e) {
      return SignatureVerification(
        isValid: false,
        errorMessage: 'Verification failed: $e',
        verifiedAt: DateTime.now(),
      );
    }
  }

  // Get certificate by verification code
  static Future<DigitalCertificate?> _getCertificateByCode(String verificationCode) async {
    final certificates = await _getAllCertificates();
    try {
      return certificates.firstWhere((cert) => cert.verificationCode == verificationCode);
    } catch (e) {
      return null;
    }
  }

  // Get all certificates
  static Future<List<DigitalCertificate>> _getAllCertificates() async {
    try {
      final jsonString = _getFromLocalStorage(_certificatesKey);
      if (jsonString != null && jsonString.isNotEmpty) {
        final List<dynamic> jsonList = jsonDecode(jsonString);
        return jsonList.map((json) => DigitalCertificate.fromJson(json)).toList();
      }
    } catch (e) {
      print('Error loading certificates: $e');
    }
    
    return [];
  }

  // Generate signature hash
  static String _generateSignatureHash(Uint8List signatureData) {
    final bytes = utf8.encode(signatureData.toString());
    final digest = sha256.convert(bytes);
    return digest.toString();
  }

  // Generate verification code
  static String _generateVerificationCode() {
    final random = DateTime.now().millisecondsSinceEpoch.toString();
    final bytes = utf8.encode(random);
    final digest = sha256.convert(bytes);
    return digest.toString().substring(0, 16).toUpperCase();
  }

  // Generate public key (simplified)
  static String _generatePublicKey() {
    final random = DateTime.now().millisecondsSinceEpoch.toString();
    final bytes = utf8.encode(random);
    final digest = sha256.convert(bytes);
    return digest.toString();
  }

  // Get device ID
  static Future<String> _getDeviceId() async {
    try {
      // Try to get from localStorage first
      final stored = _getFromLocalStorage('device_id');
      if (stored != null && stored.isNotEmpty) {
        return stored;
      }
      
      // Generate new device ID
      final deviceId = _generateDeviceId();
      _saveToLocalStorage('device_id', deviceId);
      return deviceId;
    } catch (e) {
      return _generateDeviceId();
    }
  }

  // Generate device ID
  static String _generateDeviceId() {
    final timestamp = DateTime.now().millisecondsSinceEpoch.toString();
    final random = (DateTime.now().microsecond % 10000).toString();
    final userAgent = html.window.navigator.userAgent;
    final combined = '$timestamp$random$userAgent';
    final bytes = utf8.encode(combined);
    final digest = sha256.convert(bytes);
    return digest.toString().substring(0, 32);
  }

  // Generate unique ID
  static String _generateId() {
    return DateTime.now().millisecondsSinceEpoch.toString() + 
           (DateTime.now().microsecond % 1000).toString();
  }

  // Save certificate to storage
  static Future<void> _saveCertificate(DigitalCertificate certificate) async {
    final certificates = await _getAllCertificates();
    certificates.add(certificate);
    
    final jsonString = jsonEncode(certificates.map((c) => c.toJson()).toList());
    _saveToLocalStorage(_certificatesKey, jsonString);
  }

  // Generate certificate QR code data
  static String generateQRCodeData(DigitalCertificate certificate) {
    final data = {
      'verificationCode': certificate.verificationCode,
      'documentId': certificate.documentId,
      'verificationUrl': certificate.verificationUrl,
    };
    return jsonEncode(data);
  }

  // Get certificate metadata
  static Map<String, dynamic> getCertificateMetadata({
    required String signerName,
    required String signerEmail,
    required String documentName,
  }) {
    return {
      'signerName': signerName,
      'signerEmail': signerEmail,
      'documentName': documentName,
      'appVersion': '1.0.0',
      'platform': 'web',
      'browser': html.window.navigator.userAgent,
      'timestamp': DateTime.now().toIso8601String(),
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
