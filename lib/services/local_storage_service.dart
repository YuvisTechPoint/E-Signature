import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:universal_html/html.dart' as html;

class LocalStorageService {
  static const String _documentsKey = 'documents';
  static const String _signaturesKey = 'signatures';
  static const String _templatesKey = 'templates';
  static const String _settingsKey = 'settings';
  static const String _digitalSignaturesKey = 'digital_signatures';
  static const String _workflowsKey = 'signature_workflows';
  static const String _versionsKey = 'document_versions';
  static const String _commentsKey = 'document_comments';
  static const String _trackerKey = 'document_tracker';

  // Get the appropriate storage directory
  static Future<String> _getStorageDirectory() async {
    try {
      if (Platform.isAndroid || Platform.isIOS) {
        final directory = await getApplicationDocumentsDirectory();
        return directory.path;
      } else {
        // For web, use localStorage
        return '';
      }
    } catch (e) {
      // Fallback for web or unsupported platforms
      return '';
    }
  }

  // Save data to local storage
  static Future<void> saveData(String key, Map<String, dynamic> data) async {
    try {
      if (Platform.isAndroid || Platform.isIOS) {
        final prefs = await SharedPreferences.getInstance();
        final jsonString = jsonEncode(data);
        await prefs.setString(key, jsonString);
      } else {
        // Web storage
        final jsonString = jsonEncode(data);
        html.window.localStorage[key] = jsonString;
      }
    } catch (e) {
      print('Error saving data for key $key: $e');
    }
  }

  // Load data from local storage
  static Future<Map<String, dynamic>?> loadData(String key) async {
    try {
      if (Platform.isAndroid || Platform.isIOS) {
        final prefs = await SharedPreferences.getInstance();
        final jsonString = prefs.getString(key);
        if (jsonString != null) {
          return jsonDecode(jsonString);
        }
      } else {
        // Web storage
        final jsonString = html.window.localStorage[key];
        if (jsonString != null) {
          return jsonDecode(jsonString);
        }
      }
    } catch (e) {
      print('Error loading data for key $key: $e');
    }
    return null;
  }

  // Save file data
  static Future<String> saveFile(String fileName, Uint8List data) async {
    try {
      if (Platform.isAndroid || Platform.isIOS) {
        final directory = await getApplicationDocumentsDirectory();
        final file = File('${directory.path}/$fileName');
        await file.writeAsBytes(data);
        return file.path;
      } else {
        // For web, convert to data URL and store in localStorage
        final base64Data = base64Encode(data);
        final dataUrl = 'data:application/octet-stream;base64,$base64Data';
        html.window.localStorage['file_$fileName'] = dataUrl;
        return dataUrl;
      }
    } catch (e) {
      print('Error saving file $fileName: $e');
      return '';
    }
  }

  // Load file data
  static Future<Uint8List?> loadFile(String filePath) async {
    try {
      if (Platform.isAndroid || Platform.isIOS) {
        final file = File(filePath);
        if (await file.exists()) {
          return await file.readAsBytes();
        }
      } else {
        // For web, load from localStorage
        final dataUrl = html.window.localStorage['file_$filePath'];
        if (dataUrl != null && dataUrl.startsWith('data:')) {
          final base64Data = dataUrl.split(',')[1];
          return base64Decode(base64Data);
        }
      }
    } catch (e) {
      print('Error loading file $filePath: $e');
    }
    return null;
  }

  // Delete file
  static Future<void> deleteFile(String filePath) async {
    try {
      if (Platform.isAndroid || Platform.isIOS) {
        final file = File(filePath);
        if (await file.exists()) {
          await file.delete();
        }
      } else {
        // For web, remove from localStorage
        html.window.localStorage.remove('file_$filePath');
      }
    } catch (e) {
      print('Error deleting file $filePath: $e');
    }
  }

