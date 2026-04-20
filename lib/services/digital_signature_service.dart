import 'dart:convert';
import 'dart:typed_data';
import 'dart:math';
import 'package:crypto/crypto.dart';
import 'package:universal_html/html.dart' as html;
import '../models/signature.dart';
import '../models/multi_party_document.dart';

class DigitalSignature {
  final String id;
  final String signerId;
  final String signerName;
  final String signerEmail;
  final String documentId;
  final String signatureData; // Base64 encoded signature image
  final String signatureHash; // SHA-256 hash of signature
  final String documentHash; // SHA-256 hash of document content
  final String publicKey;
  final String privateKey; // In production, this should be encrypted
  final String certificateId;
  final DateTime timestamp;
  final Map<String, dynamic> metadata;
  final String signatureAlgorithm;
  final int signatureVersion;

  DigitalSignature({
    required this.id,
    required this.signerId,
    required this.signerName,
    required this.signerEmail,
    required this.documentId,
    required this.signatureData,
    required this.signatureHash,
    required this.documentHash,
    required this.publicKey,
    required this.privateKey,
    required this.certificateId,
    required this.timestamp,
    required this.metadata,
    this.signatureAlgorithm = 'SHA256withRSA',
    this.signatureVersion = 1,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'signerId': signerId,
      'signerName': signerName,
      'signerEmail': signerEmail,
      'documentId': documentId,
      'signatureData': signatureData,
      'signatureHash': signatureHash,
      'documentHash': documentHash,
      'publicKey': publicKey,
      'privateKey': privateKey,
      'certificateId': certificateId,
      'timestamp': timestamp.toIso8601String(),
      'metadata': metadata,
      'signatureAlgorithm': signatureAlgorithm,
      'signatureVersion': signatureVersion,
    };
  }

  factory DigitalSignature.fromJson(Map<String, dynamic> json) {
    return DigitalSignature(
      id: json['id'],
      signerId: json['signerId'],
      signerName: json['signerName'],
      signerEmail: json['signerEmail'],
      documentId: json['documentId'],
      signatureData: json['signatureData'],
      signatureHash: json['signatureHash'],
      documentHash: json['documentHash'],
      publicKey: json['publicKey'],
      privateKey: json['privateKey'],
      certificateId: json['certificateId'],
      timestamp: DateTime.parse(json['timestamp']),
      metadata: Map<String, dynamic>.from(json['metadata'] ?? {}),
      signatureAlgorithm: json['signatureAlgorithm'] ?? 'SHA256withRSA',
      signatureVersion: json['signatureVersion'] ?? 1,
    );
  }

  // Generate signature verification data
  Map<String, dynamic> getVerificationData() {
    return {
      'signatureId': id,
      'signerName': signerName,
      'signerEmail': signerEmail,
      'timestamp': timestamp.toIso8601String(),
      'signatureHash': signatureHash,
      'documentHash': documentHash,
      'publicKey': publicKey,
      'algorithm': signatureAlgorithm,
      'version': signatureVersion,
    };
  }
}

class SignatureVerificationResult {
  final bool isValid;
  final String? errorMessage;
  final DigitalSignature? signature;
  final Map<String, dynamic>? verificationData;
  final DateTime verifiedAt;
  final String verificationId;

  SignatureVerificationResult({
    required this.isValid,
    this.errorMessage,
    this.signature,
    this.verificationData,
    required this.verifiedAt,
    required this.verificationId,
  });

  Map<String, dynamic> toJson() {
    return {
      'isValid': isValid,
      'errorMessage': errorMessage,
      'signature': signature?.toJson(),
      'verificationData': verificationData,
      'verifiedAt': verifiedAt.toIso8601String(),
      'verificationId': verificationId,
    };
  }
}

class DigitalSignatureService {
  static const String _signaturesKey = 'digital_signatures';
  static const String _verificationsKey = 'signature_verifications';
  
  // Create a digital signature
  static Future<DigitalSignature> createDigitalSignature({
    required String signerId,
    required String signerName,
    required String signerEmail,
    required String documentId,
    required Uint8List signatureImageData,
    required Uint8List documentData,
    Map<String, dynamic>? metadata,
  }) async {
    // Generate key pair
    final keyPair = _generateKeyPair();
    
    // Create signature hash
    final signatureHash = _createSignatureHash(signatureImageData);
    
    // Create document hash
    final documentHash = _createDocumentHash(documentData);
    
    // Create digital signature
    final digitalSignature = DigitalSignature(
      id: _generateId(),
      signerId: signerId,
      signerName: signerName,
      signerEmail: signerEmail,
      documentId: documentId,
      signatureData: _bytesToBase64(signatureImageData),
      signatureHash: signatureHash,
      documentHash: documentHash,
      publicKey: keyPair['publicKey']!,
      privateKey: keyPair['privateKey']!,
      certificateId: _generateId(),
      timestamp: DateTime.now(),
      metadata: metadata ?? {},
    );

    // Save signature
    await _saveSignature(digitalSignature);
    
    return digitalSignature;
  }

