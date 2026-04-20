import 'dart:convert';
import 'dart:typed_data';
import 'package:universal_html/html.dart' as html;
import '../models/scanned_document.dart';
import '../models/multi_party_document.dart';

class EmailService {
  static const String _storageKey = 'email_statistics';
  static const String _templatesKey = 'email_templates';

  /// Send a document for signing via email
  static Future<void> sendDocumentForSigning({
    required ScannedDocument document,
    required List<String> recipientEmails,
    required String senderName,
    required String senderEmail,
    String? customMessage,
    DateTime? deadline,
  }) async {
    try {
      // Simulate email sending delay
      await Future.delayed(const Duration(seconds: 2));

      // In a real implementation, you would:
      // 1. Generate a signing link with document ID
      // 2. Create email content using templates
      // 3. Send via SMTP server or email service API
      // 4. Track email status

      final emailData = {
        'documentId': document.id,
        'documentName': document.name,
        'recipients': recipientEmails,
        'senderName': senderName,
        'senderEmail': senderEmail,
        'customMessage': customMessage,
        'deadline': deadline?.toIso8601String(),
        'sentAt': DateTime.now().toIso8601String(),
        'type': 'signing_invite',
      };

      // Store email record
      await _storeEmailRecord(emailData);

      // Update statistics
      await _updateEmailStatistics('signing_invite', recipientEmails.length);

      print('Email sent successfully to ${recipientEmails.length} recipients');
    } catch (e) {
      print('Error sending email: $e');
      rethrow;
    }
  }

  /// Send bulk signing invites for multiple documents
  static Future<void> sendBulkSigningInvites({
    required List<ScannedDocument> documents,
    required List<String> recipientEmails,
    required String senderName,
    required String senderEmail,
    String? customMessage,
  }) async {
    try {
      // Simulate bulk email sending
      await Future.delayed(const Duration(seconds: 3));

      for (final document in documents) {
        final emailData = {
          'documentId': document.id,
          'documentName': document.name,
          'recipients': recipientEmails,
          'senderName': senderName,
          'senderEmail': senderEmail,
          'customMessage': customMessage,
          'sentAt': DateTime.now().toIso8601String(),
          'type': 'bulk_signing_invite',
        };

        await _storeEmailRecord(emailData);
      }

      await _updateEmailStatistics('bulk_signing_invite', recipientEmails.length * documents.length);

      print('Bulk emails sent successfully for ${documents.length} documents');
    } catch (e) {
      print('Error sending bulk emails: $e');
      rethrow;
    }
  }

  /// Send reminder email
  static Future<void> sendReminderEmail({
    required String documentId,
    required String documentName,
    required List<String> recipientEmails,
    required String senderName,
    required String senderEmail,
    int daysLeft = 3,
  }) async {
    try {
      await Future.delayed(const Duration(seconds: 1));

      final emailData = {
        'documentId': documentId,
        'documentName': documentName,
        'recipients': recipientEmails,
        'senderName': senderName,
        'senderEmail': senderEmail,
        'daysLeft': daysLeft,
        'sentAt': DateTime.now().toIso8601String(),
        'type': 'reminder',
      };

      await _storeEmailRecord(emailData);
      await _updateEmailStatistics('reminder', recipientEmails.length);

      print('Reminder email sent successfully');
    } catch (e) {
      print('Error sending reminder email: $e');
      rethrow;
    }
  }

  /// Send completion notification
  static Future<void> sendCompletionNotification({
    required String documentId,
    required String documentName,
    required List<String> recipientEmails,
    required String senderName,
    required String senderEmail,
    required String completedBy,
  }) async {
    try {
      await Future.delayed(const Duration(seconds: 1));

      final emailData = {
        'documentId': documentId,
        'documentName': documentName,
        'recipients': recipientEmails,
        'senderName': senderName,
        'senderEmail': senderEmail,
        'completedBy': completedBy,
        'completedAt': DateTime.now().toIso8601String(),
        'sentAt': DateTime.now().toIso8601String(),
        'type': 'completion',
      };

      await _storeEmailRecord(emailData);
      await _updateEmailStatistics('completion', recipientEmails.length);

      print('Completion notification sent successfully');
    } catch (e) {
      print('Error sending completion notification: $e');
      rethrow;
    }
  }

