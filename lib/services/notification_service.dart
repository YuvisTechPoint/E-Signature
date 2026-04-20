import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:timezone/timezone.dart' as tz;
import 'dart:convert';

enum NotificationType {
  documentSigned,
  signingReminder,
  backupComplete,
  syncComplete,
  documentShared,
  workflowUpdate,
  deadlineApproaching,
  newComment,
}

class NotificationService {
  static final FlutterLocalNotificationsPlugin _notificationsPlugin =
      FlutterLocalNotificationsPlugin();
  
  // Firebase messaging (only available on non-web platforms)
  static FirebaseMessaging? _firebaseMessaging;
  
  static bool _initialized = false;
  static bool _firebaseInitialized = false;
  static String? _fcmToken;

  // Initialize notification service
  static Future<void> initialize() async {
    if (_initialized) return;

    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );
    
    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _notificationsPlugin.initialize(
      initSettings,
      onDidReceiveNotificationResponse: _onNotificationTapped,
    );

    _initialized = true;
    
    // Initialize Firebase for push notifications (non-web only)
    if (!kIsWeb) {
      await initializeFirebase();
    }
  }

  // Initialize Firebase (non-web only)
  static Future<void> initializeFirebase() async {
    if (kIsWeb || _firebaseInitialized) return;
    
    try {
      await Firebase.initializeApp();
      _firebaseMessaging = FirebaseMessaging.instance;
      await _requestPushNotificationPermission();
      _setupFirebaseMessaging();
      _firebaseInitialized = true;
    } catch (e) {
      print('Firebase initialization failed: $e');
    }
  }

  // Request push notification permission
  static Future<void> _requestPushNotificationPermission() async {
    if (kIsWeb || _firebaseMessaging == null) return;
    
    try {
      final settings = await _firebaseMessaging!.requestPermission(
        alert: true,
        badge: true,
        sound: true,
        provisional: false,
      );
      
      if (settings.authorizationStatus == AuthorizationStatus.authorized) {
        print('Push notification permission granted');
        _fcmToken = await _firebaseMessaging!.getToken();
        print('FCM Token: $_fcmToken');
      } else {
        print('Push notification permission denied');
      }
    } catch (e) {
      print('Error requesting push notification permission: $e');
    }
  }

  // Setup Firebase messaging handlers
  static void _setupFirebaseMessaging() {
    if (kIsWeb || _firebaseMessaging == null) return;
    
    // Handle foreground messages
    FirebaseMessaging.onMessage.listen(_handleForegroundMessage);
    
    // Handle background messages
    FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);
    
    // Handle notification taps when app is in background
    FirebaseMessaging.onMessageOpenedApp.listen(_handleNotificationTap);
  }

  // Handle foreground messages
  static void _handleForegroundMessage(RemoteMessage message) {
    print('Received foreground message: ${message.messageId}');
    // Show local notification for foreground messages
    showNotification(
      id: message.hashCode,
      title: message.notification?.title ?? 'New Message',
      body: message.notification?.body ?? 'You have a new notification',
      type: _getNotificationTypeFromData(message.data),
    );
  }

  // Handle notification tap
  static void _handleNotificationTap(RemoteMessage message) {
    print('Notification tapped: ${message.messageId}');
    // Handle navigation based on notification data
  }

  // Get notification type from message data
  static NotificationType _getNotificationTypeFromData(Map<String, dynamic> data) {
    final type = data['type'] as String?;
    switch (type) {
      case 'document_signed':
        return NotificationType.documentSigned;
      case 'signing_reminder':
        return NotificationType.signingReminder;
      case 'backup_complete':
        return NotificationType.backupComplete;
      case 'sync_complete':
        return NotificationType.syncComplete;
      case 'document_shared':
        return NotificationType.documentShared;
      case 'workflow_update':
        return NotificationType.workflowUpdate;
      case 'deadline_approaching':
        return NotificationType.deadlineApproaching;
      case 'new_comment':
        return NotificationType.newComment;
      default:
        return NotificationType.documentSigned;
    }
  }

  // Background message handler
  static Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
    await Firebase.initializeApp();
    print('Handling background message: ${message.messageId}');
  }

  // Request permissions
  static Future<bool> requestPermissions() async {
    final result = await _notificationsPlugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();
    
    return result ?? false;
  }

  // Show notification
  static Future<void> showNotification({
    required int id,
    required String title,
    required String body,
    NotificationType type = NotificationType.documentSigned,
    String? payload,
  }) async {
    await initialize();

    final androidDetails = AndroidNotificationDetails(
      'pdf_scanner_channel',
      'PDF Scanner',
      channelDescription: 'PDF Scanner App Notifications',
      importance: Importance.high,
      priority: Priority.high,
      icon: '@mipmap/ic_launcher',
      color: _getColorForType(type),
    );

    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    final details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    await _notificationsPlugin.show(
      id,
      title,
      body,
      details,
      payload: payload,
    );
  }

  // Show scheduled notification
  static Future<void> scheduleNotification({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledDate,
    NotificationType type = NotificationType.signingReminder,
    String? payload,
  }) async {
    await initialize();

    final androidDetails = AndroidNotificationDetails(
      'pdf_scanner_scheduled',
      'Scheduled Notifications',
      channelDescription: 'Scheduled reminders and alerts',
      importance: Importance.high,
      priority: Priority.high,
      icon: '@mipmap/ic_launcher',
      color: _getColorForType(type),
    );

    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    final details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    // Note: This requires additional setup for scheduled notifications
    // For now, we'll just show it immediately as a placeholder
    await _notificationsPlugin.show(
      id,
      title,
      body,
      details,
      payload: payload,
    );
  }

  // Show progress notification
  static Future<void> showProgressNotification({
    required int id,
    required String title,
    required String body,
    required int progress,
    required int maxProgress,
  }) async {
    await initialize();

    final androidDetails = AndroidNotificationDetails(
      'pdf_scanner_progress',
      'Progress Notifications',
      channelDescription: 'Shows progress of ongoing operations',
      importance: Importance.low,
      priority: Priority.low,
      showProgress: true,
      maxProgress: maxProgress,
      progress: progress,
      onlyAlertOnce: true,
    );

    const iosDetails = DarwinNotificationDetails();

    final details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    await _notificationsPlugin.show(
      id,
      title,
      body,
      details,
    );
  }

  // Cancel notification
  static Future<void> cancelNotification(int id) async {
    await _notificationsPlugin.cancel(id);
  }

  // Cancel all notifications
  static Future<void> cancelAllNotifications() async {
    await _notificationsPlugin.cancelAll();
  }

  // Get active notifications
  static Future<List<ActiveNotification>> getActiveNotifications() async {
    final androidImpl = _notificationsPlugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
    
    if (androidImpl != null) {
      return await androidImpl.getActiveNotifications();
    }
    
    return [];
  }

  // Get pending notifications
  static Future<List<PendingNotificationRequest>> getPendingNotifications() async {
    return await _notificationsPlugin.pendingNotificationRequests();
  }

  // Document signed notification
  static Future<void> notifyDocumentSigned({
    required String documentName,
    required String signedBy,
  }) async {
    await showNotification(
      id: DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title: 'Document Signed',
      body: '$documentName was signed by $signedBy',
      type: NotificationType.documentSigned,
      payload: 'document_signed',
    );
  }

  // Signing reminder notification
  static Future<void> notifySigningReminder({
    required String documentName,
    required DateTime deadline,
  }) async {
    final daysLeft = deadline.difference(DateTime.now()).inDays;
    
    await showNotification(
      id: DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title: 'Signing Reminder',
      body: 'Don\'t forget to sign $documentName ($daysLeft days left)',
      type: NotificationType.signingReminder,
      payload: 'signing_reminder',
    );
  }

  // Backup complete notification
  static Future<void> notifyBackupComplete({
    required int documentsCount,
    required String provider,
  }) async {
    await showNotification(
      id: DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title: 'Backup Complete',
      body: '$documentsCount documents backed up to $provider',
      type: NotificationType.backupComplete,
      payload: 'backup_complete',
    );
  }

  // Sync complete notification
  static Future<void> notifySyncComplete({
    required int documentsCount,
  }) async {
    await showNotification(
      id: DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title: 'Sync Complete',
      body: '$documentsCount documents synced successfully',
      type: NotificationType.syncComplete,
      payload: 'sync_complete',
    );
  }

  // Document shared notification
  static Future<void> notifyDocumentShared({
    required String documentName,
    required String sharedWith,
  }) async {
    await showNotification(
      id: DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title: 'Document Shared',
      body: '$documentName was shared with $sharedWith',
      type: NotificationType.documentShared,
      payload: 'document_shared',
    );
  }

  // Workflow update notification
  static Future<void> notifyWorkflowUpdate({
    required String workflowName,
    required String status,
  }) async {
    await showNotification(
      id: DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title: 'Workflow Update',
      body: '$workflowName is now $status',
      type: NotificationType.workflowUpdate,
      payload: 'workflow_update',
    );
  }

  // Deadline approaching notification
  static Future<void> notifyDeadlineApproaching({
    required String documentName,
    required DateTime deadline,
  }) async {
    final hoursLeft = deadline.difference(DateTime.now()).inHours;
    
    await showNotification(
      id: DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title: 'Deadline Approaching',
      body: '$documentName deadline in $hoursLeft hours',
      type: NotificationType.deadlineApproaching,
      payload: 'deadline_approaching',
    );
  }

  // New comment notification
  static Future<void> notifyNewComment({
    required String documentName,
    required String commentBy,
  }) async {
    await showNotification(
      id: DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title: 'New Comment',
      body: '$commentBy commented on $documentName',
      type: NotificationType.newComment,
      payload: 'new_comment',
    );
  }

  // Schedule daily reminders
  static Future<void> scheduleDailyReminder({
    required String title,
    required String body,
    required TimeOfDay time,
  }) async {
    // Implementation for daily reminders
    print('Scheduling daily reminder: $title at ${time.hour}:${time.minute}');
  }

  // Schedule deadline reminders
  static Future<void> scheduleDeadlineReminder({
    required String documentName,
    required DateTime deadline,
  }) async {
    // Schedule notification 24 hours before deadline
    final reminderTime = deadline.subtract(const Duration(hours: 24));
    
    if (reminderTime.isAfter(DateTime.now())) {
      await scheduleNotification(
        id: deadline.millisecondsSinceEpoch ~/ 1000,
        title: 'Deadline Tomorrow',
        body: '$documentName is due tomorrow',
        scheduledDate: reminderTime,
        type: NotificationType.deadlineApproaching,
      );
    }
  }

  // Get notification statistics
  static Future<Map<String, dynamic>> getNotificationStatistics() async {
    final active = await getActiveNotifications();
    final pending = await getPendingNotifications();
    
    return {
      'totalSent': 0, // Would need to track this
      'activeNotifications': active.length,
      'pendingNotifications': pending.length,
      'documentSignedNotifications': 0,
      'reminders': 0,
      'backupNotifications': 0,
      'syncNotifications': 0,
    };
  }

  // Handle notification tap
  static void _onNotificationTapped(NotificationResponse response) {
    final payload = response.payload;
    print('Notification tapped: $payload');
    
    // In a real implementation, you would navigate to appropriate screen
    // based on the payload
  }

  // Get color for notification type
  static Color _getColorForType(NotificationType type) {
    switch (type) {
      case NotificationType.documentSigned:
        return Colors.green;
      case NotificationType.signingReminder:
        return Colors.orange;
      case NotificationType.backupComplete:
        return Colors.blue;
      case NotificationType.syncComplete:
        return Colors.cyan;
      case NotificationType.documentShared:
        return Colors.purple;
      case NotificationType.workflowUpdate:
        return Colors.indigo;
      case NotificationType.deadlineApproaching:
        return Colors.red;
      case NotificationType.newComment:
        return Colors.teal;
    }
  }

  // Enable/disable notifications
  static Future<void> setNotificationsEnabled(bool enabled) async {
    // In a real implementation, you would store this preference
    print('Notifications ${enabled ? 'enabled' : 'disabled'}');
  }

  // Check if notifications are enabled
  static Future<bool> areNotificationsEnabled() async {
    // In a real implementation, you would check stored preference
    return true;
  }

  // Initialize Firebase for push notifications
  static Future<void> initializeFirebase() async {
    if (_firebaseInitialized) return;
    
    try {
      await Firebase.initializeApp();
      _firebaseInitialized = true;
      
      // Get FCM token
      _fcmToken = await _firebaseMessaging.getToken();
      print('FCM Token: $_fcmToken');
      
      // Configure message handlers
      FirebaseMessaging.onMessage.listen(_handleForegroundMessage);
      FirebaseMessaging.onMessageOpenedApp.listen(_handleBackgroundMessage);
      FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);
      
      // Request permission for push notifications
      await _requestPushNotificationPermission();
    } catch (e) {
      print('Error initializing Firebase: $e');
    }
  }

  // Request push notification permission
  static Future<bool> _requestPushNotificationPermission() async {
    try {
      final settings = await _firebaseMessaging.requestPermission(
        alert: true,
        announcement: false,
        badge: true,
        carPlay: false,
        criticalAlert: false,
        provisional: false,
        sound: true,
      );
      
      return settings.authorizationStatus == AuthorizationStatus.authorized;
    } catch (e) {
      print('Error requesting push notification permission: $e');
      return false;
    }
  }

  // Handle foreground messages
  static void _handleForegroundMessage(RemoteMessage message) {
    print('Received foreground message: ${message.messageId}');
    
    // Show local notification for foreground messages
    showNotification(
      id: message.hashCode,
      title: message.notification?.title ?? 'New Notification',
      body: message.notification?.body ?? 'You have a new notification',
      type: _getNotificationTypeFromData(message.data),
      payload: jsonEncode(message.data),
    );
  }

  // Handle background messages
  static void _handleBackgroundMessage(RemoteMessage message) {
    print('Received background message: ${message.messageId}');
    // Handle navigation or other actions based on message data
  }

  // Background message handler
  static Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
    await Firebase.initializeApp();
    print('Handling background message: ${message.messageId}');
  }

  // Get notification type from message data
  static NotificationType _getNotificationTypeFromData(Map<String, dynamic> data) {
    final type = data['type'] as String?;
    switch (type) {
      case 'document_signed':
        return NotificationType.documentSigned;
      case 'signing_reminder':
        return NotificationType.signingReminder;
      case 'backup_complete':
        return NotificationType.backupComplete;
      case 'sync_complete':
        return NotificationType.syncComplete;
      case 'document_shared':
        return NotificationType.documentShared;
      case 'workflow_update':
        return NotificationType.workflowUpdate;
      case 'deadline_approaching':
        return NotificationType.deadlineApproaching;
      case 'new_comment':
        return NotificationType.newComment;
      default:
        return NotificationType.documentSigned;
    }
  }

  // Send push notification to specific device
  static Future<void> sendPushNotification({
    required String fcmToken,
    required String title,
    required String body,
    NotificationType type = NotificationType.documentSigned,
    Map<String, dynamic>? data,
  }) async {
    // In a real implementation, you would send this to your backend server
    // which would then send the push notification via Firebase Admin SDK
    print('Sending push notification to $fcmToken: $title');
  }

  // Schedule recurring notification
  static Future<void> scheduleRecurringNotification({
    required int id,
    required String title,
    required String body,
    required TimeOfDay time,
    required List<int> daysOfWeek, // 1-7 (Monday-Sunday)
    NotificationType type = NotificationType.signingReminder,
  }) async {
    await initialize();

    final androidDetails = AndroidNotificationDetails(
      'pdf_scanner_recurring',
      'Recurring Notifications',
      channelDescription: 'Recurring reminders and alerts',
      importance: Importance.high,
      priority: Priority.high,
      icon: '@mipmap/ic_launcher',
      color: _getColorForType(type),
    );

    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    final details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    // Schedule for each day of the week
    for (final day in daysOfWeek) {
      await _notificationsPlugin.zonedSchedule(
        id + day, // Unique ID for each day
        title,
        body,
        _nextInstanceOfTime(time, day),
        details,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: DateTimeComponents.time,
      );
    }
  }

  // Calculate next instance of time for a specific day of week
  static DateTime _nextInstanceOfTime(TimeOfDay time, int dayOfWeek) {
    final now = DateTime.now();
    final scheduled = DateTime(now.year, now.month, now.day, time.hour, time.minute);
    
    // Find next occurrence of the specified day of week
    int daysUntilTarget = (dayOfWeek - now.weekday) % 7;
    if (daysUntilTarget == 0 && scheduled.isBefore(now)) {
      daysUntilTarget = 7;
    }
    
    return scheduled.add(Duration(days: daysUntilTarget));
  }

  // Schedule notification with custom interval
  static Future<void> scheduleCustomIntervalNotification({
    required int id,
    required String title,
    required String body,
    required Duration interval,
    int? repeatCount,
    NotificationType type = NotificationType.signingReminder,
  }) async {
    await initialize();

    final androidDetails = AndroidNotificationDetails(
      'pdf_scanner_interval',
      'Interval Notifications',
      channelDescription: 'Custom interval notifications',
      importance: Importance.high,
      priority: Priority.high,
      icon: '@mipmap/ic_launcher',
      color: _getColorForType(type),
    );

    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    final details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    // Schedule first notification
    await _notificationsPlugin.zonedSchedule(
      id,
      title,
      body,
      tz.TZDateTime.now(tz.local).add(interval),
      details,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
    );

    // Schedule repeat notifications if specified
    if (repeatCount != null && repeatCount > 0) {
      for (int i = 1; i <= repeatCount; i++) {
        await _notificationsPlugin.zonedSchedule(
          id + i,
          title,
          body,
          tz.TZDateTime.now(tz.local).add(interval * (i + 1)),
          details,
          androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
          uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
        );
      }
    }
  }

  // Schedule notification based on document deadline
  static Future<void> scheduleDeadlineNotifications({
    required String documentId,
    required String documentName,
    required DateTime deadline,
  }) async {
    final now = DateTime.now();
    final timeUntilDeadline = deadline.difference(now);
    
    // Schedule notifications at different intervals before deadline
    final intervals = [
      Duration(days: 7),   // 1 week before
      Duration(days: 3),   // 3 days before
      Duration(days: 1),   // 1 day before
      Duration(hours: 2),  // 2 hours before
      Duration(minutes: 30), // 30 minutes before
    ];
    
    for (int i = 0; i < intervals.length; i++) {
      final notificationTime = deadline.subtract(intervals[i]);
      
      if (notificationTime.isAfter(now)) {
        await scheduleNotification(
          id: documentId.hashCode + i,
          title: 'Document Deadline Reminder',
          body: '$documentName is due in ${_formatDuration(intervals[i])}',
          scheduledDate: notificationTime,
          type: NotificationType.deadlineApproaching,
          payload: 'document_deadline_$documentId',
        );
      }
    }
  }

  // Format duration for display
  static String _formatDuration(Duration duration) {
    if (duration.inDays > 0) {
      return '${duration.inDays} day${duration.inDays == 1 ? '' : 's'}';
    } else if (duration.inHours > 0) {
      return '${duration.inHours} hour${duration.inHours == 1 ? '' : 's'}';
    } else {
      return '${duration.inMinutes} minute${duration.inMinutes == 1 ? '' : 's'}';
    }
  }

  // Schedule smart reminders based on user behavior
  static Future<void> scheduleSmartReminders({
    required String documentId,
    required String documentName,
    required DateTime deadline,
    Map<String, dynamic>? userPreferences,
  }) async {
    // Analyze user behavior patterns (in a real app, this would be more sophisticated)
    final userResponseTime = userPreferences?['avgResponseTime'] as int? ?? 24; // hours
    final preferredTime = userPreferences?['preferredTime'] as TimeOfDay? ?? const TimeOfDay(hour: 9, minute: 0);
    
    // Schedule reminders based on user's typical response time
    final reminderTime = deadline.subtract(Duration(hours: userResponseTime));
    
    if (reminderTime.isAfter(DateTime.now())) {
      await scheduleNotification(
        id: documentId.hashCode,
        title: 'Document Signature Reminder',
        body: '$documentName needs your signature',
        scheduledDate: reminderTime,
        type: NotificationType.signingReminder,
        payload: 'smart_reminder_$documentId',
      );
    }
  }

  // Get FCM token for push notifications
  static Future<String?> getFCMToken() async {
    if (kIsWeb) {
      print('FCM not available on web platform');
      return null;
    }
    
    if (!_firebaseInitialized) {
      await initializeFirebase();
    }
    return _fcmToken;
  }

  // Subscribe to topic for group notifications
  static Future<void> subscribeToTopic(String topic) async {
    if (kIsWeb || _firebaseMessaging == null) {
      print('Firebase messaging not available on web platform');
      return;
    }
    
    try {
      await _firebaseMessaging!.subscribeToTopic(topic);
      print('Subscribed to topic: $topic');
    } catch (e) {
      print('Error subscribing to topic: $e');
    }
  }

  // Unsubscribe from topic
  static Future<void> unsubscribeFromTopic(String topic) async {
    if (kIsWeb || _firebaseMessaging == null) {
      print('Firebase messaging not available on web platform');
      return;
    }
    
    try {
      await _firebaseMessaging!.unsubscribeFromTopic(topic);
      print('Unsubscribed from topic: $topic');
    } catch (e) {
      print('Error unsubscribing from topic: $e');
    }
  }

  // Send notification to topic
  static Future<void> sendTopicNotification({
    required String topic,
    required String title,
    required String body,
    NotificationType type = NotificationType.workflowUpdate,
    Map<String, dynamic>? data,
  }) async {
    // In a real implementation, you would send this to your backend server
    print('Sending topic notification to $topic: $title');
  }

  // Get notification analytics
  static Future<Map<String, dynamic>> getNotificationAnalytics() async {
    final active = await getActiveNotifications();
    final pending = await getPendingNotifications();
    
    return {
      'activeNotifications': active.length,
      'pendingNotifications': pending.length,
      'fcmToken': _fcmToken,
      'firebaseInitialized': _firebaseInitialized,
      'localNotificationsEnabled': await areNotificationsEnabled(),
      'pushNotificationsEnabled': _firebaseInitialized,
    };
  }

  // Clear all scheduled notifications
  static Future<void> clearAllScheduledNotifications() async {
    await _notificationsPlugin.cancelAll();
  }

  // Clear notifications for specific document
  static Future<void> clearDocumentNotifications(String documentId) async {
    // Cancel all notifications with document ID in payload
    final pending = await getPendingNotifications();
    for (final notification in pending) {
      if (notification.payload?.contains(documentId) == true) {
        await cancelNotification(notification.id);
      }
    }
  }
}
