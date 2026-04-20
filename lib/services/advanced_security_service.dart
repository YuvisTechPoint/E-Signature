import 'dart:convert';
import 'dart:typed_data';
import 'dart:math';
import 'package:crypto/crypto.dart';
import 'package:universal_html/html.dart' as html;

class AdvancedSecurityService {
  static const String _storageKey = 'security_settings';
  static const String _certificatesKey = 'digital_certificates';
  static const String _encryptionKeysKey = 'encryption_keys';

  /// Generate RSA key pair for digital signatures
  static Future<Map<String, String>> generateRSAKeyPair({int keySize = 2048}) async {
    try {
      // In a real implementation, you would use a proper RSA library
      // For demo purposes, we'll generate simulated keys
      final random = Random.secure();
      final privateKey = _generateSimulatedPrivateKey(keySize, random);
      final publicKey = _generateSimulatedPublicKey(keySize, random);
      
      return {
        'privateKey': privateKey,
        'publicKey': publicKey,
        'keySize': keySize.toString(),
        'algorithm': 'RSA',
        'createdAt': DateTime.now().toIso8601String(),
      };
    } catch (e) {
      print('Error generating RSA key pair: $e');
      rethrow;
    }
  }

  /// Generate ECDSA key pair for digital signatures
  static Future<Map<String, String>> generateECDSAKeyPair({String curve = 'P-256'}) async {
    try {
      final random = Random.secure();
      final privateKey = _generateSimulatedECDSAKey(curve, random);
      final publicKey = _generateSimulatedECDSAKey(curve, random);
      
      return {
        'privateKey': privateKey,
        'publicKey': publicKey,
        'curve': curve,
        'algorithm': 'ECDSA',
        'createdAt': DateTime.now().toIso8601String(),
      };
    } catch (e) {
      print('Error generating ECDSA key pair: $e');
      rethrow;
    }
  }

  /// Create digital certificate
  static Future<DigitalCertificate> createDigitalCertificate({
    required String subjectName,
    required String subjectEmail,
    required String publicKey,
    required String privateKey,
    int validityDays = 365,
    String issuerName = 'E-Signature CA',
  }) async {
    try {
      final now = DateTime.now();
      final validFrom = now;
      final validTo = now.add(Duration(days: validityDays));
      
      final certificate = DigitalCertificate(
        id: _generateId(),
        subjectName: subjectName,
        subjectEmail: subjectEmail,
        issuerName: issuerName,
        publicKey: publicKey,
        privateKey: privateKey,
        validFrom: validFrom,
        validTo: validTo,
        serialNumber: _generateSerialNumber(),
        algorithm: 'RSA-SHA256',
        status: 'valid',
        createdAt: now,
      );

      await _storeCertificate(certificate);
      return certificate;
    } catch (e) {
      print('Error creating digital certificate: $e');
      rethrow;
    }
  }

  /// Sign data with private key
  static Future<String> signData({
    required String data,
    required String privateKey,
    String algorithm = 'RSA-SHA256',
  }) async {
    try {
      // In a real implementation, you would use proper cryptographic libraries
      // For demo purposes, we'll create a simulated signature
      final hash = sha256.convert(utf8.encode(data)).toString();
      final signature = _generateSimulatedSignature(hash, privateKey);
      
      return signature;
    } catch (e) {
      print('Error signing data: $e');
      rethrow;
    }
  }

  /// Verify signature with public key
  static Future<bool> verifySignature({
    required String data,
    required String signature,
    required String publicKey,
    String algorithm = 'RSA-SHA256',
  }) async {
    try {
      // In a real implementation, you would use proper cryptographic verification
      // For demo purposes, we'll simulate verification
      final hash = sha256.convert(utf8.encode(data)).toString();
      final expectedSignature = _generateSimulatedSignature(hash, publicKey);
      
      return signature == expectedSignature;
    } catch (e) {
      print('Error verifying signature: $e');
      return false;
    }
  }

