import 'dart:convert';
import 'dart:typed_data';
import 'package:universal_html/html.dart' as html;
import '../models/signature.dart';

class SignatureService {
  static const String _storageKey = 'signature_library';
  
  // Get all signatures from storage
  static Future<SignatureLibrary> getSignatureLibrary() async {
    try {
      final jsonString = _getFromLocalStorage(_storageKey);
      if (jsonString != null && jsonString.isNotEmpty) {
        final json = jsonDecode(jsonString);
        return SignatureLibrary.fromJson(json);
      }
    } catch (e) {
      print('Error loading signature library: $e');
    }
    
    return SignatureLibrary(signatures: []);
  }

  // Save signature to library
  static Future<void> saveSignature(Signature signature) async {
    final library = await getSignatureLibrary();
    final updatedSignatures = List<Signature>.from(library.signatures);
    
    // Remove existing signature with same ID
    updatedSignatures.removeWhere((s) => s.id == signature.id);
    
    // Add new signature
    updatedSignatures.add(signature);
    
    // Update library
    final updatedLibrary = SignatureLibrary(
      signatures: updatedSignatures,
      defaultSignatureId: library.defaultSignatureId,
    );
    
    await _saveSignatureLibrary(updatedLibrary);
  }

  // Delete signature from library
  static Future<void> deleteSignature(String signatureId) async {
    final library = await getSignatureLibrary();
    final updatedSignatures = library.signatures
        .where((s) => s.id != signatureId)
        .toList();
    
    final updatedLibrary = SignatureLibrary(
      signatures: updatedSignatures,
      defaultSignatureId: library.defaultSignatureId == signatureId 
          ? null 
          : library.defaultSignatureId,
    );
    
    await _saveSignatureLibrary(updatedLibrary);
  }

  // Set default signature
  static Future<void> setDefaultSignature(String signatureId) async {
    final library = await getSignatureLibrary();
    final updatedLibrary = SignatureLibrary(
      signatures: library.signatures,
      defaultSignatureId: signatureId,
    );
    
    await _saveSignatureLibrary(updatedLibrary);
  }

  // Create signature from canvas data
  static Future<Signature> createSignatureFromCanvas({
    required String name,
    required SignatureType type,
    required Uint8List imageData,
  }) async {
    final base64 = _bytesToBase64(imageData);
    final dataUrl = 'data:image/png;base64,$base64';
    
    final signature = Signature(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      name: name,
      type: type,
      dataUrl: dataUrl,
      createdAt: DateTime.now(),
      lastUsed: DateTime.now(),
    );
    
    await saveSignature(signature);
    return signature;
  }

  // Generate AI suggested signatures
  static Future<List<Signature>> generateAISignatures(String name) async {
    final signatures = <Signature>[];
    
    // Generate different signature styles based on name
    final styles = _generateSignatureStyles(name);
    
    for (int i = 0; i < styles.length; i++) {
      final style = styles[i];
      final signature = Signature(
        id: '${DateTime.now().millisecondsSinceEpoch}_$i',
        name: '${name} - Style ${i + 1}',
        type: SignatureType.personal,
        dataUrl: style,
        createdAt: DateTime.now(),
        lastUsed: DateTime.now(),
      );
      signatures.add(signature);
    }
    
    return signatures;
  }

  // Generate signature styles based on name
  static List<String> _generateSignatureStyles(String name) {
    final styles = <String>[];
    
    // Style 1: Simple cursive
    styles.add(_createTextSignature(name, 'cursive', 24));
    
    // Style 2: Bold signature
    styles.add(_createTextSignature(name, 'bold', 20));
    
    // Style 3: Elegant script
    styles.add(_createTextSignature(name, 'script', 22));
    
    return styles;
  }

  // Create text-based signature (placeholder for AI generation)
  static String _createTextSignature(String name, String style, double size) {
    // This is a simplified version - in a real app, you'd use canvas to draw
    // or integrate with an AI service to generate handwritten-style signatures
    final encoded = base64Encode(utf8.encode(name));
    return 'data:text/plain;base64,$encoded';
  }

  // Convert bytes to base64
  static String _bytesToBase64(Uint8List bytes) {
    return html.window.btoa(String.fromCharCodes(bytes));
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

  static Future<void> _saveSignatureLibrary(SignatureLibrary library) async {
    final jsonString = jsonEncode(library.toJson());
    _saveToLocalStorage(_storageKey, jsonString);
  }
}