  // Verify a digital signature
  static Future<SignatureVerificationResult> verifySignature({
    required String signatureId,
    required Uint8List documentData,
  }) async {
    try {
      final signature = await getSignatureById(signatureId);
      if (signature == null) {
        return SignatureVerificationResult(
          isValid: false,
          errorMessage: 'Signature not found',
          verifiedAt: DateTime.now(),
          verificationId: _generateId(),
        );
      }

      // Verify document hash
      final currentDocumentHash = _createDocumentHash(documentData);
      if (currentDocumentHash != signature.documentHash) {
        return SignatureVerificationResult(
          isValid: false,
          errorMessage: 'Document has been modified',
          signature: signature,
          verifiedAt: DateTime.now(),
          verificationId: _generateId(),
        );
      }

      // Verify signature integrity
      final signatureImageData = _base64ToBytes(signature.signatureData);
      final currentSignatureHash = _createSignatureHash(signatureImageData);
      if (currentSignatureHash != signature.signatureHash) {
        return SignatureVerificationResult(
          isValid: false,
          errorMessage: 'Signature has been tampered with',
          signature: signature,
          verifiedAt: DateTime.now(),
          verificationId: _generateId(),
        );
      }

      // Verify timestamp (signature should not be too old)
      final age = DateTime.now().difference(signature.timestamp);
      if (age.inDays > 365) {
        return SignatureVerificationResult(
          isValid: false,
          errorMessage: 'Signature has expired',
          signature: signature,
          verifiedAt: DateTime.now(),
          verificationId: _generateId(),
        );
      }

      // All verifications passed
      final verificationResult = SignatureVerificationResult(
        isValid: true,
        signature: signature,
        verificationData: signature.getVerificationData(),
        verifiedAt: DateTime.now(),
        verificationId: _generateId(),
      );

      // Save verification record
      await _saveVerification(verificationResult);
      
      return verificationResult;
    } catch (e) {
      return SignatureVerificationResult(
        isValid: false,
        errorMessage: 'Verification failed: $e',
        verifiedAt: DateTime.now(),
        verificationId: _generateId(),
      );
    }
  }

  // Get signature by ID
  static Future<DigitalSignature?> getSignatureById(String signatureId) async {
    final signatures = await getAllSignatures();
    try {
      return signatures.firstWhere((sig) => sig.id == signatureId);
    } catch (e) {
      return null;
    }
  }

  // Get all signatures
  static Future<List<DigitalSignature>> getAllSignatures() async {
    try {
      final jsonString = _getFromLocalStorage(_signaturesKey);
      if (jsonString != null && jsonString.isNotEmpty) {
        final List<dynamic> jsonList = jsonDecode(jsonString);
        return jsonList.map((json) => DigitalSignature.fromJson(json)).toList();
      }
    } catch (e) {
      print('Error loading signatures: $e');
    }
    
    return [];
  }

  // Get signatures by document
  static Future<List<DigitalSignature>> getSignaturesByDocument(String documentId) async {
    final allSignatures = await getAllSignatures();
    return allSignatures.where((sig) => sig.documentId == documentId).toList();
  }

  // Get signatures by signer
  static Future<List<DigitalSignature>> getSignaturesBySigner(String signerId) async {
    final allSignatures = await getAllSignatures();
    return allSignatures.where((sig) => sig.signerId == signerId).toList();
  }

  // Generate key pair (simplified RSA-like implementation)
  static Map<String, String> _generateKeyPair() {
    final random = Random.secure();
    final p = _generatePrime(random);
    final q = _generatePrime(random);
    final n = p * q;
    final phi = (p - 1) * (q - 1);
    final e = 65537; // Common public exponent
    final d = _modInverse(e, phi);
    
    return {
      'publicKey': _encodeKey(n, e),
      'privateKey': _encodeKey(n, d),
    };
  }

  // Generate prime number (simplified)
  static int _generatePrime(Random random) {
    while (true) {
      final candidate = random.nextInt(1000) + 1000;
      if (_isPrime(candidate)) {
        return candidate;
      }
    }
  }

  // Check if number is prime
  static bool _isPrime(int n) {
    if (n < 2) return false;
    if (n == 2) return true;
    if (n % 2 == 0) return false;
    
    for (int i = 3; i * i <= n; i += 2) {
      if (n % i == 0) return false;
    }
    return true;
  }

  // Modular inverse
  static int _modInverse(int a, int m) {
    a = a % m;
    for (int x = 1; x < m; x++) {
      if ((a * x) % m == 1) {
        return x;
      }
    }
    return 1;
  }

  // Encode key
  static String _encodeKey(int n, int exp) {
    final keyData = {'n': n, 'exp': exp};
    return base64Encode(utf8.encode(jsonEncode(keyData)));
  }

  // Decode key
  static Map<String, int> _decodeKey(String encodedKey) {
    final keyData = jsonDecode(utf8.decode(base64Decode(encodedKey)));
    return Map<String, int>.from(keyData);
  }

  // Create signature hash
  static String _createSignatureHash(Uint8List signatureData) {
    final digest = sha256.convert(signatureData);
    return digest.toString();
  }

