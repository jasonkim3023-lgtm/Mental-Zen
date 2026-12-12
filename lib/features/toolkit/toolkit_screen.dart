import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../data/providers.dart';
import '../../models/journal_entry.dart';
import 'breathing_cycle.dart';

/// Coping Toolkit: breathing, grounding, gratitude, and crisis resources.
class ToolkitScreen extends StatelessWidget {
  const ToolkitScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Coping toolkit')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const CrisisResourcesCard(),
          const SizedBox(height: 12),
          _ToolCard(
            key: const ValueKey('tool-breathing'),
            icon: Icons.air,
            title: 'Box breathing',
            subtitle: 'Slow your breathing in 1–2 minutes',
            onTap: () => Navigator.of(context)
                .push(MaterialPageRoute(builder: (_) => const BreathingScreen())),
          ),
          _ToolCard(
            key: const ValueKey('tool-grounding'),
            icon: Icons.landscape_outlined,
            title: '5-4-3-2-1 grounding',
            subtitle: 'Come back to the present moment',
            onTap: () => Navigator.of(context)
                .push(MaterialPageRoute(builder: (_) => const GroundingScreen())),
          ),
          _ToolCard(
            key: const ValueKey('tool-gratitude'),
            icon: Icons.favorite_outline,
            title: 'Gratitude prompt',
            subtitle: 'Write a short note and save it to your journal',
            onTap: () => Navigator.of(context)
                .push(MaterialPageRoute(builder: (_) => const GratitudeScreen())),
          ),
        ],
      ),
    );
  }
}

class _ToolCard extends StatelessWidget {
  const _ToolCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Card(
        child: ListTile(
          leading: Icon(icon),
          title: Text(title),
          subtitle: Text(subtitle),
          trailing: const Icon(Icons.chevron_right),
          onTap: onTap,
        ),
      );
}

/// Always-visible crisis resources. Also reused by Zen Lens when an entry
/// is flagged as high risk.
class CrisisResourcesCard extends StatelessWidget {
  const CrisisResourcesCard({super.key});

