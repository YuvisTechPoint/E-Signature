import 'package:flutter/material.dart';
import 'dart:typed_data';
import '../services/digital_signature_service.dart';
import '../services/signature_workflow_service.dart';
import '../services/signature_service.dart';
import '../models/signature.dart';
import 'signature_verification_screen.dart';

class SignatureManagementScreen extends StatefulWidget {
  const SignatureManagementScreen({super.key});

  @override
  State<SignatureManagementScreen> createState() => _SignatureManagementScreenState();
}

class _SignatureManagementScreenState extends State<SignatureManagementScreen> {
  List<DigitalSignature> _signatures = [];
  List<SignatureWorkflow> _workflows = [];
  bool _isLoading = true;
  Map<String, dynamic>? _stats;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Signature Management'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadData,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildStatsCard(),
                  const SizedBox(height: 20),
                  _buildSignaturesSection(),
                  const SizedBox(height: 20),
                  _buildWorkflowsSection(),
                ],
              ),
            ),
    );
  }

  Widget _buildStatsCard() {
    if (_stats == null) return const SizedBox.shrink();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Signature Statistics',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _buildStatItem(
                    'Total Signatures',
                    _stats!['totalSignatures'].toString(),
                    Icons.fingerprint,
                    Colors.blue,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _buildStatItem(
                    'Active Workflows',
                    _workflows.length.toString(),
                    Icons.assignment,
                    Colors.orange,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _buildStatItem(
                    'Completed Workflows',
                    _workflows.where((w) => w.status == WorkflowStatus.completed).length.toString(),
                    Icons.check_circle,
                    Colors.green,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _buildStatItem(
                    'Pending Workflows',
                    _workflows.where((w) => w.status == WorkflowStatus.active).length.toString(),
                    Icons.hourglass_empty,
                    Colors.yellow,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatItem(String title, String value, IconData icon, Color color) {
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

  Widget _buildSignaturesSection() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Digital Signatures',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                TextButton.icon(
                  onPressed: () => _navigateToVerification(),
                  icon: const Icon(Icons.verified_user),
                  label: const Text('Verify'),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (_signatures.isEmpty)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(32.0),
                  child: Text(
                    'No digital signatures found',
                    style: TextStyle(color: Colors.grey),
                  ),
                ),
              )
            else
              ..._signatures.map((signature) => _buildSignatureItem(signature)),
          ],
        ),
      ),
    );
  }

  Widget _buildSignatureItem(DigitalSignature signature) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.fingerprint, color: Colors.blue),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  signature.signerName,
                  style: const TextStyle(fontWeight: FontWeight.w500),
                ),
              ),
              Text(
                _formatDateTime(signature.timestamp),
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey.shade600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Document: ${signature.documentId}',
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey.shade600,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Hash: ${signature.signatureHash.substring(0, 16)}...',
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey.shade600,
              fontFamily: 'monospace',
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              _buildStatusChip('Algorithm', signature.signatureAlgorithm),
              const SizedBox(width: 8),
              _buildStatusChip('Version', 'v${signature.signatureVersion}'),
              const Spacer(),
              IconButton(
                icon: const Icon(Icons.visibility),
                onPressed: () => _viewSignatureDetails(signature),
                tooltip: 'View Details',
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatusChip(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.blue.shade100,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        '$label: $value',
        style: TextStyle(
          fontSize: 10,
          color: Colors.blue.shade700,
        ),
      ),
    );
  }

  Widget _buildWorkflowsSection() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Signature Workflows',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                TextButton.icon(
                  onPressed: _createNewWorkflow,
                  icon: const Icon(Icons.add),
                  label: const Text('New Workflow'),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (_workflows.isEmpty)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(32.0),
                  child: Text(
                    'No workflows found',
                    style: TextStyle(color: Colors.grey),
                  ),
                ),
              )
            else
              ..._workflows.map((workflow) => _buildWorkflowItem(workflow)),
          ],
        ),
      ),
    );
  }

  Widget _buildWorkflowItem(SignatureWorkflow workflow) {
    final completedSteps = workflow.steps.where((s) => s.status == StepStatus.completed).length;
    final totalSteps = workflow.steps.length;
    final progress = totalSteps > 0 ? (completedSteps / totalSteps) : 0.0;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _getWorkflowColor(workflow.status).withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: _getWorkflowColor(workflow.status).withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                _getWorkflowIcon(workflow.status),
                color: _getWorkflowColor(workflow.status),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  workflow.workflowName,
                  style: const TextStyle(fontWeight: FontWeight.w500),
                ),
              ),
              _buildStatusChip('Status', workflow.status.toString().split('.').last),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Document: ${workflow.documentId}',
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey.shade600,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: LinearProgressIndicator(
                  value: progress,
                  backgroundColor: Colors.grey.shade300,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    _getWorkflowColor(workflow.status),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '$completedSteps/$totalSteps',
                style: const TextStyle(fontSize: 12),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Text(
                'Created: ${_formatDateTime(workflow.createdAt)}',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey.shade600,
                ),
              ),
              const Spacer(),
              IconButton(
                icon: const Icon(Icons.visibility),
                onPressed: () => _viewWorkflowDetails(workflow),
                tooltip: 'View Details',
              ),
            ],
          ),
        ],
      ),
    );
  }

  Color _getWorkflowColor(WorkflowStatus status) {
    switch (status) {
      case WorkflowStatus.draft:
        return Colors.grey;
      case WorkflowStatus.active:
        return Colors.blue;
      case WorkflowStatus.completed:
        return Colors.green;
      case WorkflowStatus.cancelled:
        return Colors.red;
      case WorkflowStatus.expired:
        return Colors.orange;
    }
  }

  IconData _getWorkflowIcon(WorkflowStatus status) {
    switch (status) {
      case WorkflowStatus.draft:
        return Icons.edit;
      case WorkflowStatus.active:
        return Icons.hourglass_empty;
      case WorkflowStatus.completed:
        return Icons.check_circle;
      case WorkflowStatus.cancelled:
        return Icons.cancel;
      case WorkflowStatus.expired:
        return Icons.schedule;
    }
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
    });

    try {
      // Load digital signatures
      final signatures = await DigitalSignatureService.getAllSignatures();
      
      // Load workflows
      final workflows = await SignatureWorkflowService.getAllWorkflows();
      
      // Load stats
      final stats = await DigitalSignatureService.getVerificationStatistics();

      setState(() {
        _signatures = signatures;
        _workflows = workflows;
        _stats = stats;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      _showSnackBar('Error loading data: $e');
    }
  }

  void _navigateToVerification() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const SignatureVerificationScreen(),
      ),
    );
  }

  void _viewSignatureDetails(DigitalSignature signature) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Signature Details - ${signature.signerName}'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildDetailRow('ID', signature.id),
              _buildDetailRow('Signer', signature.signerName),
              _buildDetailRow('Email', signature.signerEmail),
              _buildDetailRow('Document', signature.documentId),
              _buildDetailRow('Algorithm', signature.signatureAlgorithm),
              _buildDetailRow('Version', 'v${signature.signatureVersion}'),
              _buildDetailRow('Timestamp', _formatDateTime(signature.timestamp)),
              _buildDetailRow('Certificate', signature.certificateId),
              _buildDetailRow('Signature Hash', signature.signatureHash),
              _buildDetailRow('Document Hash', signature.documentHash),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _viewWorkflowDetails(SignatureWorkflow workflow) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Workflow Details - ${workflow.workflowName}'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildDetailRow('ID', workflow.id),
              _buildDetailRow('Document', workflow.documentId),
              _buildDetailRow('Status', workflow.status.toString().split('.').last),
              _buildDetailRow('Steps', '${workflow.steps.length}'),
              _buildDetailRow('Created', _formatDateTime(workflow.createdAt)),
              if (workflow.completedAt != null)
                _buildDetailRow('Completed', _formatDateTime(workflow.completedAt!)),
              const SizedBox(height: 16),
              const Text(
                'Steps:',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              ...workflow.steps.map((step) => Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  children: [
                    Icon(
                      step.status == StepStatus.completed ? Icons.check_circle : Icons.radio_button_unchecked,
                      color: step.status == StepStatus.completed ? Colors.green : Colors.grey,
                      size: 16,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '${step.stepName} - ${step.signerName}',
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                    Text(
                      step.status.toString().split('.').last,
                      style: const TextStyle(fontSize: 10, color: Colors.grey),
                    ),
                  ],
                ),
              )),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              '$label:',
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }

  void _createNewWorkflow() {
    // This would navigate to a workflow creation screen
    _showSnackBar('Workflow creation feature coming soon!');
  }

  String _formatDateTime(DateTime dateTime) {
    return '${dateTime.day}/${dateTime.month}/${dateTime.year} ${dateTime.hour}:${dateTime.minute.toString().padLeft(2, '0')}';
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }
}
