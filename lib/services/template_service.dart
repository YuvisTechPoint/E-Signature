import 'dart:convert';
import 'package:universal_html/html.dart' as html;
import '../models/document_template.dart';

class TemplateService {
  static const String _templatesKey = 'document_templates';
  static const String _userTemplatesKey = 'user_templates';
  
  // Get all available templates
  static Future<List<DocumentTemplate>> getAllTemplates() async {
    final predefinedTemplates = TemplateLibrary.getPredefinedTemplates();
    final userTemplates = await getUserTemplates();
    
    return [...predefinedTemplates, ...userTemplates];
  }

  // Get templates by category
  static Future<List<DocumentTemplate>> getTemplatesByCategory(TemplateCategory category) async {
    final allTemplates = await getAllTemplates();
    return allTemplates.where((template) => template.category == category).toList();
  }

  // Get user's custom templates
  static Future<List<DocumentTemplate>> getUserTemplates() async {
    try {
      final jsonString = _getFromLocalStorage(_userTemplatesKey);
      if (jsonString != null && jsonString.isNotEmpty) {
        final List<dynamic> jsonList = jsonDecode(jsonString);
        return jsonList.map((json) => DocumentTemplate.fromJson(json)).toList();
      }
    } catch (e) {
      print('Error loading user templates: $e');
    }
    
    return [];
  }

  // Save user template
  static Future<void> saveUserTemplate(DocumentTemplate template) async {
    final userTemplates = await getUserTemplates();
    
    // Check if template already exists
    final existingIndex = userTemplates.indexWhere((t) => t.id == template.id);
    
    if (existingIndex >= 0) {
      userTemplates[existingIndex] = template;
    } else {
      userTemplates.add(template);
    }
    
    final jsonString = jsonEncode(userTemplates.map((t) => t.toJson()).toList());
    _saveToLocalStorage(_userTemplatesKey, jsonString);
  }

  // Delete user template
  static Future<void> deleteUserTemplate(String templateId) async {
    final userTemplates = await getUserTemplates();
    userTemplates.removeWhere((template) => template.id == templateId);
    
    final jsonString = jsonEncode(userTemplates.map((t) => t.toJson()).toList());
    _saveToLocalStorage(_userTemplatesKey, jsonString);
  }

  // Delete template (alias for deleteUserTemplate)
  static Future<void> deleteTemplate(String templateId) async {
    await deleteUserTemplate(templateId);
  }

  // Create template
  static Future<DocumentTemplate> createTemplate({
    required String name,
    required String description,
    required TemplateCategory category,
    required String content,
    required List<TemplateField> fields,
    required List<SignaturePlaceholder> signaturePlaceholders,
    String? thumbnailUrl,
    bool isPremium = false,
  }) async {
    final template = DocumentTemplate(
      id: _generateId(),
      name: name,
      description: description,
      category: category,
      content: content,
      fields: fields,
      signaturePlaceholders: signaturePlaceholders,
      thumbnailUrl: thumbnailUrl ?? '',
      isPremium: isPremium,
      createdAt: DateTime.now(),
      lastModified: DateTime.now(),
      isCustom: true,
    );

    await saveUserTemplate(template);
    return template;
  }

  // Create template from document
  static Future<DocumentTemplate> createTemplateFromDocument({
    required String name,
    required String description,
    required TemplateCategory category,
    required String content,
    required List<TemplateField> fields,
    required List<SignaturePlaceholder> signaturePlaceholders,
  }) async {
    final template = DocumentTemplate(
      id: _generateId(),
      name: name,
      description: description,
      category: category,
      content: content,
      fields: fields,
      signaturePlaceholders: signaturePlaceholders,
      thumbnailUrl: 'assets/templates/custom_thumb.png',
      createdAt: DateTime.now(),
      lastModified: DateTime.now(),
    );

    await saveUserTemplate(template);
    return template;
  }