  Future<void> _open(BuildContext context, Uri uri) async {
    final ok = await launchUrl(uri);
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Could not open ${uri.path}')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      color: scheme.errorContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Need help right now?',
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(color: scheme.onErrorContainer)),
            const SizedBox(height: 4),
            Text(
              'If you are thinking about harming yourself or are in crisis, '
              'you can call or text 988 (Suicide & Crisis Lifeline, US) any time. '
              'In an emergency, call 911.',
              style: TextStyle(color: scheme.onErrorContainer),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              children: [
                FilledButton.icon(
                  key: const ValueKey('call-988'),
                  onPressed: () => _open(context, Uri(scheme: 'tel', path: '988')),
                  icon: const Icon(Icons.call),
                  label: const Text('Call 988'),
                ),
                OutlinedButton.icon(
                  onPressed: () => _open(context, Uri(scheme: 'sms', path: '988')),
                  icon: const Icon(Icons.sms_outlined),
                  label: const Text('Text 988'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class BreathingScreen extends StatefulWidget {
  const BreathingScreen({super.key});

  @override
  State<BreathingScreen> createState() => _BreathingScreenState();
}

class _BreathingScreenState extends State<BreathingScreen> {
  static const _cycle = BreathingCycle();
  static const _targetCycles = 4;
  Timer? _timer;
  int _elapsed = 0;

  bool get _running => _timer != null;

  void _toggle() {
    setState(() {
      if (_running) {
        _timer!.cancel();
        _timer = null;
      } else {
        _elapsed = 0;
        _timer = Timer.periodic(const Duration(seconds: 1), (_) {
          setState(() => _elapsed++);
          if (_cycle.cyclesDone(_elapsed) >= _targetCycles) {
            _timer?.cancel();
            _timer = null;
          }
        });
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final done = _cycle.cyclesDone(_elapsed);
    final finished = !_running && done >= _targetCycles;
    final scheme = Theme.of(context).colorScheme;
    final fill = _running ? _cycle.fillAt(_elapsed) : 0.0;

    return Scaffold(
      appBar: AppBar(title: const Text('Box breathing')),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 900),
              width: 120 + 120 * fill,
              height: 120 + 120 * fill,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: scheme.primaryContainer,
              ),
              alignment: Alignment.center,
              child: Text(
                _running ? '${_cycle.secondsLeftAt(_elapsed)}' : '',
                style: Theme.of(context).textTheme.displaySmall,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              key: const ValueKey('breath-phase'),
              finished
                  ? 'Nice work. Notice how you feel.'
                  : _running
                      ? _cycle.phaseAt(_elapsed).label
                      : 'Inhale, hold, exhale, hold — 4 seconds each.',
              style: Theme.of(context).textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text('Cycle ${min(done + (_running ? 1 : 0), _targetCycles)} of $_targetCycles'),
            const SizedBox(height: 32),
            FilledButton(
              key: const ValueKey('breath-toggle'),
              onPressed: _toggle,
              child: Text(_running ? 'Stop' : (finished ? 'Again' : 'Start')),
            ),
          ],
        ),
      ),
    );
  }
}

class GroundingScreen extends StatefulWidget {
  const GroundingScreen({super.key});

  @override
  State<GroundingScreen> createState() => _GroundingScreenState();
}

class _GroundingScreenState extends State<GroundingScreen> {
  int _step = 0;

  @override
  Widget build(BuildContext context) {
    final last = _step == kGroundingSteps.length - 1;
    return Scaffold(
      appBar: AppBar(title: const Text('5-4-3-2-1 grounding')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            LinearProgressIndicator(value: (_step + 1) / kGroundingSteps.length),
            const Spacer(),
            Text(
              kGroundingSteps[_step],
              key: const ValueKey('grounding-step'),
              style: Theme.of(context).textTheme.headlineSmall,
              textAlign: TextAlign.center,
            ),
            const Spacer(),
            FilledButton(
              key: const ValueKey('grounding-next'),
              onPressed: () {
                if (last) {
                  Navigator.of(context).pop();
                } else {
                  setState(() => _step++);
                }
              },
              child: Text(last ? 'Done' : 'Next'),
            ),
          ],
        ),
      ),
    );
  }
}

class GratitudeScreen extends ConsumerStatefulWidget {
  const GratitudeScreen({super.key});

  @override
  ConsumerState<GratitudeScreen> createState() => _GratitudeScreenState();
}

class _GratitudeScreenState extends ConsumerState<GratitudeScreen> {
  late String _prompt;
  final _controller = TextEditingController();
  String? _error;

  @override
  void initState() {
    super.initState();
    _prompt = kGratitudePrompts[Random().nextInt(kGratitudePrompts.length)];
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _save() {
    final text = _controller.text.trim();
    final error = JournalValidator.body(text);
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    final repo = ref.read(journalRepositoryProvider);
    final now = DateTime.now();
    repo
        .save(JournalEntry(
          id: repo.newId(),
          title: 'Gratitude',
          body: '$_prompt\n\n$text',
          tags: const ['gratitude'],
          createdAt: now,
          updatedAt: now,
        ))
        .catchError((Object e) => debugPrint('Gratitude sync failed: $e'));
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Saved to your journal')));
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Gratitude')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(_prompt, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 16),
          TextField(
            key: const ValueKey('gratitude-text'),
            controller: _controller,
            minLines: 4,
            maxLines: null,
            decoration: InputDecoration(labelText: 'Your answer', errorText: _error),
          ),
          const SizedBox(height: 16),
          FilledButton(
            key: const ValueKey('gratitude-save'),
            onPressed: _save,
            child: const Text('Save to journal'),
          ),
        ],
      ),
    );
  }
}
