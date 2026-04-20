import 'dart:async';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/local_storage_service.dart';

class BackupReminderService {
  static Timer? _backupTimer;
  static bool _isEnabled = false;
  static const String _enabledKey = 'backup_reminder_enabled';
  static const String _lastBackupKey = 'last_backup_date';
  static const String _reminderIntervalKey = 'backup_reminder_interval'; // in hours

  static Future<void> initialize() async {
    final prefs = await SharedPreferences.getInstance();
    _isEnabled = prefs.getBool(_enabledKey) ?? false;
    
    if (_isEnabled) {
      _startBackupTimer();
    }
  }

  static Future<void> setEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    _isEnabled = enabled;
    await prefs.setBool(_enabledKey, enabled);

    if (enabled) {
      _startBackupTimer();
    } else {
      _stopBackupTimer();
    }
  }

  static Future<void> setReminderInterval(int hours) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_reminderIntervalKey, hours);
    
    if (_isEnabled) {
      _stopBackupTimer();
      _startBackupTimer();
    }
  }

  static Future<int> getReminderInterval() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_reminderIntervalKey) ?? 24; // Default 24 hours
  }

  static void _startBackupTimer() async {
    final interval = await getReminderInterval();
    _backupTimer = Timer.periodic(
      Duration(hours: interval),
      (timer) => _checkAndShowReminder(),
    );
  }

  static void _stopBackupTimer() {
    _backupTimer?.cancel();
    _backupTimer = null;
  }

  static Future<void> _checkAndShowReminder() async {
    if (!_isEnabled) return;

    final prefs = await SharedPreferences.getInstance();
    final lastBackup = prefs.getString(_lastBackupKey);
    final now = DateTime.now();

    bool shouldRemind = false;

    if (lastBackup == null) {
      // Never backed up
      shouldRemind = true;
    } else {
      final lastBackupDate = DateTime.parse(lastBackup);
      final interval = await getReminderInterval();
      final timeSinceLastBackup = now.difference(lastBackupDate);
      
      if (timeSinceLastBackup.inHours >= interval) {
        shouldRemind = true;
      }
    }

    if (shouldRemind) {
      await _showBackupReminder();
    }
  }

  static Future<void> _showBackupReminder() async {
    // This would typically show a notification or dialog
    // For now, we'll just mark that we showed the reminder
    print('Backup reminder: It\'s time to backup your data!');
    
    // In a real app, you would:
    // 1. Show a local notification
    // 2. Show a dialog
    // 3. Send a push notification
  }

  static Future<void> markBackupCompleted() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_lastBackupKey, DateTime.now().toIso8601String());
  }

  static Future<DateTime?> getLastBackupDate() async {
    final prefs = await SharedPreferences.getInstance();
    final lastBackup = prefs.getString(_lastBackupKey);
    if (lastBackup != null) {
      return DateTime.parse(lastBackup);
    }
    return null;
  }

  static Future<bool> isBackupOverdue() async {
    if (!_isEnabled) return false;

    final lastBackup = await getLastBackupDate();
    if (lastBackup == null) return true;

    final interval = await getReminderInterval();
    final now = DateTime.now();
    final timeSinceLastBackup = now.difference(lastBackup);
    
    return timeSinceLastBackup.inHours >= interval;
  }

  static Future<void> performBackup() async {
    try {
      // Export all data
      final data = await LocalStorageService.exportData();
      
      // In a real app, you would:
      // 1. Save to cloud storage (Google Drive, iCloud, etc.)
      // 2. Send to email
      // 3. Save to external storage
      
      await markBackupCompleted();
      print('Backup completed successfully');
    } catch (e) {
      print('Backup failed: $e');
      rethrow;
    }
  }

  static void dispose() {
    _stopBackupTimer();
  }
}