  // Update template usage count
  static Future<void> updateTemplateUsage(String templateId) async {
    final userTemplates = await getUserTemplates();
    final templateIndex = userTemplates.indexWhere((t) => t.id == templateId);
    
    if (templateIndex >= 0) {
      final template = userTemplates[templateIndex];
      final updatedTemplate = template.copyWith(
        usageCount: template.usageCount + 1,
        lastModified: DateTime.now(),
      );
      userTemplates[templateIndex] = updatedTemplate;
      
      final jsonString = jsonEncode(userTemplates.map((t) => t.toJson()).toList());
      _saveToLocalStorage(_userTemplatesKey, jsonString);
    }
  }

  // Get template by ID
  static Future<DocumentTemplate?> getTemplateById(String templateId) async {
    final allTemplates = await getAllTemplates();
    try {
      return allTemplates.firstWhere((template) => template.id == templateId);
    } catch (e) {
      return null;
    }
  }

  // Search templates
  static Future<List<DocumentTemplate>> searchTemplates(String query) async {
    final allTemplates = await getAllTemplates();
    final lowercaseQuery = query.toLowerCase();
    
    return allTemplates.where((template) {
      return template.name.toLowerCase().contains(lowercaseQuery) ||
             template.description.toLowerCase().contains(lowercaseQuery) ||
             template.category.name.toLowerCase().contains(lowercaseQuery);
    }).toList();
  }

  // Get popular templates (most used)
  static Future<List<DocumentTemplate>> getPopularTemplates({int limit = 10}) async {
    final allTemplates = await getAllTemplates();
    allTemplates.sort((a, b) => b.usageCount.compareTo(a.usageCount));
    return allTemplates.take(limit).toList();
  }

  // Get recent templates
  static Future<List<DocumentTemplate>> getRecentTemplates({int limit = 10}) async {
    final allTemplates = await getAllTemplates();
    allTemplates.sort((a, b) => b.lastModified.compareTo(a.lastModified));
    return allTemplates.take(limit).toList();
  }

  // Get template categories with counts
  static Future<Map<TemplateCategory, int>> getCategoryCounts() async {
    final allTemplates = await getAllTemplates();
    final Map<TemplateCategory, int> counts = {};
    
    for (final template in allTemplates) {
      counts[template.category] = (counts[template.category] ?? 0) + 1;
    }
    
    return counts;
  }

  // Duplicate template
  static Future<DocumentTemplate> duplicateTemplate(String templateId) async {
    final originalTemplate = await getTemplateById(templateId);
    if (originalTemplate == null) {
      throw Exception('Template not found');
    }

    final duplicatedTemplate = originalTemplate.copyWith(
      id: _generateId(),
      name: '${originalTemplate.name} (Copy)',
      createdAt: DateTime.now(),
      lastModified: DateTime.now(),
      usageCount: 0,
    );

    await saveUserTemplate(duplicatedTemplate);
    return duplicatedTemplate;
  }

  // Export template
  static String exportTemplate(DocumentTemplate template) {
    return jsonEncode(template.toJson());
  }

  // Import template
  static Future<DocumentTemplate> importTemplate(String jsonString) async {
    try {
      final json = jsonDecode(jsonString);
      final template = DocumentTemplate.fromJson(json);
      
      // Generate new ID to avoid conflicts
      final importedTemplate = template.copyWith(
        id: _generateId(),
        createdAt: DateTime.now(),
        lastModified: DateTime.now(),
        usageCount: 0,
      );
      
      await saveUserTemplate(importedTemplate);
      return importedTemplate;
    } catch (e) {
      throw Exception('Invalid template format: $e');
    }
  }

  // Get template statistics
  static Future<Map<String, dynamic>> getTemplateStatistics() async {
    final allTemplates = await getAllTemplates();
    final userTemplates = await getUserTemplates();
    
    return {
      'totalTemplates': allTemplates.length,
      'userTemplates': userTemplates.length,
      'predefinedTemplates': allTemplates.length - userTemplates.length,
      'totalUsage': allTemplates.fold(0, (sum, template) => sum + template.usageCount),
      'mostUsedTemplate': allTemplates.isNotEmpty 
          ? allTemplates.reduce((a, b) => a.usageCount > b.usageCount ? a : b).name
          : null,
      'categoryCounts': await getCategoryCounts(),
    };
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
