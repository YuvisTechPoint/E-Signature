import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/signature_workflow_service.dart';
import '../providers/document_provider.dart';
import '../models/signature.dart';

class WorkflowCreationScreen extends StatefulWidget {
  const WorkflowCreationScreen({super.key});

  @override
  State<WorkflowCreationScreen> createState() => _WorkflowCreationScreenState();
}

class _WorkflowCreationScreenState extends State<WorkflowCreationScreen>
    with TickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _workflowNameController = TextEditingController();
  final _documentNameController = TextEditingController();
  
  List<SignatureStep> _steps = [];
  String? _selectedDocumentId;
  WorkflowStatus _workflowStatus = WorkflowStatus.draft;
  DateTime? _deadline;
  bool _isCreating = false;
  
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    ));
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0.0, 0.1),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeOutCubic,
    ));
    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    _workflowNameController.dispose();
    _documentNameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Create Workflow'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.save),
            onPressed: _isCreating ? null : _saveWorkflow,
          ),
        ],
      ),
      body: AnimatedBuilder(
        animation: _animationController,
        builder: (context, child) {
          return FadeTransition(
            opacity: _fadeAnimation,
            child: SlideTransition(
              position: _slideAnimation,
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildWorkflowInfoCard(),
                      const SizedBox(height: 16),
                      _buildDocumentSelectionCard(),
                      const SizedBox(height: 16),
                      _buildStepsCard(),
                      const SizedBox(height: 16),
                      _buildDeadlineCard(),
                      const SizedBox(height: 16),
                      _buildPreviewCard(),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _addStep,
        backgroundColor: Colors.blue,
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }

  Widget _buildWorkflowInfoCard() {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Workflow Information',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _workflowNameController,
              decoration: const InputDecoration(
                labelText: 'Workflow Name',
                hintText: 'e.g., Contract Approval Process',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.settings_applications),
              ),
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Please enter a workflow name';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _documentNameController,
              decoration: const InputDecoration(
                labelText: 'Document Name',
                hintText: 'e.g., Service Agreement',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.description),
              ),
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Please enter a document name';
                }
                return null;
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDocumentSelectionCard() {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Document Selection',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            Consumer<DocumentProvider>(
              builder: (context, documentProvider, child) {
                final documents = documentProvider.documents;
                return DropdownButtonFormField<String>(
                  value: _selectedDocumentId,
                  decoration: const InputDecoration(
                    labelText: 'Select Document',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.folder_open),
                  ),
                  items: documents.map((doc) {
                    return DropdownMenuItem(
                      value: doc.id,
                      child: Text(doc.name),
                    );
                  }).toList(),
                  onChanged: (value) {
                    setState(() {
                      _selectedDocumentId = value;
                    });
                  },
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please select a document';
                    }
                    return null;
                  },
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStepsCard() {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Signature Steps',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  '${_steps.length} steps',
                  style: TextStyle(
                    color: Colors.grey[600],
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (_steps.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(32),
                decoration: BoxDecoration(
                  color: Colors.grey[50],
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.grey[300]!),
                ),
                child: Column(
                  children: [
                    Icon(
                      Icons.add_circle_outline,
                      size: 64,
                      color: Colors.grey[400],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'No signature steps added yet',
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.grey[600],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Tap the + button to add signature steps',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey[500],
                      ),
                    ),
                  ],
                ),
              )
            else
              ..._steps.asMap().entries.map((entry) {
                final index = entry.key;
                final step = entry.value;
                return _buildStepCard(step, index);
              }).toList(),
          ],
        ),
      ),
    );
  }

  Widget _buildStepCard(SignatureStep step, int index) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.blue.withOpacity(0.05),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.blue.withOpacity(0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: Colors.blue,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Center(
                  child: Text(
                    '${index + 1}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      step.stepName,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      '${step.signerName} (${step.signerEmail})',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.edit, size: 20),
                onPressed: () => _editStep(index),
              ),
              IconButton(
                icon: const Icon(Icons.delete, size: 20, color: Colors.red),
                onPressed: () => _removeStep(index),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Chip(
                label: Text(_getSignatureTypeName(step.signatureType)),
                backgroundColor: _getSignatureTypeColor(step.signatureType),
                labelStyle: const TextStyle(color: Colors.white, fontSize: 12),
              ),
              const SizedBox(width: 8),
              Chip(
                label: Text(_getStepStatusName(step.status)),
                backgroundColor: _getStepStatusColor(step.status),
                labelStyle: const TextStyle(color: Colors.white, fontSize: 12),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDeadlineCard() {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Workflow Deadline',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            InkWell(
              onTap: _selectDeadline,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey[300]!),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.calendar_today, color: Colors.blue),
                    const SizedBox(width: 12),
                    Text(
                      _deadline != null
                          ? 'Deadline: ${_formatDate(_deadline!)}'
                          : 'Select deadline (optional)',
                      style: TextStyle(
                        fontSize: 16,
                        color: _deadline != null ? Colors.black87 : Colors.grey[600],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPreviewCard() {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Workflow Preview',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.grey[50],
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.grey[300]!),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Workflow: ${_workflowNameController.text.isEmpty ? "Untitled" : _workflowNameController.text}',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
                  Text('Document: ${_documentNameController.text.isEmpty ? "Unnamed" : _documentNameController.text}'),
                  Text('Steps: ${_steps.length}'),
                  if (_deadline != null)
                    Text('Deadline: ${_formatDate(_deadline!)}'),
                  const SizedBox(height: 8),
                  if (_steps.isNotEmpty) ...[
                    const Divider(),
                    const Text('Signature Flow:', style: TextStyle(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 8),
                    ..._steps.asMap().entries.map((entry) {
                      final index = entry.key;
                      final step = entry.value;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Text('${index + 1}. ${step.stepName} → ${step.signerName}'),
                      );
                    }).toList(),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _getSignatureTypeName(SignatureType type) {
    switch (type) {
      case SignatureType.personal:
        return 'Personal';
      case SignatureType.business:
        return 'Business';
      case SignatureType.initials:
        return 'Initials';
    }
  }

  Color _getSignatureTypeColor(SignatureType type) {
    switch (type) {
      case SignatureType.personal:
        return Colors.blue;
      case SignatureType.business:
        return Colors.green;
      case SignatureType.initials:
        return Colors.orange;
    }
  }

  String _getStepStatusName(StepStatus status) {
    switch (status) {
      case StepStatus.pending:
        return 'Pending';
      case StepStatus.inProgress:
        return 'In Progress';
      case StepStatus.completed:
        return 'Completed';
      case StepStatus.skipped:
        return 'Skipped';
      case StepStatus.failed:
        return 'Failed';
    }
  }

  Color _getStepStatusColor(StepStatus status) {
    switch (status) {
      case StepStatus.pending:
        return Colors.grey;
      case StepStatus.inProgress:
        return Colors.blue;
      case StepStatus.completed:
        return Colors.green;
      case StepStatus.skipped:
        return Colors.orange;
      case StepStatus.failed:
        return Colors.red;
    }
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }

  void _addStep() {
    showDialog(
      context: context,
      builder: (context) => _AddStepDialog(
        onStepAdded: (step) {
          setState(() {
            _steps.add(step);
          });
        },
      ),
    );
  }

  void _editStep(int index) {
    showDialog(
      context: context,
      builder: (context) => _AddStepDialog(
        initialStep: _steps[index],
        onStepAdded: (step) {
          setState(() {
            _steps[index] = step;
          });
        },
      ),
    );
  }

  void _removeStep(int index) {
    setState(() {
      _steps.removeAt(index);
    });
  }

  Future<void> _selectDeadline() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _deadline ?? DateTime.now().add(const Duration(days: 7)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    
    if (date != null) {
      setState(() {
        _deadline = date;
      });
    }
  }

  Future<void> _saveWorkflow() async {
    if (!_formKey.currentState!.validate()) return;
    if (_steps.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please add at least one signature step'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() {
      _isCreating = true;
    });

    try {
      final workflow = await SignatureWorkflowService.createWorkflow(
        documentId: _selectedDocumentId!,
        workflowName: _workflowNameController.text,
        steps: _steps,
        metadata: {
          'deadline': _deadline?.toIso8601String(),
          'createdBy': 'current_user', // In real app, get from auth
        },
      );

      setState(() {
        _isCreating = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Workflow created successfully!'),
          backgroundColor: Colors.green,
        ),
      );

      Navigator.of(context).pop(workflow);
    } catch (e) {
      setState(() {
        _isCreating = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to create workflow: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
}

class _AddStepDialog extends StatefulWidget {
  final SignatureStep? initialStep;
  final Function(SignatureStep) onStepAdded;

  const _AddStepDialog({
    this.initialStep,
    required this.onStepAdded,
  });

  @override
  State<_AddStepDialog> createState() => _AddStepDialogState();
}

class _AddStepDialogState extends State<_AddStepDialog> {
  final _formKey = GlobalKey<FormState>();
  final _stepNameController = TextEditingController();
  final _signerNameController = TextEditingController();
  final _signerEmailController = TextEditingController();
  
  SignatureType _signatureType = SignatureType.personal;
  StepStatus _stepStatus = StepStatus.pending;

  @override
  void initState() {
    super.initState();
    if (widget.initialStep != null) {
      _stepNameController.text = widget.initialStep!.stepName;
      _signerNameController.text = widget.initialStep!.signerName;
      _signerEmailController.text = widget.initialStep!.signerEmail;
      _signatureType = widget.initialStep!.signatureType;
      _stepStatus = widget.initialStep!.status;
    }
  }

  @override
  void dispose() {
    _stepNameController.dispose();
    _signerNameController.dispose();
    _signerEmailController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.initialStep != null ? 'Edit Step' : 'Add Signature Step'),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _stepNameController,
                decoration: const InputDecoration(
                  labelText: 'Step Name',
                  hintText: 'e.g., Manager Approval',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter a step name';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _signerNameController,
                decoration: const InputDecoration(
                  labelText: 'Signer Name',
                  hintText: 'e.g., John Doe',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter signer name';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _signerEmailController,
                decoration: const InputDecoration(
                  labelText: 'Signer Email',
                  hintText: 'e.g., john@example.com',
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.emailAddress,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter signer email';
                  }
                  if (!value.contains('@')) {
                    return 'Please enter a valid email';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<SignatureType>(
                value: _signatureType,
                decoration: const InputDecoration(
                  labelText: 'Signature Type',
                  border: OutlineInputBorder(),
                ),
                items: SignatureType.values.map((type) {
                  return DropdownMenuItem(
                    value: type,
                    child: Text(_getSignatureTypeName(type)),
                  );
                }).toList(),
                onChanged: (value) {
                  setState(() {
                    _signatureType = value ?? SignatureType.personal;
                  });
                },
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _saveStep,
          child: Text(widget.initialStep != null ? 'Update' : 'Add'),
        ),
      ],
    );
  }

  String _getSignatureTypeName(SignatureType type) {
    switch (type) {
      case SignatureType.personal:
        return 'Personal';
      case SignatureType.business:
        return 'Business';
      case SignatureType.initials:
        return 'Initials';
    }
  }

  void _saveStep() {
    if (!_formKey.currentState!.validate()) return;

    final step = SignatureStep(
      id: widget.initialStep?.id ?? DateTime.now().millisecondsSinceEpoch.toString(),
      stepName: _stepNameController.text,
      signatureType: _signatureType,
      signerId: 'signer_${DateTime.now().millisecondsSinceEpoch}',
      signerName: _signerNameController.text,
      signerEmail: _signerEmailController.text,
      status: _stepStatus,
    );

    widget.onStepAdded(step);
    Navigator.of(context).pop();
  }
}
