import 'dart:ui';

import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';

/// Demo telemetry is explicitly activated at build time. No journal content,
/// account identifier, mood value, tag or note is ever included in events.
class DemoTelemetry {
  static const enabled = bool.fromEnvironment('MENTAL_ZEN_DEMO_TELEMETRY');
  static bool get supported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  static Future<void> initialize() async {
    if (!supported) return;
    try {
      await FirebaseAnalytics.instance.setAnalyticsCollectionEnabled(enabled);
      await FirebaseCrashlytics.instance.setCrashlyticsCollectionEnabled(
        enabled,
      );
      if (!enabled) return;
      final old = FlutterError.onError;
      FlutterError.onError = (details) {
        old?.call(details);
        FirebaseCrashlytics.instance.recordError(
          StateError('Flutter framework error'),
          details.stack,
          fatal: true,
        );
      };
      PlatformDispatcher.instance.onError = (error, stack) {
        FirebaseCrashlytics.instance.recordError(
          StateError('Unhandled application error'),
          stack,
          fatal: true,
        );
        return true;
      };
    } catch (_) {
      /* optional telemetry must not block startup */
    }
  }

  static Future<void> event(String name) async {
    if (!enabled || !supported) return;
    if (!{
      'check_in_completed',
      'journal_saved',
      'insight_viewed',
    }.contains(name))
      return;
    try {
      await FirebaseAnalytics.instance.logEvent(name: name);
    } catch (_) {}
  }

  static void testCrash() {
    if (enabled && supported) FirebaseCrashlytics.instance.crash();
  }
}
