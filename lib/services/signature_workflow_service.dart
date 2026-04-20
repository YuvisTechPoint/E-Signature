import 'dart:convert';
import 'dart:typed_data';
import 'package:universal_html/html.dart' as html;
import '../models/signature.dart';
import '../models/multi_party_document.dart';
import 'digital_signature_service.dart';
import 'signature_service.dart';
import 'multi_party_service.dart';

class SignatureWorkflow {
  final String id;
  final String documentId;
  final String workflowName;
  final List<SignatureStep> steps;
  final WorkflowStatus status;
  final DateTime createdAt;
  final DateTime? completedAt;
  final Map<String, dynamic> metadata;

  SignatureWorkflow({
    required this.id,
    required this.documentId,
    required this.workflowName,
    required this.steps,
    required this.status,
    required this.createdAt,
    this.completedAt,
    this.metadata = const {},
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'documentId': documentId,
      'workflowName': workflowName,
      'steps': steps.map((s) => s.toJson()).toList(),
      'status': status.toString(),
      'createdAt': createdAt.toIso8601String(),
      'completedAt': completedAt?.toIso8601String(),
      'metadata': metadata,
    };
  }

  factory SignatureWorkflow.fromJson(Map<String, dynamic> json) {
    return SignatureWorkflow(
      id: json['id'],
      documentId: json['documentId'],
      workflowName: json['workflowName'],
      steps: (json['steps'] as List).map((s) => SignatureStep.fromJson(s)).toList(),
      status: WorkflowStatus.values.firstWhere(
        (e) => e.toString() == json['status'],
        orElse: () => WorkflowStatus.draft,
      ),
      createdAt: DateTime.parse(json['createdAt']),
      completedAt: json['completedAt'] != null ? DateTime.parse(json['completedAt']) : null,
      metadata: Map<String, dynamic>.from(json['metadata'] ?? {}),
    );
  }
}

class SignatureStep {
  final String id;
  final String stepName;
  final SignatureType signatureType;
  final String signerId;
  final String signerName;
  final String signerEmail;
  final StepStatus status;
  final DateTime? completedAt;
  final String? signatureId;
  final String? digitalSignatureId;
  final Map<String, dynamic> metadata;

  SignatureStep({
    required this.id,
    required this.stepName,
    required this.signatureType,
    required this.signerId,
    required this.signerName,
    required this.signerEmail,
    required this.status,
    this.completedAt,
    this.signatureId,
    this.digitalSignatureId,
    this.metadata = const {},
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'stepName': stepName,
      'signatureType': signatureType.toString(),
      'signerId': signerId,
      'signerName': signerName,
      'signerEmail': signerEmail,
      'status': status.toString(),
      'completedAt': completedAt?.toIso8601String(),
      'signatureId': signatureId,
      'digitalSignatureId': digitalSignatureId,
      'metadata': metadata,
    };
  }

  factory SignatureStep.fromJson(Map<String, dynamic> json) {
    return SignatureStep(
      id: json['id'],
      stepName: json['stepName'],
      signatureType: SignatureType.values.firstWhere(
        (e) => e.toString() == json['signatureType'],
        orElse: () => SignatureType.personal,
      ),
      signerId: json['signerId'],
      signerName: json['signerName'],
      signerEmail: json['signerEmail'],
      status: StepStatus.values.firstWhere(
        (e) => e.toString() == json['status'],
        orElse: () => StepStatus.pending,
      ),
      completedAt: json['completedAt'] != null ? DateTime.parse(json['completedAt']) : null,
      signatureId: json['signatureId'],
      digitalSignatureId: json['digitalSignatureId'],
      metadata: Map<String, dynamic>.from(json['metadata'] ?? {}),
    );
  }
}

enum WorkflowStatus {
  draft,
  active,
  completed,
  cancelled,
  expired,
}

enum StepStatus {
  pending,
  inProgress,
  completed,
  skipped,
  failed,
}

class SignatureWorkflowService {
  static const String _workflowsKey = 'signature_workflows';
  
  // Create a signature workflow
  static Future<SignatureWorkflow> createWorkflow({
    required String documentId,
    required String workflowName,
    required List<SignatureStep> steps,
    Map<String, dynamic>? metadata,
  }) async {
    final workflow = SignatureWorkflow(
      id: _generateId(),
      documentId: documentId,
      workflowName: workflowName,
      steps: steps,
      status: WorkflowStatus.draft,
      createdAt: DateTime.now(),
      metadata: metadata ?? {},
    );

    await _saveWorkflow(workflow);
    return workflow;
  }

