import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// A remotely configurable feature flag can restrict AI, but never enable it
/// without the user's own consent. Offline defaults keep basic insights usable.
final cloudAiEnabledProvider = FutureProvider<bool>((ref) async {
  try {
    final config = FirebaseRemoteConfig.instance;
    await config.setDefaults({'cloud_ai_enabled': true});
    await config.setConfigSettings(
      RemoteConfigSettings(
        fetchTimeout: const Duration(seconds: 8),
        minimumFetchInterval: const Duration(minutes: 5),
      ),
    );
    try {
      await config.fetchAndActivate();
    } catch (_) {
      /* cached defaults */
    }
    return config.getBool('cloud_ai_enabled');
  } catch (_) {
    return true;
  }
});