  /// Encrypt data with AES
  static Future<EncryptedData> encryptData({
    required String data,
    String? password,
    String algorithm = 'AES-256-GCM',
  }) async {
    try {
      final key = password != null 
          ? _deriveKeyFromPassword(password)
          : _generateRandomKey();
      
      // In a real implementation, you would use proper AES encryption
      // For demo purposes, we'll simulate encryption
      final encryptedData = _simulateAESEncryption(data, key);
      final iv = _generateRandomIV();
      
      return EncryptedData(
        data: encryptedData,
        key: key,
        iv: iv,
        algorithm: algorithm,
        encryptedAt: DateTime.now(),
      );
    } catch (e) {
      print('Error encrypting data: $e');
      rethrow;
    }
  }

  /// Decrypt data with AES
  static Future<String> decryptData({
    required EncryptedData encryptedData,
    String? password,
  }) async {
    try {
      final key = password != null 
          ? _deriveKeyFromPassword(password)
          : encryptedData.key;
      
      // In a real implementation, you would use proper AES decryption
      // For demo purposes, we'll simulate decryption
      final decryptedData = _simulateAESDecryption(encryptedData.data, key);
      
      return decryptedData;
    } catch (e) {
      print('Error decrypting data: $e');
      rethrow;
    }
  }

  /// Generate secure random password
  static String generateSecurePassword({
    int length = 16,
    bool includeUppercase = true,
    bool includeLowercase = true,
    bool includeNumbers = true,
    bool includeSymbols = true,
  }) {
    const uppercase = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ';
    const lowercase = 'abcdefghijklmnopqrstuvwxyz';
    const numbers = '0123456789';
    const symbols = '!@#\$%^&*()_+-=[]{}|;:,.<>?';
    
    String chars = '';
    if (includeUppercase) chars += uppercase;
    if (includeLowercase) chars += lowercase;
    if (includeNumbers) chars += numbers;
    if (includeSymbols) chars += symbols;
    
    final random = Random.secure();
    return List.generate(length, (index) => chars[random.nextInt(chars.length)]).join();
  }

  /// Hash password with salt
  static String hashPassword(String password, {String? salt}) {
    final actualSalt = salt ?? _generateSalt();
    final saltedPassword = password + actualSalt;
    final hash = sha256.convert(utf8.encode(saltedPassword)).toString();
    return '$hash:$actualSalt';
  }

  /// Verify password hash
  static bool verifyPassword(String password, String hashedPassword) {
    try {
      final parts = hashedPassword.split(':');
      if (parts.length != 2) return false;
      
      final hash = parts[0];
      final salt = parts[1];
      final expectedHash = hashPassword(password, salt: salt).split(':')[0];
      
      return hash == expectedHash;
    } catch (e) {
      return false;
    }
  }

  /// Generate secure token
  static String generateSecureToken({int length = 32}) {
    const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789';
    final random = Random.secure();
    return List.generate(length, (index) => chars[random.nextInt(chars.length)]).join();
  }

  /// Create secure session
  static Future<SecureSession> createSecureSession({
    required String userId,
    required String userEmail,
    int expirationMinutes = 60,
  }) async {
    try {
      final sessionId = generateSecureToken(length: 64);
      final sessionKey = generateSecureToken(length: 32);
      final expiresAt = DateTime.now().add(Duration(minutes: expirationMinutes));
      
      final session = SecureSession(
        id: sessionId,
        userId: userId,
        userEmail: userEmail,
        sessionKey: sessionKey,
        createdAt: DateTime.now(),
        expiresAt: expiresAt,
        isActive: true,
      );

      await _storeSession(session);
      return session;
    } catch (e) {
      print('Error creating secure session: $e');
      rethrow;
    }
  }

  /// Validate secure session
  static Future<bool> validateSecureSession(String sessionId) async {
    try {
      final session = await _getSession(sessionId);
      if (session == null) return false;
      
      final now = DateTime.now();
      if (now.isAfter(session.expiresAt) || !session.isActive) {
        return false;
      }
      
      return true;
    } catch (e) {
      print('Error validating session: $e');
      return false;
    }
  }

  /// Revoke secure session
  static Future<void> revokeSecureSession(String sessionId) async {
    try {
      final session = await _getSession(sessionId);
      if (session != null) {
        final revokedSession = SecureSession(
          id: session.id,
          userId: session.userId,
          userEmail: session.userEmail,
          sessionKey: session.sessionKey,
          createdAt: session.createdAt,
          expiresAt: session.expiresAt,
          isActive: false,
        );
        await _storeSession(revokedSession);
      }
    } catch (e) {
      print('Error revoking session: $e');
    }
  }

