import 'dart:async';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:universal_html/html.dart' as html;

class StorageMonitorService {
  static Timer? _monitorTimer;
  static final List<Function(String)> _listeners = [];
  static String _lastStorageValue = "0 KB";

  static void addListener(Function(String) listener) {
    _listeners.add(listener);
  }

  static void removeListener(Function(String) listener) {
    _listeners.remove(listener);
  }

  static void startMonitoring() {
    _monitorTimer = Timer.periodic(
      const Duration(seconds: 30), // Check every 30 seconds
      (timer) => _checkStorageUsage(),
    );
  }

  static void stopMonitoring() {
    _monitorTimer?.cancel();
    _monitorTimer = null;
  }

  static Future<void> _checkStorageUsage() async {
    try {
      final currentStorage = await _calculateStorageUsage();
      
      // Only notify if storage usage has changed significantly
      if (currentStorage != _lastStorageValue) {
        _lastStorageValue = currentStorage;
        for (final listener in _listeners) {
          listener(currentStorage);
        }
      }
    } catch (e) {
      print('Error monitoring storage: $e');
    }
  }

  static Future<String> _calculateStorageUsage() async {
    try {
      int totalSize = 0;
      
      if (Platform.isAndroid || Platform.isIOS) {
        // Mobile platforms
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
        // Web platform
        final keys = [
          'documents', 'signatures', 'templates', 'settings',
          'digital_signatures', 'signature_workflows', 'document_versions',
          'document_comments', 'multi_party_documents', 'document_tracker'
        ];
        
        for (final key in keys) {
          final value = html.window.localStorage[key];
          if (value != null) {
            totalSize += key.length + value.length;
          }
        }
      }
      
      // Convert to appropriate unit
      if (totalSize < 1024) {
        return "${totalSize} B";
      } else if (totalSize < 1024 * 1024) {
        final kb = totalSize / 1024;
        return "${kb.toStringAsFixed(1)} KB";
      } else {
        final mb = totalSize / (1024 * 1024);
        return "${mb.toStringAsFixed(1)} MB";
      }
    } catch (e) {
      print('Error calculating storage usage: $e');
      return "0 KB";
    }
  }

  static Future<String> getCurrentStorageUsage() async {
    return await _calculateStorageUsage();
  }

  static Future<Map<String, dynamic>> getStorageBreakdown() async {
    try {
      final breakdown = <String, int>{};
      
      if (Platform.isAndroid || Platform.isIOS) {
        final directory = await getApplicationDocumentsDirectory();
        final files = directory.listSync(recursive: true);
        
        for (final file in files) {
          if (file is File) {
            final path = file.path;
            final size = await file.length();
            
            if (path.contains('documents')) {
              breakdown['documents'] = (breakdown['documents'] ?? 0) + size;
            } else if (path.contains('signatures')) {
              breakdown['signatures'] = (breakdown['signatures'] ?? 0) + size;
            } else if (path.contains('templates')) {
              breakdown['templates'] = (breakdown['templates'] ?? 0) + size;
            } else if (path.contains('cache')) {
              breakdown['cache'] = (breakdown['cache'] ?? 0) + size;
            } else {
              breakdown['other'] = (breakdown['other'] ?? 0) + size;
            }
          }
        }
      } else {
        // Web platform breakdown
        final keys = [
          'documents', 'signatures', 'templates', 'settings',
          'digital_signatures', 'signature_workflows', 'document_versions',
          'document_comments', 'multi_party_documents', 'document_tracker'
        ];
        
        for (final key in keys) {
          final value = html.window.localStorage[key];
          if (value != null) {
            breakdown[key] = key.length + value.length;
          }
        }
      }
      
      return breakdown;
    } catch (e) {
      print('Error getting storage breakdown: $e');
      return {};
    }
  }

  static void dispose() {
    stopMonitoring();
    _listeners.clear();
  }
}
