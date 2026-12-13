import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../../data/providers.dart';
import '../../data/demo_telemetry.dart';
import '../reminders/reminder_service.dart';
import '../reminders/reminder_time.dart';
import 'data_export.dart';

/// App theme from users/{uid}.theme ("system" | "light" | "dark").
/// Use in MaterialApp: `themeMode: ref.watch(themeModeProvider)`.
final themeModeProvider = Provider<ThemeMode>((ref) {
  final theme = ref.watch(userDocProvider).value?['theme'];
  return switch (theme) {
    'light' => ThemeMode.light,
    'dark' => ThemeMode.dark,
    _ => ThemeMode.system,
  };
});

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  bool _busy = false;

  DocumentReference<Map<String, dynamic>> get _userDoc =>
      ref.read(firestoreProvider).collection('users').doc(ref.read(uidProvider));

  void _snack(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  Future<void> _setField(String field, Object value) =>
      _userDoc.set({field: value}, SetOptions(merge: true));

  Future<void> _toggleReminders(bool on, TimeOfDay time) async {
    final service = ref.read(reminderServiceProvider);
    final uid = ref.read(uidProvider);
    if (on) {
      final ok = await service.enable(uid, time);
      if (!ok) _snack('Notifications are blocked. Turn them on in your phone settings.');
    } else {
      await service.disable(uid);
    }
  }

  Future<void> _pickTime(TimeOfDay current, bool enabled) async {
    final picked = await showTimePicker(context: context, initialTime: current);
    if (picked == null) return;
    if (enabled) {
      await ref.read(reminderServiceProvider).enable(ref.read(uidProvider), picked);
    } else {
      await _setField('reminderTime', ReminderTime.format(picked));
    }
  }

  Future<void> _export() async {
    setState(() => _busy = true);
    try {
      final uid = ref.read(uidProvider);
      final profile = (await _userDoc.get()).data() ?? {};
      final json = buildExportJson(
        uid: uid,
        profile: profile,
        checkins: await ref.read(checkinRepositoryProvider).exportAll(),
        entries: await ref.read(journalRepositoryProvider).exportAll(),
      );
      await Share.shareXFiles([
        XFile.fromData(
          Uint8List.fromList(utf8.encode(json)),
          mimeType: 'application/json',
          name: 'mental_zen_export.json',
        ),
      ], subject: 'My Mental Zen data');
    } catch (e) {
      _snack('Export failed. Check your connection and try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _deleteAccount() async {
    final controller = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, setDialogState) => AlertDialog(
          title: const Text('Delete account and all data?'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'This permanently deletes your check-ins, journal entries, photos '
                'and insights. It cannot be undone. Consider exporting first.',
              ),
              const SizedBox(height: 12),
              TextField(
                key: const ValueKey('delete-confirm-text'),
                controller: controller,
                decoration: const InputDecoration(labelText: 'Type DELETE to confirm'),
                onChanged: (_) => setDialogState(() {}),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
            FilledButton(
              key: const ValueKey('delete-confirm'),
              style: FilledButton.styleFrom(backgroundColor: Theme.of(c).colorScheme.error),
              onPressed:
                  controller.text.trim() == 'DELETE' ? () => Navigator.pop(c, true) : null,
              child: const Text('Delete forever'),
            ),
          ],
        ),
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _busy = true);
    try {
      await ref.read(reminderServiceProvider).disable(ref.read(uidProvider));
      // Server-side cascade delete (Firestore + Storage + Auth user),
      // implemented by the `deleteAccount` Cloud Function.
      await FirebaseFunctions.instance.httpsCallable('deleteAccount').call();
      await FirebaseAuth.instance.signOut();
    } catch (e) {
      if (mounted) _snack('Could not delete your account. Check your connection and try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(userDocProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: user.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Could not load settings: $e')),
        data: (data) {
          final remindersOn = data['remindersEnabled'] == true;
          final time =
              ReminderTime.parse(data['reminderTime'] as String?) ?? ReminderTime.defaultTime;
          final theme = (data['theme'] as String?) ?? 'system';
          final aiOptIn = data['aiOptIn'] == true;

          return AbsorbPointer(
            absorbing: _busy,
            child: ListView(
              children: [
                if (_busy) const LinearProgressIndicator(),
                const _Header('Reminders'),
                SwitchListTile(
                  key: const ValueKey('reminders-switch'),
                  title: const Text('Daily check-in reminder'),
                  value: remindersOn,
                  onChanged: (on) => _toggleReminders(on, time),
                ),
                ListTile(
                  title: const Text('Reminder time'),
                  trailing: Text(time.format(context)),
                  onTap: () => _pickTime(time, remindersOn),
                ),
                const _Header('Appearance'),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: SegmentedButton<String>(
                    key: const ValueKey('theme-picker'),
                    segments: const [
                      ButtonSegment(value: 'system', label: Text('System')),
                      ButtonSegment(value: 'light', label: Text('Light')),
                      ButtonSegment(value: 'dark', label: Text('Dark')),
                    ],
                    selected: {theme},
                    onSelectionChanged: (s) => _setField('theme', s.first),
                  ),
                ),
                if (DemoTelemetry.enabled && DemoTelemetry.supported) ListTile(title: const Text('Send synthetic Crashlytics test crash'), subtitle: const Text('Demo build only; this closes the app.'), onTap: DemoTelemetry.testCrash),
                const _Header('Privacy'),
                SwitchListTile(
                  key: const ValueKey('ai-switch'),
                  title: const Text('AI insights (Zen Lens)'),
                  subtitle: const Text(
                    'When on, journal text is sent securely to a sentiment service. '
                    'When off, only basic on-device analysis is used.',
                  ),
                  value: aiOptIn,
                  onChanged: (on) => _setField('aiOptIn', on),
                ),
                ListTile(
                  key: const ValueKey('export'),
                  leading: const Icon(Icons.download_outlined),
                  title: const Text('Export my data'),
                  subtitle: const Text('Download check-ins and journal as JSON'),
                  onTap: _export,
                ),
                const _Header('Account'),
                ListTile(
                  key: const ValueKey('sign-out'),
                  leading: const Icon(Icons.logout),
                  title: const Text('Sign out'),
                  onTap: () => FirebaseAuth.instance.signOut(),
                ),
                ListTile(
                  key: const ValueKey('delete-account'),
                  leading: Icon(Icons.delete_forever, color: Theme.of(context).colorScheme.error),
                  title: Text('Delete account and all data',
                      style: TextStyle(color: Theme.of(context).colorScheme.error)),
                  onTap: _deleteAccount,
                ),
                const SizedBox(height: 24),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 4),
        child: Text(text,
            style: Theme.of(context)
                .textTheme
                .labelLarge
                ?.copyWith(color: Theme.of(context).colorScheme.primary)),
      );
}