  /// Get email statistics
  static Future<Map<String, dynamic>> getEmailStatistics() async {
    try {
      final statsJson = html.window.localStorage[_storageKey];
      if (statsJson != null) {
        return Map<String, dynamic>.from(jsonDecode(statsJson));
      }
    } catch (e) {
      print('Error loading email statistics: $e');
    }

    // Return default statistics
    return {
      'totalEmailsSent': 0,
      'signingInvitesSent': 0,
      'remindersSent': 0,
      'completionNotificationsSent': 0,
      'openRate': 0.0,
      'bounceRate': 0.0,
      'lastUpdated': DateTime.now().toIso8601String(),
    };
  }

  /// Get email templates
  static Future<Map<String, String>> getEmailTemplates() async {
    try {
      final templatesJson = html.window.localStorage[_templatesKey];
      if (templatesJson != null) {
        return Map<String, String>.from(jsonDecode(templatesJson));
      }
    } catch (e) {
      print('Error loading email templates: $e');
    }

    // Return default templates
    return {
      'signing_invite': _getDefaultSigningInviteTemplate(),
      'reminder': _getDefaultReminderTemplate(),
      'completion': _getDefaultCompletionTemplate(),
    };
  }

  /// Save custom email template
  static Future<void> saveEmailTemplate(String templateName, String templateContent) async {
    try {
      final templates = await getEmailTemplates();
      templates[templateName] = templateContent;
      
      html.window.localStorage[_templatesKey] = jsonEncode(templates);
      print('Template saved successfully: $templateName');
    } catch (e) {
      print('Error saving template: $e');
      rethrow;
    }
  }

