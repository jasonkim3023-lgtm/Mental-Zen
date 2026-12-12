import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import 'reminder_time.dart';

/// Daily check-in reminder (local scheduled notification) plus FCM setup
/// for the "weekly insight ready" push sent by the Cloud Function.
///
/// Settings live on users/{uid}: `remindersEnabled` (bool) and
/// `reminderTime` ("HH:mm"); the FCM token is stored as `fcmToken`.
class ReminderService {
  ReminderService({
    FlutterLocalNotificationsPlugin? notifications,
    FirebaseMessaging? messaging,
    FirebaseFirestore? firestore,
  })  : _notifications = notifications ?? FlutterLocalNotificationsPlugin(),
        _messaging = messaging ?? FirebaseMessaging.instance,
        _db = firestore ?? FirebaseFirestore.instance;

  final FlutterLocalNotificationsPlugin _notifications;
  final FirebaseMessaging _messaging;
  final FirebaseFirestore _db;

  static const int _dailyReminderId = 1001;
  static const _channel = AndroidNotificationDetails(
    'mental_zen_reminders',
    'Reminders',
    channelDescription: 'Daily check-in reminder and weekly insight alerts',
    importance: Importance.defaultImportance,
    priority: Priority.defaultPriority,
  );
  static const _details = NotificationDetails(
    android: _channel,
    iOS: DarwinNotificationDetails(),
  );

  bool _initialized = false;

  /// Call once after sign-in (e.g. from the home screen or main()).
  Future<void> init(String uid) async {
    if (_initialized) return;
    _initialized = true;
    tzdata.initializeTimeZones();

    await _notifications.initialize(const InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      ),
    ));

    // FCM: store this device's token so the weekly-insight Function can push.
    try {
      final token = await _messaging.getToken();
      if (token != null) await _saveToken(uid, token);
      _messaging.onTokenRefresh.listen((t) => _saveToken(uid, t));
    } catch (e) {
      debugPrint('FCM token unavailable: $e'); // e.g. no Play services / offline
    }

    // Show pushes that arrive while the app is open.
    FirebaseMessaging.onMessage.listen((message) {
      final n = message.notification;
      if (n == null) return;
      _notifications.show(message.hashCode, n.title, n.body, _details);
    });

    // Re-apply the saved reminder (schedules are lost on reinstall).
    final doc = await _db.collection('users').doc(uid).get();
    final data = doc.data() ?? {};
    if (data['remindersEnabled'] == true) {
      final time = ReminderTime.parse(data['reminderTime'] as String?) ?? ReminderTime.defaultTime;
      await _schedule(time);
    }
  }

  Future<void> _saveToken(String uid, String token) => _db
      .collection('users')
      .doc(uid)
      .set({'fcmToken': token, 'fcmUpdatedAt': FieldValue.serverTimestamp()},
          SetOptions(merge: true));

  /// Asks the OS for notification permission. Returns true if granted.
  Future<bool> requestPermission() async {
    final settings = await _messaging.requestPermission(alert: true, badge: true, sound: true);
    final android = _notifications.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    final androidOk = await android?.requestNotificationsPermission() ?? true;
    return androidOk &&
        settings.authorizationStatus != AuthorizationStatus.denied;
  }

  /// Turns the daily reminder on at [time] and saves the setting.
  /// Returns false (and saves nothing) if the user denied permission.
  Future<bool> enable(String uid, TimeOfDay time) async {
    if (!await requestPermission()) return false;
    await _schedule(time);
    await _db.collection('users').doc(uid).set(
      {'remindersEnabled': true, 'reminderTime': ReminderTime.format(time)},
      SetOptions(merge: true),
    );
    return true;
  }

  /// Turns the daily reminder off (opt-out) and saves the setting.
  Future<void> disable(String uid) async {
    await _notifications.cancel(_dailyReminderId);
    await _db
        .collection('users')
        .doc(uid)
        .set({'remindersEnabled': false}, SetOptions(merge: true));
  }

  Future<void> _schedule(TimeOfDay time) async {
    await _notifications.cancel(_dailyReminderId);
    final next = ReminderTime.nextInstance(time, DateTime.now());
    await _notifications.zonedSchedule(
      _dailyReminderId,
      'Time for your check-in',
      'How are you feeling today? It only takes 30 seconds.',
      tz.TZDateTime.from(next, tz.UTC),
      _details,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.time, // repeat daily
    );
  }
}

final reminderServiceProvider = Provider<ReminderService>((ref) => ReminderService());
