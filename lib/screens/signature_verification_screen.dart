import 'package:flutter/material.dart';
import 'dart:typed_data';
import '../services/digital_signature_service.dart';
import '../services/signature_workflow_service.dart';

class SignatureVerificationScreen extends StatefulWidget {
  final String? signatureId;
  final Uint8List? documentData;

  const SignatureVerificationScreen({
    super.key,
    this.signatureId,
    this.documentData,
  });

  @override
  State<SignatureVerificationScreen> createState() => _SignatureVerificationScreenState();
}

class _SignatureVerificationScreenState extends State<SignatureVerificationScreen> {
  final TextEditingController _signatureIdController = TextEditingController();
  final TextEditingController _documentPathController = TextEditingController();
  
  DigitalSignature? _signature;
  SignatureVerificationResult? _verificationResult;
  bool _isVerifying = false;
  Map<String, dynamic>? _verificationStats;
  List<Map<String, dynamic>> _recentVerifications = [];

  @override
  void initState() {
    super.initState();
    if (widget.signatureId != null) {
      _signatureIdController.text = widget.signatureId!;
      _verifySignature();
    }
    _loadVerificationStats();
    _loadRecentVerifications();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Signature Verification'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildVerificationForm(),
            const SizedBox(height: 20),
            if (_verificationResult != null) _buildVerificationResult(),
            const SizedBox(height: 20),
            _buildVerificationStats(),
            const SizedBox(height: 20),
            _buildRecentVerifications(),
          ],
        ),
      ),
    );
  }

  Widget _buildVerificationForm() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Verify Digital Signature',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _signatureIdController,
              decoration: const InputDecoration(
                labelText: 'Signature ID',
                hintText: 'Enter signature ID to verify',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _documentPathController,
              decoration: const InputDecoration(
                labelText: 'Document Path (Optional)',
                hintText: 'Path to document for verification',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _isVerifying ? null : _verifySignature,
                child: _isVerifying
                    ? const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                          SizedBox(width: 8),
                          Text('Verifying...'),
                        ],
                      )
                    : const Text('Verify Signature'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildVerificationResult() {
    if (_verificationResult == null) return const SizedBox.shrink();

    final isValid = _verificationResult!.isValid;
    final signature = _verificationResult!.signature;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  isValid ? Icons.check_circle : Icons.cancel,
                  color: isValid ? Colors.green : Colors.red,
                  size: 32,
                ),
                const SizedBox(width: 8),
                Text(
                  isValid ? 'Signature Valid' : 'Signature Invalid',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: isValid ? Colors.green : Colors.red,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (signature != null) ...[
              _buildSignatureInfo(signature),
              const SizedBox(height: 16),
            ],
            if (_verificationResult!.errorMessage != null) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  border: Border.all(color: Colors.red.shade200),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Icon(Icons.error, color: Colors.red.shade600),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _verificationResult!.errorMessage!,
                        style: TextStyle(color: Colors.red.shade700),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 16),
            _buildVerificationDetails(),
          ],
        ),
      ),
    );
  }

  Widget _buildSignatureInfo(DigitalSignature signature) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Signature Information',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        _buildInfoRow('Signer Name', signature.signerName),
        _buildInfoRow('Signer Email', signature.signerEmail),
        _buildInfoRow('Document ID', signature.documentId),
        _buildInfoRow('Signature Hash', signature.signatureHash.substring(0, 16) + '...'),
        _buildInfoRow('Document Hash', signature.documentHash.substring(0, 16) + '...'),
        _buildInfoRow('Algorithm', signature.signatureAlgorithm),
        _buildInfoRow('Version', signature.signatureVersion.toString()),
        _buildInfoRow('Timestamp', _formatDateTime(signature.timestamp)),
        _buildInfoRow('Certificate ID', signature.certificateId),
      ],
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              '$label:',
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontFamily: 'monospace'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVerificationDetails() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Verification Details',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        _buildInfoRow('Verification ID', _verificationResult!.verificationId),
        _buildInfoRow('Verified At', _formatDateTime(_verificationResult!.verifiedAt)),
        if (_verificationResult!.verificationData != null) ...[
          const SizedBox(height: 8),
          const Text(
            'Additional Data:',
            style: TextStyle(fontWeight: FontWeight.w500),
          ),
          const SizedBox(height: 4),
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              _verificationResult!.verificationData.toString(),
              style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildVerificationStats() {
    if (_verificationStats == null) return const SizedBox.shrink();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Verification Statistics',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _buildStatCard(
                    'Total Signatures',
                    _verificationStats!['totalSignatures'].toString(),
                    Icons.fingerprint,
                    Colors.blue,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _buildStatCard(
                    'Total Verifications',
                    _verificationStats!['totalVerifications'].toString(),
                    Icons.verified,
                    Colors.green,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _buildStatCard(
                    'Valid Verifications',
                    _verificationStats!['validVerifications'].toString(),
                    Icons.check_circle,
                    Colors.green,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _buildStatCard(
                    'Invalid Verifications',
                    _verificationStats!['invalidVerifications'].toString(),
                    Icons.cancel,
                    Colors.red,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _buildStatCard(
              'Verification Rate',
              '${_verificationStats!['verificationRate']}%',
              Icons.trending_up,
              Colors.orange,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatCard(String title, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 32),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: TextStyle(
              fontSize: 12,
              color: color.withOpacity(0.8),
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildRecentVerifications() {
    if (_recentVerifications.isEmpty) return const SizedBox.shrink();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Recent Verifications',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            ..._recentVerifications.map((verification) => _buildVerificationItem(verification)),
          ],
        ),
      ),
    );
  }

  Widget _buildVerificationItem(Map<String, dynamic> verification) {
    final isValid = verification['isValid'] as bool;
    final verifiedAt = DateTime.parse(verification['verifiedAt'] as String);
    final signatureId = verification['signatureId'] as String?;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isValid ? Colors.green.shade50 : Colors.red.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isValid ? Colors.green.shade200 : Colors.red.shade200,
        ),
      ),
      child: Row(
        children: [
          Icon(
            isValid ? Icons.check_circle : Icons.cancel,
            color: isValid ? Colors.green : Colors.red,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  signatureId ?? 'Unknown Signature',
                  style: const TextStyle(fontWeight: FontWeight.w500),
                ),
                Text(
                  _formatDateTime(verifiedAt),
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey.shade600,
                  ),
                ),
              ],
            ),
          ),
          Text(
            isValid ? 'Valid' : 'Invalid',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: isValid ? Colors.green : Colors.red,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _verifySignature() async {
    if (_signatureIdController.text.isEmpty) {
      _showSnackBar('Please enter a signature ID');
      return;
    }

    setState(() {
      _isVerifying = true;
      _verificationResult = null;
    });

    try {
      // For demo purposes, create dummy document data
      final documentData = widget.documentData ?? 
          Uint8List.fromList('Sample document content'.codeUnits);

      final result = await DigitalSignatureService.verifySignature(
        signatureId: _signatureIdController.text.trim(),
        documentData: documentData,
      );

      setState(() {
        _verificationResult = result;
        _signature = result.signature;
      });

      _loadRecentVerifications();
    } catch (e) {
      _showSnackBar('Error verifying signature: $e');
    } finally {
      setState(() {
        _isVerifying = false;
      });
    }
  }

  Future<void> _loadVerificationStats() async {
    try {
      final stats = await DigitalSignatureService.getVerificationStatistics();
      setState(() {
        _verificationStats = stats;
      });
    } catch (e) {
      print('Error loading verification stats: $e');
    }
  }

  Future<void> _loadRecentVerifications() async {
    try {
      // This would typically load from a service
      // For now, we'll create some dummy data
      setState(() {
        _recentVerifications = [
          {
            'signatureId': 'sig_001',
            'isValid': true,
            'verifiedAt': DateTime.now().subtract(const Duration(minutes: 5)).toIso8601String(),
          },
          {
            'signatureId': 'sig_002',
            'isValid': false,
            'verifiedAt': DateTime.now().subtract(const Duration(minutes: 15)).toIso8601String(),
          },
          {
            'signatureId': 'sig_003',
            'isValid': true,
            'verifiedAt': DateTime.now().subtract(const Duration(hours: 1)).toIso8601String(),
          },
        ];
      });
    } catch (e) {
      print('Error loading recent verifications: $e');
    }
  }

  String _formatDateTime(DateTime dateTime) {
    return '${dateTime.day}/${dateTime.month}/${dateTime.year} ${dateTime.hour}:${dateTime.minute.toString().padLeft(2, '0')}';
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  void dispose() {
    _signatureIdController.dispose();
    _documentPathController.dispose();
    super.dispose();
  }
}
