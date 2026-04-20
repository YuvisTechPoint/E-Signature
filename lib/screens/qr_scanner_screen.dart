import 'package:flutter/material.dart';
// import 'package:qr_code_scanner/qr_code_scanner.dart'; // Disabled due to namespace issues
import 'dart:io';
import '../services/qr_code_service.dart';

class QRScannerScreen extends StatefulWidget {
  const QRScannerScreen({super.key});

  @override
  State<QRScannerScreen> createState() => _QRScannerScreenState();
}

class _QRScannerScreenState extends State<QRScannerScreen> {
  // QR Scanner disabled due to namespace issues
  bool _isScanning = false;
  String _scanResult = '';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('QR Code Scanner'),
        backgroundColor: Colors.blue[600],
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.info_outline),
            onPressed: _showInfo,
            tooltip: 'Info',
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            flex: 4,
            child: Container(
              margin: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.grey[300]!),
              ),
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.qr_code_scanner,
                      size: 80,
                      color: Colors.grey[400],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'QR Scanner Temporarily Disabled',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.grey[600],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Due to compatibility issues with the current build configuration, the QR scanner is temporarily disabled.',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey[500],
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton.icon(
                      onPressed: _simulateQRScan,
                      icon: const Icon(Icons.sim_card),
                      label: const Text('Simulate QR Scan'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue[600],
                        foregroundColor: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Expanded(
            flex: 1,
            child: Container(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  if (_scanResult.isNotEmpty) ...[
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.green[50],
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.green[200]!),
                      ),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Icon(Icons.check_circle, color: Colors.green[600]),
                              const SizedBox(width: 8),
                              const Text(
                                'QR Code Detected!',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.green,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _scanResult,
                            style: const TextStyle(fontSize: 14),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: _copyToClipboard,
                            icon: const Icon(Icons.copy),
                            label: const Text('Copy'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.blue[600],
                              foregroundColor: Colors.white,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: _openInBrowser,
                            icon: const Icon(Icons.open_in_browser),
                            label: const Text('Open'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.green[600],
                              foregroundColor: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ] else ...[
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.blue[50],
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.blue[200]!),
                      ),
                      child: Column(
                        children: [
                          Icon(
                            Icons.qr_code,
                            size: 48,
                            color: Colors.blue[600],
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'QR Code Scanner',
                            style: TextStyle(
                              fontSize: 16,
                              color: Colors.blue[800],
                              fontWeight: FontWeight.w500,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Use the simulate button to test QR code functionality',
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.blue[600],
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _simulateQRScan() {
    // Simulate QR code scanning with sample data
    final sampleCodes = [
      'https://www.example.com',
      'tel:+1234567890',
      'mailto:test@example.com',
      'WIFI:T:WPA;S:MyNetwork;P:password123;;',
      'Hello, this is a sample QR code!',
    ];
    
    final randomCode = sampleCodes[DateTime.now().millisecond % sampleCodes.length];
    
    setState(() {
      _scanResult = randomCode;
    });
    
    _handleQRCode(randomCode);
  }

  void _showInfo() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('QR Scanner Info'),
        content: const Text(
          'The QR scanner is temporarily disabled due to compatibility issues with the current build configuration. '
          'You can use the simulate button to test the QR code processing functionality.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _handleQRCode(String code) {
    // Analyze QR code type and provide appropriate actions
    if (code.startsWith('http://') || code.startsWith('https://')) {
      // URL detected
      _showSnackBar('URL detected: $code', Colors.blue);
    } else if (code.startsWith('tel:')) {
      // Phone number detected
      _showSnackBar('Phone number detected: ${code.substring(4)}', Colors.green);
    } else if (code.startsWith('mailto:')) {
      // Email detected
      _showSnackBar('Email detected: ${code.substring(7)}', Colors.orange);
    } else if (code.startsWith('WIFI:')) {
      // WiFi credentials detected
      _showSnackBar('WiFi credentials detected', Colors.purple);
    } else {
      // Plain text
      _showSnackBar('Text detected: $code', Colors.grey[600]!);
    }
  }

  void _copyToClipboard() async {
    if (_scanResult.isNotEmpty) {
      await QRCodeService.copyToClipboard(_scanResult);
      _showSnackBar('Copied to clipboard', Colors.green);
    }
  }

  void _openInBrowser() async {
    if (_scanResult.isNotEmpty) {
      final success = await QRCodeService.openInBrowser(_scanResult);
      if (success) {
        _showSnackBar('Opening in browser...', Colors.blue);
      } else {
        _showSnackBar('Unable to open URL', Colors.red);
      }
    }
  }

  void _showSnackBar(String message, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: color,
        duration: const Duration(seconds: 2),
      ),
    );
  }
}