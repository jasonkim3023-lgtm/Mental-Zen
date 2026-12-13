import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/app_theme.dart';
import '../../data/providers.dart';
import '../../data/demo_telemetry.dart';
import '../../models/checkin.dart';

const _moodLabels = {1: 'Very low', 2: 'Low', 3: 'Okay', 4: 'Good', 5: 'Great'};
const _moodEmoji = {1: '😞', 2: '🙁', 3: '😐', 4: '🙂', 5: '😄'};

/// Daily mood check-in: mood 1–5, tags, optional note.
/// If today already has a check-in, it is loaded for editing.
class CheckinScreen extends ConsumerStatefulWidget {
  const CheckinScreen({super.key});

  @override
  ConsumerState<CheckinScreen> createState() => _CheckinScreenState();
}

class _CheckinScreenState extends ConsumerState<CheckinScreen> {
  int? _mood;
  final Set<String> _tags = {};
  final _noteController = TextEditingController();
  String? _error;
  bool _loadedExisting = false;
  DateTime? _existingCreatedAt;

  @override
  void initState() {
    super.initState();
    // Load today's existing check-in (if any) once, for editing.
    ref.listenManual<AsyncValue<Checkin?>>(
      todayCheckinProvider,
      (_, next) => next.whenData((c) {
        if (!_loadedExisting && c != null) setState(() => _loadExisting(c));
      }),
      fireImmediately: true,
    );
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  void _loadExisting(Checkin? existing) {
    if (_loadedExisting || existing == null) return;
    _loadedExisting = true;
    _mood = existing.mood;
    _tags.addAll(existing.tags);
    _noteController.text = existing.note;
    _existingCreatedAt = existing.createdAt;
  }

  void _save() {
    final tags = _tags.toList();
    final note = _noteController.text.trim();
    final error = CheckinValidator.validate(mood: _mood, tags: tags, note: note);
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    final now = DateTime.now();
    final checkin = Checkin(
      dayKey: dayKeyFor(now),
      mood: _mood!,
      tags: tags,
      note: note,
      createdAt: _existingCreatedAt ?? now,
    );
    // Not awaited on purpose: offline, the write is queued and the local
    // cache updates right away; it syncs when the device reconnects.
    DemoTelemetry.event('check_in_completed');
    ref.read(checkinRepositoryProvider).save(checkin).catchError((Object e) {
      // Permission/validation failures from the server end up here.
      debugPrint('Check-in sync failed: $e');
    });
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Check-in saved')));
    Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: Text(_loadedExisting ? "Edit today's check-in" : 'How are you today?')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text('Mood', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                for (var m = 1; m <= 5; m++)
                  _MoodButton(
                    key: ValueKey('mood-$m'),
                    mood: m,
                    selected: _mood == m,
                    color: AppTheme.moodColor(m, scheme),
                    onTap: () => setState(() {
                      _mood = m;
                      _error = null;
                    }),
                  ),
              ],
            ),
            const SizedBox(height: 28),
            Text('What is affecting your mood?', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 4),
            Text('${_tags.length}/$kMaxTags selected',
                style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final tag in kDefaultTags)
                  FilterChip(
                    label: Text(tag),
                    selected: _tags.contains(tag),
                    onSelected: (on) => setState(() {
                      on ? _tags.add(tag) : _tags.remove(tag);
                      _error = null;
                    }),
                  ),
              ],
            ),
            const SizedBox(height: 28),
            TextField(
              key: const ValueKey('note'),
              controller: _noteController,
              maxLines: 3,
              maxLength: kMaxNoteLength,
              decoration: const InputDecoration(
                labelText: 'Note (optional)',
                hintText: 'Anything you want to remember about today',
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(_error!, key: const ValueKey('error'), style: TextStyle(color: scheme.error)),
            ],
            const SizedBox(height: 16),
            FilledButton(
              key: const ValueKey('save'),
              onPressed: _save,
              child: const Text('Save check-in'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).maybePop(),
              child: const Text('Cancel'),
            ),
          ],
        ),
      ),
    );
  }
}

class _MoodButton extends StatelessWidget {
  const _MoodButton({
    super.key,
    required this.mood,
    required this.selected,
    required this.color,
    required this.onTap,
  });

  final int mood;
  final bool selected;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: 'Mood $mood, ${_moodLabels[mood]}',
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          width: 60,
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            color: selected ? color.withValues(alpha: 0.2) : null,
            border: Border.all(color: selected ? color : Colors.transparent, width: 2),
          ),
          child: Column(
            children: [
              Text(_moodEmoji[mood]!, style: const TextStyle(fontSize: 28)),
              const SizedBox(height: 4),
              Text(_moodLabels[mood]!,
                  style: Theme.of(context).textTheme.labelSmall, textAlign: TextAlign.center),
            ],
          ),
        ),
      ),
    );
  }
}