  /// Get security settings
  static Future<SecuritySettings> getSecuritySettings() async {
    try {
      final settingsJson = html.window.localStorage[_storageKey];
      if (settingsJson != null) {
        final data = jsonDecode(settingsJson);
        return SecuritySettings.fromJson(data);
      }
    } catch (e) {
      print('Error loading security settings: $e');
    }

    return SecuritySettings.defaultSettings();
  }

  /// Update security settings
  static Future<void> updateSecuritySettings(SecuritySettings settings) async {
    try {
      html.window.localStorage[_storageKey] = jsonEncode(settings.toJson());
    } catch (e) {
      print('Error updating security settings: $e');
      rethrow;
    }
  }

  /// Get all certificates
  static Future<List<DigitalCertificate>> getAllCertificates() async {
    try {
      final certificatesJson = html.window.localStorage[_certificatesKey];
      if (certificatesJson != null) {
        final data = jsonDecode(certificatesJson);
        return (data as List).map((json) => DigitalCertificate.fromJson(json)).toList();
      }
    } catch (e) {
      print('Error loading certificates: $e');
    }

    return [];
  }

  /// Store certificate
  static Future<void> _storeCertificate(DigitalCertificate certificate) async {
    try {
      final certificates = await getAllCertificates();
      certificates.add(certificate);
      html.window.localStorage[_certificatesKey] = jsonEncode(
        certificates.map((c) => c.toJson()).toList()
      );
    } catch (e) {
      print('Error storing certificate: $e');
    }
  }

  /// Store session
  static Future<void> _storeSession(SecureSession session) async {
    try {
      final sessionsKey = 'secure_sessions';
      final sessionsJson = html.window.localStorage[sessionsKey] ?? '{}';
      final sessions = Map<String, dynamic>.from(jsonDecode(sessionsJson));
      sessions[session.id] = session.toJson();
      html.window.localStorage[sessionsKey] = jsonEncode(sessions);
    } catch (e) {
      print('Error storing session: $e');
    }
  }

  /// Get session
  static Future<SecureSession?> _getSession(String sessionId) async {
    try {
      final sessionsKey = 'secure_sessions';
      final sessionsJson = html.window.localStorage[sessionsKey] ?? '{}';
      final sessions = Map<String, dynamic>.from(jsonDecode(sessionsJson));
      final sessionData = sessions[sessionId];
      
      if (sessionData != null) {
        return SecureSession.fromJson(sessionData);
      }
    } catch (e) {
      print('Error getting session: $e');
    }

    return null;
  }

  /// Generate simulated private key
  static String _generateSimulatedPrivateKey(int keySize, Random random) {
    final keyData = List.generate(keySize ~/ 8, (index) => random.nextInt(256));
    return base64Encode(keyData);
  }

  /// Generate simulated public key
  static String _generateSimulatedPublicKey(int keySize, Random random) {
    final keyData = List.generate(keySize ~/ 8, (index) => random.nextInt(256));
    return base64Encode(keyData);
  }

  /// Generate simulated ECDSA key
  static String _generateSimulatedECDSAKey(String curve, Random random) {
    final keySize = curve == 'P-256' ? 32 : 48;
    final keyData = List.generate(keySize, (index) => random.nextInt(256));
    return base64Encode(keyData);
  }

  /// Generate simulated signature
  static String _generateSimulatedSignature(String hash, String key) {
    final combined = hash + key;
    final signature = sha256.convert(utf8.encode(combined)).toString();
    return signature;
  }

  /// Simulate AES encryption
  static String _simulateAESEncryption(String data, String key) {
    // In a real implementation, you would use proper AES encryption
    final combined = data + key;
    return base64Encode(utf8.encode(combined));
  }

  /// Simulate AES decryption
  static String _simulateAESDecryption(String encryptedData, String key) {
    // In a real implementation, you would use proper AES decryption
    final decoded = utf8.decode(base64Decode(encryptedData));
    return decoded.replaceAll(key, '');
  }