  // Create document hash
  static String _createDocumentHash(Uint8List documentData) {
    final digest = sha256.convert(documentData);
    return digest.toString();
  }

  // Sign data with private key
  static String _signData(String data, String privateKey) {
    final key = _decodeKey(privateKey);
    final dataBytes = utf8.encode(data);
    final dataInt = _bytesToInt(dataBytes);
    final signature = _modPow(dataInt, key['exp']!, key['n']!);
    return signature.toString();
  }

  // Verify signature with public key
  static bool _verifySignature(String data, String signature, String publicKey) {
    try {
      final key = _decodeKey(publicKey);
      final dataBytes = utf8.encode(data);
      final dataInt = _bytesToInt(dataBytes);
      final signatureInt = int.parse(signature);
      final verification = _modPow(signatureInt, key['exp']!, key['n']!);
      return verification == dataInt;
    } catch (e) {
      return false;
    }
  }

  // Modular exponentiation
  static int _modPow(int base, int exp, int mod) {
    int result = 1;
    base = base % mod;
    while (exp > 0) {
      if (exp % 2 == 1) {
        result = (result * base) % mod;
      }
      exp = exp >> 1;
      base = (base * base) % mod;
    }
    return result;
  }

  // Convert bytes to integer
  static int _bytesToInt(Uint8List bytes) {
    int result = 0;
    for (int i = 0; i < bytes.length; i++) {
      result = (result << 8) + bytes[i];
    }
    return result;
  }

  // Convert integer to bytes
  static Uint8List _intToBytes(int value) {
    final bytes = <int>[];
    while (value > 0) {
      bytes.insert(0, value & 0xFF);
      value >>= 8;
    }
    return Uint8List.fromList(bytes);
  }

  // Convert bytes to base64
  static String _bytesToBase64(Uint8List bytes) {
    return html.window.btoa(String.fromCharCodes(bytes));
  }

  // Convert base64 to bytes
  static Uint8List _base64ToBytes(String base64) {
    final decoded = html.window.atob(base64);
    return Uint8List.fromList(decoded.codeUnits);
  }

  // Generate unique ID
  static String _generateId() {
    return DateTime.now().millisecondsSinceEpoch.toString() + 
           (DateTime.now().microsecond % 1000).toString();
  }

  // Save signature
  static Future<void> _saveSignature(DigitalSignature signature) async {
    final signatures = await getAllSignatures();
    signatures.add(signature);
    
    final jsonString = jsonEncode(signatures.map((s) => s.toJson()).toList());
    _saveToLocalStorage(_signaturesKey, jsonString);
  }

  // Save verification
  static Future<void> _saveVerification(SignatureVerificationResult verification) async {
    final verifications = await _getAllVerifications();
    verifications.add(verification);
    
    final jsonString = jsonEncode(verifications.map((v) => v.toJson()).toList());
    _saveToLocalStorage(_verificationsKey, jsonString);
  }

  // Get all verifications
  static Future<List<SignatureVerificationResult>> _getAllVerifications() async {
    try {
      final jsonString = _getFromLocalStorage(_verificationsKey);
      if (jsonString != null && jsonString.isNotEmpty) {
        final List<dynamic> jsonList = jsonDecode(jsonString);
        return jsonList.map((json) => SignatureVerificationResult(
          isValid: json['isValid'],
          errorMessage: json['errorMessage'],
          signature: json['signature'] != null ? DigitalSignature.fromJson(json['signature']) : null,
          verificationData: json['verificationData'] != null ? Map<String, dynamic>.from(json['verificationData']) : null,
          verifiedAt: DateTime.parse(json['verifiedAt']),
          verificationId: json['verificationId'],
        )).toList();
      }
    } catch (e) {
      print('Error loading verifications: $e');
    }
    
    return [];
  }

  // Get verification statistics
  static Future<Map<String, dynamic>> getVerificationStatistics() async {
    final verifications = await _getAllVerifications();
    final signatures = await getAllSignatures();
    
    return {
      'totalSignatures': signatures.length,
      'totalVerifications': verifications.length,
      'validVerifications': verifications.where((v) => v.isValid).length,
      'invalidVerifications': verifications.where((v) => !v.isValid).length,
      'verificationRate': verifications.isNotEmpty 
          ? (verifications.where((v) => v.isValid).length / verifications.length * 100).toStringAsFixed(1)
          : '0.0',
    };
  }

  // Generate signature report
  static Future<Map<String, dynamic>> generateSignatureReport(String signatureId) async {
    final signature = await getSignatureById(signatureId);
    if (signature == null) {
      throw Exception('Signature not found');
    }

    final verifications = await _getAllVerifications();
    final signatureVerifications = verifications.where((v) => v.signature?.id == signatureId).toList();

    return {
      'signature': signature.toJson(),
      'verificationCount': signatureVerifications.length,
      'lastVerification': signatureVerifications.isNotEmpty 
          ? signatureVerifications.last.verifiedAt.toIso8601String()
          : null,
      'verificationHistory': signatureVerifications.map((v) => v.toJson()).toList(),
      'reportGeneratedAt': DateTime.now().toIso8601String(),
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