  /// Validate email address
  static bool isValidEmail(String email) {
    final emailRegex = RegExp(r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$');
    return emailRegex.hasMatch(email);
  }

  /// Generate email content from template
  static String generateEmailContent({
    required String templateName,
    required Map<String, String> variables,
  }) {
    final templates = {
      'signing_invite': _getDefaultSigningInviteTemplate(),
      'reminder': _getDefaultReminderTemplate(),
      'completion': _getDefaultCompletionTemplate(),
    };

    String content = templates[templateName] ?? '';
    
    // Replace variables in template
    variables.forEach((key, value) {
      content = content.replaceAll('{{$key}}', value);
    });

    return content;
  }

  /// Get email delivery status
  static Future<Map<String, String>> getEmailDeliveryStatus(String emailId) async {
    // Simulate checking email delivery status
    await Future.delayed(const Duration(milliseconds: 500));
    
    return {
      'status': 'delivered',
      'deliveredAt': DateTime.now().toIso8601String(),
      'openedAt': DateTime.now().add(const Duration(minutes: 5)).toIso8601String(),
    };
  }

  /// Schedule reminder emails
  static Future<void> scheduleReminderEmails({
    required String documentId,
    required String documentName,
    required List<String> recipientEmails,
    required String senderName,
    required String senderEmail,
    required DateTime deadline,
  }) async {
    try {
      final now = DateTime.now();
      final daysUntilDeadline = deadline.difference(now).inDays;

      // Schedule reminders at 7 days, 3 days, and 1 day before deadline
      final reminderDays = [7, 3, 1];
      
      for (final days in reminderDays) {
        if (daysUntilDeadline >= days) {
          final reminderDate = deadline.subtract(Duration(days: days));
          final delay = reminderDate.difference(now);
          
          if (delay.isNegative) continue;

          // In a real implementation, you would schedule this with a job queue
          Future.delayed(delay, () async {
            await sendReminderEmail(
              documentId: documentId,
              documentName: documentName,
          recipientEmails: recipientEmails,
          senderName: senderName,
          senderEmail: senderEmail,
              daysLeft: days,
        );
          });
        }
      }

      print('Reminder emails scheduled successfully');
    } catch (e) {
      print('Error scheduling reminder emails: $e');
      rethrow;
    }
  }

  /// Store email record
  static Future<void> _storeEmailRecord(Map<String, dynamic> emailData) async {
    try {
      final recordsKey = 'email_records_${DateTime.now().year}_${DateTime.now().month}';
      final existingRecords = html.window.localStorage[recordsKey] ?? '[]';
      final records = List<Map<String, dynamic>>.from(jsonDecode(existingRecords));
      
      records.add(emailData);
      html.window.localStorage[recordsKey] = jsonEncode(records);
    } catch (e) {
      print('Error storing email record: $e');
    }
  }

  /// Update email statistics
  static Future<void> _updateEmailStatistics(String type, int count) async {
    try {
      final stats = await getEmailStatistics();
      
      stats['totalEmailsSent'] = (stats['totalEmailsSent'] ?? 0) + count;
      
      switch (type) {
        case 'signing_invite':
        case 'bulk_signing_invite':
          stats['signingInvitesSent'] = (stats['signingInvitesSent'] ?? 0) + count;
          break;
        case 'reminder':
          stats['remindersSent'] = (stats['remindersSent'] ?? 0) + count;
          break;
        case 'completion':
          stats['completionNotificationsSent'] = (stats['completionNotificationsSent'] ?? 0) + count;
          break;
      }
      
      stats['lastUpdated'] = DateTime.now().toIso8601String();
      
      html.window.localStorage[_storageKey] = jsonEncode(stats);
    } catch (e) {
      print('Error updating email statistics: $e');
    }
  }

  /// Default signing invite template
  static String _getDefaultSigningInviteTemplate() {
    return '''Dear {{recipient_name}},

{{sender_name}} has sent you a document for signature.

Document: {{document_name}}
Deadline: {{deadline}}

Please review and sign at your earliest convenience by clicking the link below:
{{signing_link}}

If you have any questions, please contact {{sender_name}} at {{sender_email}}.

Best regards,
{{sender_name}}''';
  }

  /// Default reminder template
  static String _getDefaultReminderTemplate() {
    return '''Dear {{recipient_name}},

This is a reminder that you have a document pending signature.

Document: {{document_name}}
Days remaining: {{days_left}}

Please sign as soon as possible by clicking the link below:
{{signing_link}}

If you have any questions, please contact {{sender_name}} at {{sender_email}}.

Best regards,
{{sender_name}}''';
  }

  /// Default completion template
  static String _getDefaultCompletionTemplate() {
    return '''Dear Recipients,

The document has been successfully signed.

Document: {{document_name}}
Completed by: {{completed_by}}
Completed on: {{completion_date}}

You can view the completed document by clicking the link below:
{{document_link}}

Best regards,
{{sender_name}}''';
  }

  /// Generate signing link
  static String generateSigningLink(String documentId, String recipientEmail) {
    // In a real implementation, this would generate a secure, time-limited link
    return 'https://your-app.com/sign?doc=$documentId&email=${Uri.encodeComponent(recipientEmail)}';
  }

  /// Generate document view link
  static String generateDocumentLink(String documentId) {
    // In a real implementation, this would generate a secure link to view the document
    return 'https://your-app.com/view?doc=$documentId';
  }

  /// Send test email
  static Future<void> sendTestEmail({
    required String recipientEmail,
    required String senderName,
    required String senderEmail,
  }) async {
    try {
      await Future.delayed(const Duration(seconds: 1));

      final emailData = {
        'recipients': [recipientEmail],
        'senderName': senderName,
        'senderEmail': senderEmail,
        'sentAt': DateTime.now().toIso8601String(),
        'type': 'test',
      };

      await _storeEmailRecord(emailData);
      print('Test email sent successfully');
    } catch (e) {
      print('Error sending test email: $e');
      rethrow;
    }
  }

  /// Get email history
  static Future<List<Map<String, dynamic>>> getEmailHistory({
    int limit = 50,
    String? type,
  }) async {
    try {
      final recordsKey = 'email_records_${DateTime.now().year}_${DateTime.now().month}';
      final existingRecords = html.window.localStorage[recordsKey] ?? '[]';
      final records = List<Map<String, dynamic>>.from(jsonDecode(existingRecords));
      
      var filteredRecords = records;
      if (type != null) {
        filteredRecords = records.where((record) => record['type'] == type).toList();
      }
      
      // Sort by sentAt descending
      filteredRecords.sort((a, b) => 
        DateTime.parse(b['sentAt']).compareTo(DateTime.parse(a['sentAt']))
      );
      
      return filteredRecords.take(limit).toList();
    } catch (e) {
      print('Error getting email history: $e');
      return [];
    }
  }

  /// Clear email statistics
  static Future<void> clearEmailStatistics() async {
    try {
      html.window.localStorage.remove(_storageKey);
      print('Email statistics cleared');
    } catch (e) {
      print('Error clearing email statistics: $e');
    }
  }
}