  /// Generate random key
  static String _generateRandomKey() {
    final random = Random.secure();
    final key = List.generate(32, (index) => random.nextInt(256));
    return base64Encode(key);
  }

  /// Generate random IV
  static String _generateRandomIV() {
    final random = Random.secure();
    final iv = List.generate(16, (index) => random.nextInt(256));
    return base64Encode(iv);
  }

  /// Derive key from password
  static String _deriveKeyFromPassword(String password) {
    final hash = sha256.convert(utf8.encode(password)).toString();
    return hash.substring(0, 32);
  }

  /// Generate salt
  static String _generateSalt() {
    final random = Random.secure();
    final salt = List.generate(16, (index) => random.nextInt(256));
    return base64Encode(salt);
  }

  /// Generate ID
  static String _generateId() {
    final random = Random.secure();
    final id = List.generate(16, (index) => random.nextInt(256));
    return base64Encode(id);
  }

  /// Generate serial number
  static String _generateSerialNumber() {
    final random = Random.secure();
    final serial = List.generate(8, (index) => random.nextInt(256));
    return base64Encode(serial);
  }
}

// Data Models

class DigitalCertificate {
  final String id;
  final String subjectName;
  final String subjectEmail;
  final String issuerName;
  final String publicKey;
  final String privateKey;
  final DateTime validFrom;
  final DateTime validTo;
  final String serialNumber;
  final String algorithm;
  final String status;
  final DateTime createdAt;

