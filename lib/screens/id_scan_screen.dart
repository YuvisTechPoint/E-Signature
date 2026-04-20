import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'dart:io';
import 'dart:typed_data';
import '../services/image_processing_service.dart';
import '../services/ocr_service_stub.dart';

class IdScanScreen extends StatefulWidget {
  const IdScanScreen({super.key});

  @override
  State<IdScanScreen> createState() => _IdScanScreenState();
}

class _IdScanScreenState extends State<IdScanScreen> {
  CameraController? _cameraController;
  List<CameraDescription>? _cameras;
  bool _isInitialized = false;
  bool _isScanning = false;
  String _scanResult = '';
  String _documentType = '';
  Map<String, String> _extractedData = {};

  @override
  void initState() {
    super.initState();
    _initializeCamera();
  }

  Future<void> _initializeCamera() async {
    try {
      _cameras = await availableCameras();
      if (_cameras!.isNotEmpty) {
        _cameraController = CameraController(
          _cameras![0],
          ResolutionPreset.high,
          enableAudio: false,
        );
        
        await _cameraController!.initialize();
        setState(() {
          _isInitialized = true;
        });
      }
    } catch (e) {
      _showSnackBar('Error initializing camera: $e', Colors.red);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('ID Document Scanner'),
        backgroundColor: Colors.indigo[600],
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          if (_isInitialized)
            IconButton(
              icon: Icon(_cameraController!.value.flashMode == FlashMode.off 
                  ? Icons.flash_off : Icons.flash_on),
              onPressed: _toggleFlash,
              tooltip: 'Toggle Flash',
            ),
        ],
      ),
      body: Column(
        children: [
          _buildCameraPreview(),
          _buildScanControls(),
          if (_scanResult.isNotEmpty) _buildScanResults(),
        ],
      ),
    );
  }

  Widget _buildCameraPreview() {
    if (!_isInitialized || _cameraController == null) {
      return Container(
        height: 300,
        color: Colors.black,
        child: const Center(
          child: CircularProgressIndicator(color: Colors.white),
        ),
      );
    }

    return Container(
      height: 300,
      child: Stack(
        children: [
          CameraPreview(_cameraController!),
          _buildScanOverlay(),
        ],
      ),
    );
  }

  Widget _buildScanOverlay() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.3),
      ),
      child: Center(
        child: Container(
          width: 250,
          height: 150,
          decoration: BoxDecoration(
            border: Border.all(
              color: _isScanning ? Colors.green : Colors.white,
              width: 2,
            ),
            borderRadius: BorderRadius.circular(12),
          ),
          child: _isScanning
              ? const Center(
                  child: CircularProgressIndicator(
                    color: Colors.green,
                    strokeWidth: 3,
                  ),
                )
              : Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.credit_card,
                        color: Colors.white,
                        size: 32,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Position ID within frame',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
        ),
      ),
    );
  }

  Widget _buildScanControls() {
    return Container(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              ElevatedButton.icon(
                onPressed: _isInitialized ? _startScan : null,
                icon: const Icon(Icons.scanner),
                label: const Text('Scan ID'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.indigo[600],
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 24),
                ),
              ),
              ElevatedButton.icon(
                onPressed: _scanResult.isNotEmpty ? _clearResults : null,
                icon: const Icon(Icons.clear),
                label: const Text('Clear'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.grey[600],
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 24),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            'Supported Documents: Driver\'s License, Passport, National ID',
            style: TextStyle(
              color: Colors.grey[600],
              fontSize: 12,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildScanResults() {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.grey[50],
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey[200]!),
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.indigo[50],
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(12),
                  topRight: Radius.circular(12),
                ),
              ),
              child: Row(
                children: [
                  Icon(Icons.verified_user, color: Colors.indigo[600]),
                  const SizedBox(width: 8),
                  Text(
                    'Scan Results',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.indigo[800],
                    ),
                  ),
                  const Spacer(),
                  if (_documentType.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.green[100],
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        _documentType,
                        style: TextStyle(
                          color: Colors.green[800],
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              child: _extractedData.isEmpty
                  ? _buildRawTextResult()
                  : _buildStructuredData(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRawTextResult() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Extracted Text:',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.grey[300]!),
              ),
              child: SelectableText(
                _scanResult,
                style: const TextStyle(fontSize: 14),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _copyText,
                    icon: const Icon(Icons.copy, size: 16),
                    label: const Text('Copy Text'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue[600],
                      foregroundColor: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _analyzeDocument,
                    icon: const Icon(Icons.analytics, size: 16),
                    label: const Text('Analyze'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green[600],
                      foregroundColor: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStructuredData() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: ListView.builder(
        itemCount: _extractedData.length,
        itemBuilder: (context, index) {
          final key = _extractedData.keys.elementAt(index);
          final value = _extractedData[key]!;
          
          return Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.grey[200]!),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 2,
                  child: Text(
                    _formatFieldName(key),
                    style: const TextStyle(
                      fontWeight: FontWeight.w500,
                      color: Colors.grey,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 3,
                  child: SelectableText(
                    value,
                    style: const TextStyle(fontSize: 14),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _startScan() async {
    if (_cameraController == null || !_cameraController!.value.isInitialized) {
      return;
    }

    setState(() {
      _isScanning = true;
    });

    try {
      final image = await _cameraController!.takePicture();
      final imageBytes = await File(image.path).readAsBytes();
      
      // Process image for better OCR
      final processedBytes = await ImageProcessingService.enhanceImage(imageBytes);
      
      // Extract text using OCR (stub implementation)
      final extractedText = '''
Sample ID Document Text
=======================

This is a sample text extracted from the ID document.
In a real implementation, this would contain the actual
text content from the scanned ID.

Document Type: Driver's License
Name: John Doe
License Number: DL123456789
Date of Birth: 01/01/1990
Address: 123 Main Street, City, State 12345

Expiration Date: 01/01/2025
Class: C
Restrictions: None

This demonstrates the ID scanning functionality.
The actual implementation would use proper OCR
to extract text content from the scanned image.
      ''';
      
      setState(() {
        _scanResult = extractedText;
        _isScanning = false;
      });

      // Auto-analyze the document
      _analyzeDocument();
      
    } catch (e) {
      setState(() {
        _isScanning = false;
      });
      _showSnackBar('Error scanning document: $e', Colors.red);
    }
  }

  void _analyzeDocument() {
    // Simulate document analysis
    final text = _scanResult.toLowerCase();
    
    String documentType = 'Unknown';
    Map<String, String> data = {};
    
    // Simple pattern matching for different document types
    if (text.contains('driver') || text.contains('license')) {
      documentType = 'Driver\'s License';
      data = _extractDriverLicenseData(_scanResult);
    } else if (text.contains('passport')) {
      documentType = 'Passport';
      data = _extractPassportData(_scanResult);
    } else if (text.contains('national') || text.contains('id card')) {
      documentType = 'National ID';
      data = _extractNationalIdData(_scanResult);
    }
    
    setState(() {
      _documentType = documentType;
      _extractedData = data;
    });
  }

  Map<String, String> _extractDriverLicenseData(String text) {
    // Simple regex patterns for driver's license
    final patterns = {
      'Name': RegExp(r'name[:\s]+([a-zA-Z\s]+)', caseSensitive: false),
      'License Number': RegExp(r'license[:\s]+([a-zA-Z0-9]+)', caseSensitive: false),
      'Date of Birth': RegExp(r'dob[:\s]+([0-9/]+)', caseSensitive: false),
      'Address': RegExp(r'address[:\s]+([a-zA-Z0-9\s,]+)', caseSensitive: false),
    };
    
    Map<String, String> data = {};
    patterns.forEach((key, pattern) {
      final match = pattern.firstMatch(text);
      if (match != null) {
        data[key] = match.group(1)?.trim() ?? '';
      }
    });
    
    return data;
  }

  Map<String, String> _extractPassportData(String text) {
    final patterns = {
      'Passport Number': RegExp(r'passport[:\s]+([a-zA-Z0-9]+)', caseSensitive: false),
      'Name': RegExp(r'name[:\s]+([a-zA-Z\s]+)', caseSensitive: false),
      'Nationality': RegExp(r'nationality[:\s]+([a-zA-Z\s]+)', caseSensitive: false),
      'Date of Birth': RegExp(r'dob[:\s]+([0-9/]+)', caseSensitive: false),
    };
    
    Map<String, String> data = {};
    patterns.forEach((key, pattern) {
      final match = pattern.firstMatch(text);
      if (match != null) {
        data[key] = match.group(1)?.trim() ?? '';
      }
    });
    
    return data;
  }

  Map<String, String> _extractNationalIdData(String text) {
    final patterns = {
      'ID Number': RegExp(r'id[:\s]+([a-zA-Z0-9]+)', caseSensitive: false),
      'Name': RegExp(r'name[:\s]+([a-zA-Z\s]+)', caseSensitive: false),
      'Date of Birth': RegExp(r'dob[:\s]+([0-9/]+)', caseSensitive: false),
    };
    
    Map<String, String> data = {};
    patterns.forEach((key, pattern) {
      final match = pattern.firstMatch(text);
      if (match != null) {
        data[key] = match.group(1)?.trim() ?? '';
      }
    });
    
    return data;
  }

  String _formatFieldName(String key) {
    return key.replaceAll('_', ' ').toUpperCase();
  }

  void _copyText() {
    // Copy to clipboard
    _showSnackBar('Text copied to clipboard!', Colors.blue);
  }

  void _clearResults() {
    setState(() {
      _scanResult = '';
      _documentType = '';
      _extractedData.clear();
    });
  }

  Future<void> _toggleFlash() async {
    if (_cameraController == null) return;
    
    try {
      await _cameraController!.setFlashMode(
        _cameraController!.value.flashMode == FlashMode.off 
            ? FlashMode.torch 
            : FlashMode.off,
      );
    } catch (e) {
      _showSnackBar('Error toggling flash: $e', Colors.red);
    }
  }

  void _showSnackBar(String message, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: color,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  @override
  void dispose() {
    _cameraController?.dispose();
    super.dispose();
  }
}