  // Start a workflow
  static Future<void> startWorkflow(String workflowId) async {
    final workflow = await _getWorkflowById(workflowId);
    if (workflow == null) return;

    final updatedWorkflow = SignatureWorkflow(
      id: workflow.id,
      documentId: workflow.documentId,
      workflowName: workflow.workflowName,
      steps: workflow.steps,
      status: WorkflowStatus.active,
      createdAt: workflow.createdAt,
      completedAt: workflow.completedAt,
      metadata: workflow.metadata,
    );

    await _saveWorkflow(updatedWorkflow);
  }

  // Complete a signature step
  static Future<void> completeSignatureStep({
    required String workflowId,
    required String stepId,
    required Uint8List signatureImageData,
    required Uint8List documentData,
  }) async {
    final workflow = await _getWorkflowById(workflowId);
    if (workflow == null) return;

    // Find the step
    final stepIndex = workflow.steps.indexWhere((s) => s.id == stepId);
    if (stepIndex == -1) return;

    final step = workflow.steps[stepIndex];

    // Create signature
    final signature = await SignatureService.createSignatureFromCanvas(
      name: '${step.signerName} - ${step.stepName}',
      type: step.signatureType,
      imageData: signatureImageData,
    );

    // Create digital signature
    final digitalSignature = await DigitalSignatureService.createDigitalSignature(
      signerId: step.signerId,
      signerName: step.signerName,
      signerEmail: step.signerEmail,
      documentId: workflow.documentId,
      signatureImageData: signatureImageData,
      documentData: documentData,
      metadata: {
        'workflowId': workflowId,
        'stepId': stepId,
        'signatureType': step.signatureType.toString(),
      },
    );

    // Update step
    final updatedStep = SignatureStep(
      id: step.id,
      stepName: step.stepName,
      signatureType: step.signatureType,
      signerId: step.signerId,
      signerName: step.signerName,
      signerEmail: step.signerEmail,
      status: StepStatus.completed,
      completedAt: DateTime.now(),
      signatureId: signature.id,
      digitalSignatureId: digitalSignature.id,
      metadata: step.metadata,
    );

    // Update workflow
    final updatedSteps = List<SignatureStep>.from(workflow.steps);
    updatedSteps[stepIndex] = updatedStep;

    final updatedWorkflow = SignatureWorkflow(
      id: workflow.id,
      documentId: workflow.documentId,
      workflowName: workflow.workflowName,
      steps: updatedSteps,
      status: _calculateWorkflowStatus(updatedSteps),
      createdAt: workflow.createdAt,
      completedAt: _calculateWorkflowStatus(updatedSteps) == WorkflowStatus.completed 
          ? DateTime.now() 
          : workflow.completedAt,
      metadata: workflow.metadata,
    );

    await _saveWorkflow(updatedWorkflow);

    // Update multi-party document if applicable
    await _updateMultiPartyDocument(workflow.documentId, updatedStep);
  }

  // Get workflow by ID
  static Future<SignatureWorkflow?> _getWorkflowById(String workflowId) async {
    final workflows = await getAllWorkflows();
    try {
      return workflows.firstWhere((w) => w.id == workflowId);
    } catch (e) {
      return null;
    }
  }

  // Get all workflows
  static Future<List<SignatureWorkflow>> getAllWorkflows() async {
    try {
      final jsonString = _getFromLocalStorage(_workflowsKey);
      if (jsonString != null && jsonString.isNotEmpty) {
        final List<dynamic> jsonList = jsonDecode(jsonString);
        return jsonList.map((json) => SignatureWorkflow.fromJson(json)).toList();
      }
    } catch (e) {
      print('Error loading workflows: $e');
    }
    
    return [];
  }

  // Get workflows by document
  static Future<List<SignatureWorkflow>> getWorkflowsByDocument(String documentId) async {
    final allWorkflows = await getAllWorkflows();
    return allWorkflows.where((w) => w.documentId == documentId).toList();
  }

  // Get workflows by signer
  static Future<List<SignatureWorkflow>> getWorkflowsBySigner(String signerId) async {
    final allWorkflows = await getAllWorkflows();
    return allWorkflows.where((w) => 
        w.steps.any((s) => s.signerId == signerId)).toList();
  }

  // Calculate workflow status
  static WorkflowStatus _calculateWorkflowStatus(List<SignatureStep> steps) {
    if (steps.isEmpty) return WorkflowStatus.draft;
    
    final completedSteps = steps.where((s) => s.status == StepStatus.completed).length;
    final failedSteps = steps.where((s) => s.status == StepStatus.failed).length;
    
    if (failedSteps > 0) return WorkflowStatus.cancelled;
    if (completedSteps == steps.length) return WorkflowStatus.completed;
    if (completedSteps > 0) return WorkflowStatus.active;
    
    return WorkflowStatus.draft;
  }