  // Get storage usage
  static Future<String> getStorageUsage() async {
    try {
      int totalSize = 0;
      
      try {
        if (Platform.isAndroid || Platform.isIOS) {
          final directory = await getApplicationDocumentsDirectory();
          final files = directory.listSync(recursive: true);
          
          for (final file in files) {
            if (file is File) {
              totalSize += await file.length();
            }
          }
          
          // Also check SharedPreferences
          final prefs = await SharedPreferences.getInstance();
          final keys = prefs.getKeys();
          for (final key in keys) {
            final value = prefs.getString(key);
            if (value != null) {
              totalSize += key.length + value.length;
            }
          }
        } else {
          // Web storage
          final keys = [
            _documentsKey, _signaturesKey, _templatesKey, _settingsKey,
            _digitalSignaturesKey, _workflowsKey, _versionsKey, _commentsKey, _trackerKey
          ];
          
          for (final key in keys) {
            final value = html.window.localStorage[key];
            if (value != null) {
              totalSize += key.length + value.length;
            }
          }
        }
      } catch (platformError) {
        // Fallback to web storage if platform detection fails
        final keys = [
          _documentsKey, _signaturesKey, _templatesKey, _settingsKey,
          _digitalSignaturesKey, _workflowsKey, _versionsKey, _commentsKey, _trackerKey
        ];
        
        for (final key in keys) {
          final value = html.window.localStorage[key];
          if (value != null) {
            totalSize += key.length + value.length;
          }
        }
      }
      
      // Convert to KB
      final kb = totalSize / 1024;
      return "${kb.toStringAsFixed(1)} KB";
    } catch (e) {
      print('Error calculating storage usage: $e');
      return "0 KB";
    }
  }

  // Clear all cache
  static Future<void> clearCache() async {
    try {
      if (Platform.isAndroid || Platform.isIOS) {
        final directory = await getApplicationDocumentsDirectory();
        final cacheDir = await getTemporaryDirectory();
        
        // Clear cache directory
        if (await cacheDir.exists()) {
          await cacheDir.delete(recursive: true);
        }
        
        // Clear specific cache files
        final files = directory.listSync();
        for (final file in files) {
          if (file is File && file.path.contains('cache')) {
            await file.delete();
          }
        }
      } else {
        // Web storage - clear cache keys
        final cacheKeys = [
          'cached_images', 'temp_documents', 'processed_images', 'thumbnail_cache'
        ];
        
        for (final key in cacheKeys) {
          html.window.localStorage.remove(key);
        }
      }
    } catch (e) {
      print('Error clearing cache: $e');
    }
  }

  // Optimize storage
  static Future<void> optimizeStorage() async {
    try {
      if (Platform.isAndroid || Platform.isIOS) {
        final directory = await getApplicationDocumentsDirectory();
        final files = directory.listSync();
        
        int removedCount = 0;
        final now = DateTime.now();
        
        for (final file in files) {
          if (file is File) {
            final stat = await file.stat();
            final age = now.difference(stat.modified);
            
            // Remove files older than 30 days
            if (age.inDays > 30) {
              await file.delete();
              removedCount++;
            }
          }
        }
        
        print('Optimized storage: removed $removedCount old files');
      } else {
        // Web storage optimization
        final keysToRemove = [
          'old_signatures', 'temp_uploads', 'expired_documents', 'duplicate_images'
        ];
        
        int removedCount = 0;
        for (final key in keysToRemove) {
          if (html.window.localStorage.containsKey(key)) {
            html.window.localStorage.remove(key);
            removedCount++;
          }
        }
        
        print('Optimized storage: removed $removedCount items');
      }
    } catch (e) {
      print('Error optimizing storage: $e');
    }
  }

  // Export data for backup
  static Future<Map<String, dynamic>> exportData() async {
    try {
      final data = <String, dynamic>{};
      
      final keys = [
        _documentsKey, _signaturesKey, _templatesKey, _settingsKey,
        _digitalSignaturesKey, _workflowsKey, _versionsKey, _commentsKey, _trackerKey
      ];
      
      for (final key in keys) {
        final keyData = await loadData(key);
        if (keyData != null) {
          data[key] = keyData;
        }
      }
      
      return data;
    } catch (e) {
      print('Error exporting data: $e');
      return {};
    }
  }

  // Import data from backup
  static Future<void> importData(Map<String, dynamic> data) async {
    try {
      for (final entry in data.entries) {
        await saveData(entry.key, entry.value);
      }
    } catch (e) {
      print('Error importing data: $e');
    }
  }
}
