import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/email_service.dart';
import '../models/scanned_document.dart';
import '../models/multi_party_document.dart';

class EmailIntegrationScreen extends StatefulWidget {
  final ScannedDocument? document;
  final List<ScannedDocument>? multipleDocuments;

  const EmailIntegrationScreen({
    super.key,
    this.document,
    this.multipleDocuments,
  });

  @override
  State<EmailIntegrationScreen> createState() => _EmailIntegrationScreenState();
}

class _EmailIntegrationScreenState extends State<EmailIntegrationScreen>
    with TickerProviderStateMixin {
  late TabController _tabController;
  final TextEditingController _senderNameController = TextEditingController();
  final TextEditingController _senderEmailController = TextEditingController();
  final TextEditingController _messageController = TextEditingController();
  final TextEditingController _recipientController = TextEditingController();
  
  List<String> _recipients = [];
  DateTime? _deadline;
  String _selectedTemplate = 'signing_invite';
  bool _isSending = false;
  Map<String, dynamic> _emailStats = {};

  final List<String> _templates = [
    'signing_invite',
    'reminder',
    'completion',
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadEmailStats();
    _loadUserInfo();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _senderNameController.dispose();
    _senderEmailController.dispose();
    _messageController.dispose();
    _recipientController.dispose();
    super.dispose();
  }

  Future<void> _loadEmailStats() async {
    try {
      final stats = await EmailService.getEmailStatistics();
      setState(() {
        _emailStats = stats;
      });
    } catch (e) {
      print('Error loading email stats: $e');
    }
  }

  Future<void> _loadUserInfo() async {
    // In a real implementation, you would load user info from storage
    _senderNameController.text = 'John Doe';
    _senderEmailController.text = 'john.doe@example.com';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.multipleDocuments != null
              ? 'Email Integration (${widget.multipleDocuments!.length} docs)'
              : 'Email Integration',
        ),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
        elevation: 0,
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          tabs: const [
            Tab(icon: Icon(Icons.email), text: 'Send'),
            Tab(icon: Icon(Icons.text_snippet), text: 'Templates'),
            Tab(icon: Icon(Icons.analytics), text: 'Analytics'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildSendTab(),
          _buildTemplatesTab(),
          _buildAnalyticsTab(),
        ],
      ),
    );
  }

  Widget _buildSendTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Document preview
          if (widget.document != null) _buildDocumentPreview(),
          if (widget.multipleDocuments != null) _buildMultipleDocumentsPreview(),

          const SizedBox(height: 24),

          // Sender information
          Text(
            'Sender Information',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 16),

          TextField(
            controller: _senderNameController,
            decoration: const InputDecoration(
              labelText: 'Your Name',
              border: OutlineInputBorder(),
              prefixIcon: Icon(Icons.person),
            ),
          ),
          const SizedBox(height: 16),

          TextField(
            controller: _senderEmailController,
            decoration: const InputDecoration(
              labelText: 'Your Email',
              border: OutlineInputBorder(),
              prefixIcon: Icon(Icons.email),
            ),
            keyboardType: TextInputType.emailAddress,
          ),

          const SizedBox(height: 24),

          // Recipients
          Text(
            'Recipients',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 16),

          TextField(
            controller: _recipientController,
            decoration: InputDecoration(
              labelText: 'Add recipient email',
              border: const OutlineInputBorder(),
              prefixIcon: const Icon(Icons.people),
              suffixIcon: IconButton(
                icon: const Icon(Icons.add),
                onPressed: _addRecipient,
              ),
            ),
            keyboardType: TextInputType.emailAddress,
            onSubmitted: (_) => _addRecipient(),
          ),

          const SizedBox(height: 16),

          // Recipients list
          if (_recipients.isNotEmpty) _buildRecipientsList(),

          const SizedBox(height: 24),

          // Message
          Text(
            'Message',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 16),

          TextField(
            controller: _messageController,
            decoration: const InputDecoration(
              labelText: 'Custom message (optional)',
              border: OutlineInputBorder(),
              prefixIcon: Icon(Icons.message),
            ),
            maxLines: 4,
          ),

          const SizedBox(height: 24),

          // Deadline
          Text(
            'Deadline (optional)',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 16),

          InkWell(
            onTap: _selectDeadline,
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  const Icon(Icons.calendar_today),
                  const SizedBox(width: 12),
                  Text(
                    _deadline != null
                        ? 'Deadline: ${_formatDate(_deadline!)}'
                        : 'Select deadline',
                    style: TextStyle(
                      color: _deadline != null ? Colors.black : Colors.grey[600],
                    ),
                  ),
                  const Spacer(),
                  if (_deadline != null)
                    IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        setState(() {
                          _deadline = null;
                        });
                      },
                    ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 32),

          // Send button
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton.icon(
              onPressed: _isSending || _recipients.isEmpty ? null : _sendEmail,
              icon: _isSending
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.send),
              label: Text(
                _isSending
                    ? 'Sending...'
                    : widget.multipleDocuments != null
                        ? 'Send ${widget.multipleDocuments!.length} Documents'
                        : 'Send Document',
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTemplatesTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Email Templates',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 16),

          // Template selection
          DropdownButtonFormField<String>(
            value: _selectedTemplate,
            decoration: const InputDecoration(
              labelText: 'Select Template',
              border: OutlineInputBorder(),
            ),
            items: _templates.map((template) {
              return DropdownMenuItem(
                value: template,
                child: Text(_getTemplateDisplayName(template)),
              );
            }).toList(),
            onChanged: (value) {
              setState(() {
                _selectedTemplate = value ?? 'signing_invite';
              });
            },
          ),

          const SizedBox(height: 24),

          // Template preview
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Template Preview',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 16),
                  Text(_getTemplatePreview(_selectedTemplate)),
                ],
              ),
            ),
          ),

          const SizedBox(height: 24),

          // Template variables
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Available Variables',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 16),
                  ..._getTemplateVariables(_selectedTemplate).map((variable) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        children: [
                          Icon(Icons.code, size: 16, color: Colors.blue),
                          const SizedBox(width: 8),
                          Text('{{$variable}}'),
                        ],
                      ),
                    );
                  }).toList(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAnalyticsTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Email statistics
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Email Statistics',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 16),
                  _buildStatRow(
                    'Total Emails Sent',
                    '${_emailStats['totalEmailsSent'] ?? 0}',
                    Icons.email,
                    Colors.blue,
                  ),
                  _buildStatRow(
                    'Signing Invites',
                    '${_emailStats['signingInvitesSent'] ?? 0}',
                    Icons.edit,
                    Colors.green,
                  ),
                  _buildStatRow(
                    'Reminders Sent',
                    '${_emailStats['remindersSent'] ?? 0}',
                    Icons.notifications,
                    Colors.orange,
                  ),
                  _buildStatRow(
                    'Completion Notifications',
                    '${_emailStats['completionNotificationsSent'] ?? 0}',
                    Icons.check_circle,
                    Colors.purple,
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          // Performance metrics
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Performance Metrics',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 16),
                  _buildStatRow(
                    'Open Rate',
                    '${((_emailStats['openRate'] ?? 0.0) * 100).toStringAsFixed(1)}%',
                    Icons.visibility,
                    Colors.teal,
                  ),
                  _buildStatRow(
                    'Bounce Rate',
                    '${((_emailStats['bounceRate'] ?? 0.0) * 100).toStringAsFixed(1)}%',
                    Icons.error,
                    Colors.red,
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          // Recent activity
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Recent Activity',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 16),
                  _buildActivityItem(
                    'Document.pdf',
                    'Signing invite sent',
                    '2 hours ago',
                    Icons.edit,
                    Colors.green,
                  ),
                  _buildActivityItem(
                    'Contract.pdf',
                    'Reminder sent',
                    '1 day ago',
                    Icons.notifications,
                    Colors.orange,
                  ),
                  _buildActivityItem(
                    'Invoice.pdf',
                    'Completion notification sent',
                    '3 days ago',
                    Icons.check_circle,
                    Colors.purple,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDocumentPreview() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                color: Colors.blue.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(
                Icons.picture_as_pdf,
                color: Colors.blue,
                size: 32,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.document!.name,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Created: ${_formatDate(widget.document!.createdAt)}',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMultipleDocumentsPreview() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Documents to Send (${widget.multipleDocuments!.length})',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            ...widget.multipleDocuments!.take(3).map((doc) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    Icon(Icons.picture_as_pdf, size: 16, color: Colors.blue),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        doc.name,
                        style: const TextStyle(fontSize: 14),
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
            if (widget.multipleDocuments!.length > 3)
              Text(
                '... and ${widget.multipleDocuments!.length - 3} more',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey[600],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecipientsList() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey[300]!),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Recipients (${_recipients.length})',
            style: const TextStyle(fontWeight: FontWeight.w500),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _recipients.map((email) {
              return Chip(
                label: Text(email),
                deleteIcon: const Icon(Icons.close, size: 16),
                onDeleted: () => _removeRecipient(email),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildStatRow(String label, String value, IconData icon, Color color) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 12),
          Expanded(child: Text(label)),
          Text(
            value,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActivityItem(
    String documentName,
    String action,
    String time,
    IconData icon,
    Color color,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  documentName,
                  style: const TextStyle(fontWeight: FontWeight.w500),
                ),
                Text(
                  action,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[600],
                  ),
                ),
              ],
            ),
          ),
          Text(
            time,
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey[500],
            ),
          ),
        ],
      ),
    );
  }

  void _addRecipient() {
    final email = _recipientController.text.trim();
    if (email.isNotEmpty && EmailService.isValidEmail(email)) {
      if (!_recipients.contains(email)) {
        setState(() {
          _recipients.add(email);
          _recipientController.clear();
        });
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Email already added')),
        );
      }
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a valid email address')),
      );
    }
  }

  void _removeRecipient(String email) {
    setState(() {
      _recipients.remove(email);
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
      final time = await showTimePicker(
        context: context,
        initialTime: TimeOfDay.now(),
      );

      if (time != null) {
        setState(() {
          _deadline = DateTime(
            date.year,
            date.month,
            date.day,
            time.hour,
            time.minute,
          );
        });
      }
    }
  }

  Future<void> _sendEmail() async {
    if (_recipients.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please add at least one recipient')),
      );
      return;
    }

    setState(() {
      _isSending = true;
    });

    try {
      if (widget.multipleDocuments != null) {
        await EmailService.sendBulkSigningInvites(
          documents: widget.multipleDocuments!,
          recipientEmails: _recipients,
          senderName: _senderNameController.text,
          senderEmail: _senderEmailController.text,
          customMessage: _messageController.text.isNotEmpty
              ? _messageController.text
              : null,
        );
      } else if (widget.document != null) {
        await EmailService.sendDocumentForSigning(
          document: widget.document!,
          recipientEmails: _recipients,
          senderName: _senderNameController.text,
          senderEmail: _senderEmailController.text,
          customMessage: _messageController.text.isNotEmpty
              ? _messageController.text
              : null,
          deadline: _deadline,
        );
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              widget.multipleDocuments != null
                  ? 'Documents sent successfully!'
                  : 'Document sent successfully!',
            ),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error sending email: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      setState(() {
        _isSending = false;
      });
    }
  }

  String _getTemplateDisplayName(String template) {
    switch (template) {
      case 'signing_invite':
        return 'Signing Invite';
      case 'reminder':
        return 'Reminder';
      case 'completion':
        return 'Completion Notification';
      default:
        return template;
    }
  }

  String _getTemplatePreview(String template) {
    switch (template) {
      case 'signing_invite':
        return 'Dear {{recipient_name}},\n\n{{sender_name}} has sent you a document for signature.\n\nDocument: {{document_name}}\nDeadline: {{deadline}}\n\nPlease review and sign at your earliest convenience.\n\nBest regards,\n{{sender_name}}';
      case 'reminder':
        return 'Dear {{recipient_name}},\n\nThis is a reminder that you have a document pending signature.\n\nDocument: {{document_name}}\nDays remaining: {{days_left}}\n\nPlease sign as soon as possible.\n\nBest regards,\n{{sender_name}}';
      case 'completion':
        return 'Dear Recipients,\n\nThe document has been successfully signed.\n\nDocument: {{document_name}}\nCompleted by: {{completed_by}}\nCompleted on: {{completion_date}}\n\nBest regards,\n{{sender_name}}';
      default:
        return 'Template preview not available';
    }
  }

  List<String> _getTemplateVariables(String template) {
    switch (template) {
      case 'signing_invite':
        return ['recipient_name', 'sender_name', 'document_name', 'deadline'];
      case 'reminder':
        return ['recipient_name', 'sender_name', 'document_name', 'days_left'];
      case 'completion':
        return ['document_name', 'completed_by', 'completion_date', 'sender_name'];
      default:
        return [];
    }
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year} at ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
  }
}