  // Update multi-party document
  static Future<void> _updateMultiPartyDocument(String documentId, SignatureStep step) async {
    try {
      await MultiPartyService.updateSignerStatus(
        documentId: documentId,
        signerId: step.signerId,
        status: SigningStatus.completed,
        signatureId: step.signatureId,
      );
    } catch (e) {
      print('Error updating multi-party document: $e');
    }
  }

  // Get next pending step
  static Future<SignatureStep?> getNextPendingStep(String workflowId) async {
    final workflow = await _getWorkflowById(workflowId);
    if (workflow == null) return null;

    final pendingSteps = workflow.steps.where((s) => s.status == StepStatus.pending).toList();
    if (pendingSteps.isEmpty) return null;

    // Return first pending step (in a real app, you might have ordering logic)
    return pendingSteps.first;
  }

  // Get workflow progress
  static Future<Map<String, dynamic>> getWorkflowProgress(String workflowId) async {
    final workflow = await _getWorkflowById(workflowId);
    if (workflow == null) {
      return {'error': 'Workflow not found'};
    }

    final totalSteps = workflow.steps.length;
    final completedSteps = workflow.steps.where((s) => s.status == StepStatus.completed).length;
    final pendingSteps = workflow.steps.where((s) => s.status == StepStatus.pending).length;
    final failedSteps = workflow.steps.where((s) => s.status == StepStatus.failed).length;

    return {
      'workflowId': workflowId,
      'workflowName': workflow.workflowName,
      'status': workflow.status.toString(),
      'totalSteps': totalSteps,
      'completedSteps': completedSteps,
      'pendingSteps': pendingSteps,
      'failedSteps': failedSteps,
      'progressPercentage': totalSteps > 0 ? (completedSteps / totalSteps * 100).toStringAsFixed(1) : '0.0',
      'isCompleted': workflow.status == WorkflowStatus.completed,
      'createdAt': workflow.createdAt.toIso8601String(),
      'completedAt': workflow.completedAt?.toIso8601String(),
    };
  }

  // Get signature audit trail
  static Future<List<Map<String, dynamic>>> getSignatureAuditTrail(String workflowId) async {
    final workflow = await _getWorkflowById(workflowId);
    if (workflow == null) return [];

    final auditTrail = <Map<String, dynamic>>[];

    for (final step in workflow.steps) {
      if (step.status == StepStatus.completed && step.digitalSignatureId != null) {
        try {
          final digitalSignature = await DigitalSignatureService.getSignatureById(step.digitalSignatureId!);
          if (digitalSignature != null) {
            auditTrail.add({
              'stepId': step.id,
              'stepName': step.stepName,
              'signerName': step.signerName,
              'signerEmail': step.signerEmail,
              'signatureType': step.signatureType.toString(),
              'completedAt': step.completedAt?.toIso8601String(),
              'digitalSignatureId': step.digitalSignatureId,
              'signatureHash': digitalSignature.signatureHash,
              'documentHash': digitalSignature.documentHash,
              'timestamp': digitalSignature.timestamp.toIso8601String(),
              'certificateId': digitalSignature.certificateId,
            });
          }
        } catch (e) {
          print('Error getting digital signature: $e');
        }
      }
    }

    return auditTrail;
  }

  // Generate workflow report
  static Future<Map<String, dynamic>> generateWorkflowReport(String workflowId) async {
    final workflow = await _getWorkflowById(workflowId);
    if (workflow == null) {
      throw Exception('Workflow not found');
    }

    final progress = await getWorkflowProgress(workflowId);
    final auditTrail = await getSignatureAuditTrail(workflowId);

    return {
      'workflow': workflow.toJson(),
      'progress': progress,
      'auditTrail': auditTrail,
      'reportGeneratedAt': DateTime.now().toIso8601String(),
    };
  }

  // Save workflow
  static Future<void> _saveWorkflow(SignatureWorkflow workflow) async {
    final workflows = await getAllWorkflows();
    final existingIndex = workflows.indexWhere((w) => w.id == workflow.id);
    
    if (existingIndex >= 0) {
      workflows[existingIndex] = workflow;
    } else {
      workflows.add(workflow);
    }
    
    final jsonString = jsonEncode(workflows.map((w) => w.toJson()).toList());
    _saveToLocalStorage(_workflowsKey, jsonString);
  }

  // Generate unique ID
  static String _generateId() {
    return DateTime.now().millisecondsSinceEpoch.toString() + 
           (DateTime.now().microsecond % 1000).toString();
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