  DigitalCertificate({
    required this.id,
    required this.subjectName,
    required this.subjectEmail,
    required this.issuerName,
    required this.publicKey,
    required this.privateKey,
    required this.validFrom,
    required this.validTo,
    required this.serialNumber,
    required this.algorithm,
    required this.status,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'subjectName': subjectName,
      'subjectEmail': subjectEmail,
      'issuerName': issuerName,
      'publicKey': publicKey,
      'privateKey': privateKey,
      'validFrom': validFrom.toIso8601String(),
      'validTo': validTo.toIso8601String(),
      'serialNumber': serialNumber,
      'algorithm': algorithm,
      'status': status,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory DigitalCertificate.fromJson(Map<String, dynamic> json) {
    return DigitalCertificate(
      id: json['id'],
      subjectName: json['subjectName'],
      subjectEmail: json['subjectEmail'],
      issuerName: json['issuerName'],
      publicKey: json['publicKey'],
      privateKey: json['privateKey'],
      validFrom: DateTime.parse(json['validFrom']),
      validTo: DateTime.parse(json['validTo']),
      serialNumber: json['serialNumber'],
      algorithm: json['algorithm'],
      status: json['status'],
      createdAt: DateTime.parse(json['createdAt']),
    );
  }

  bool get isValid {
    final now = DateTime.now();
    return now.isAfter(validFrom) && now.isBefore(validTo) && status == 'valid';
  }

  int get daysUntilExpiry {
    final now = DateTime.now();
    return validTo.difference(now).inDays;
  }
}

class EncryptedData {
  final String data;
  final String key;
  final String iv;
  final String algorithm;
  final DateTime encryptedAt;

  EncryptedData({
    required this.data,
    required this.key,
    required this.iv,
    required this.algorithm,
    required this.encryptedAt,
  });

  Map<String, dynamic> toJson() {
    return {
      'data': data,
      'key': key,
      'iv': iv,
      'algorithm': algorithm,
      'encryptedAt': encryptedAt.toIso8601String(),
    };
  }

  factory EncryptedData.fromJson(Map<String, dynamic> json) {
    return EncryptedData(
      data: json['data'],
      key: json['key'],
      iv: json['iv'],
      algorithm: json['algorithm'],
      encryptedAt: DateTime.parse(json['encryptedAt']),
    );
  }
}

class SecureSession {
  final String id;
  final String userId;
  final String userEmail;
  final String sessionKey;
  final DateTime createdAt;
  final DateTime expiresAt;
  final bool isActive;

  SecureSession({
    required this.id,
    required this.userId,
    required this.userEmail,
    required this.sessionKey,
    required this.createdAt,
    required this.expiresAt,
    required this.isActive,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'userId': userId,
      'userEmail': userEmail,
      'sessionKey': sessionKey,
      'createdAt': createdAt.toIso8601String(),
      'expiresAt': expiresAt.toIso8601String(),
      'isActive': isActive,
    };
  }

  factory SecureSession.fromJson(Map<String, dynamic> json) {
    return SecureSession(
      id: json['id'],
      userId: json['userId'],
      userEmail: json['userEmail'],
      sessionKey: json['sessionKey'],
      createdAt: DateTime.parse(json['createdAt']),
      expiresAt: DateTime.parse(json['expiresAt']),
      isActive: json['isActive'],
    );
  }

  bool get isExpired {
    return DateTime.now().isAfter(expiresAt);
  }
}

class SecuritySettings {
  final bool requirePassword;
  final bool enableBiometric;
  final bool enableTwoFactor;
  final int sessionTimeoutMinutes;
  final bool enableEncryption;
  final String encryptionAlgorithm;
  final bool enableAuditLog;
  final bool enableAutoLock;
  final int autoLockMinutes;

  SecuritySettings({
    required this.requirePassword,
    required this.enableBiometric,
    required this.enableTwoFactor,
    required this.sessionTimeoutMinutes,
    required this.enableEncryption,
    required this.encryptionAlgorithm,
    required this.enableAuditLog,
    required this.enableAutoLock,
    required this.autoLockMinutes,
  });

  factory SecuritySettings.defaultSettings() {
    return SecuritySettings(
      requirePassword: true,
      enableBiometric: false,
      enableTwoFactor: false,
      sessionTimeoutMinutes: 60,
      enableEncryption: true,
      encryptionAlgorithm: 'AES-256-GCM',
      enableAuditLog: true,
      enableAutoLock: true,
      autoLockMinutes: 15,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'requirePassword': requirePassword,
      'enableBiometric': enableBiometric,
      'enableTwoFactor': enableTwoFactor,
      'sessionTimeoutMinutes': sessionTimeoutMinutes,
      'enableEncryption': enableEncryption,
      'encryptionAlgorithm': encryptionAlgorithm,
      'enableAuditLog': enableAuditLog,
      'enableAutoLock': enableAutoLock,
      'autoLockMinutes': autoLockMinutes,
    };
  }

  factory SecuritySettings.fromJson(Map<String, dynamic> json) {
    return SecuritySettings(
      requirePassword: json['requirePassword'] ?? true,
      enableBiometric: json['enableBiometric'] ?? false,
      enableTwoFactor: json['enableTwoFactor'] ?? false,
      sessionTimeoutMinutes: json['sessionTimeoutMinutes'] ?? 60,
      enableEncryption: json['enableEncryption'] ?? true,
      encryptionAlgorithm: json['encryptionAlgorithm'] ?? 'AES-256-GCM',
      enableAuditLog: json['enableAuditLog'] ?? true,
      enableAutoLock: json['enableAutoLock'] ?? true,
      autoLockMinutes: json['autoLockMinutes'] ?? 15,
    );
  }

  SecuritySettings copyWith({
    bool? requirePassword,
    bool? enableBiometric,
    bool? enableTwoFactor,
    int? sessionTimeoutMinutes,
    bool? enableEncryption,
    String? encryptionAlgorithm,
    bool? enableAuditLog,
    bool? enableAutoLock,
    int? autoLockMinutes,
  }) {
    return SecuritySettings(
      requirePassword: requirePassword ?? this.requirePassword,
      enableBiometric: enableBiometric ?? this.enableBiometric,
      enableTwoFactor: enableTwoFactor ?? this.enableTwoFactor,
      sessionTimeoutMinutes: sessionTimeoutMinutes ?? this.sessionTimeoutMinutes,
      enableEncryption: enableEncryption ?? this.enableEncryption,
      encryptionAlgorithm: encryptionAlgorithm ?? this.encryptionAlgorithm,
      enableAuditLog: enableAuditLog ?? this.enableAuditLog,
      enableAutoLock: enableAutoLock ?? this.enableAutoLock,
      autoLockMinutes: autoLockMinutes ?? this.autoLockMinutes,
    );
  }
}
