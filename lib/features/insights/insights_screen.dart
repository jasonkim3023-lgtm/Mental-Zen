import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:go_router/go_router.dart';

import '../../data/providers.dart';
import '../../data/demo_telemetry.dart';
import '../../data/remote_config_service.dart';
import '../../models/checkin.dart';
import '../../app/app_router.dart';
import '../toolkit/toolkit_screen.dart';
import 'sentiment.dart';
import 'weekly.dart';

class InsightsScreen extends ConsumerStatefulWidget {
  const InsightsScreen({super.key});
  @override
  ConsumerState<InsightsScreen> createState() => _InsightsScreenState();
}

class _InsightsScreenState extends ConsumerState<InsightsScreen> {
  @override
  void initState() {
    super.initState();
    DemoTelemetry.event('insight_viewed');
  }

  int range = 7;
  bool hidden = false, busy = false;
  String? cloud, cloudId, cloudBody;
  Future<void> analyze(String id, String body) async {
    final basic = baselineScore(body);
    if (riskFlag(body)) return;
    setState(() {
      busy = true;
      cloud = null;
      cloudId = id;
      cloudBody = body;
    });
    try {
      final result = await FirebaseFunctions.instance
          .httpsCallable('analyzeSentiment')
          .call({'entryId': id})
          .timeout(const Duration(seconds: 12));
      final score = (result.data['score'] as num).toDouble();
      if (mounted)
        setState(
          () => cloud =
              'Cloud estimate: ${sentimentLabel(score)} (${score.toStringAsFixed(2)})',
        );
    } catch (_) {
      if (mounted)
        setState(
          () => cloud =
              'Basic analysis (cloud unavailable): ${sentimentLabel(basic)}',
        );
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final checkins = ref.watch(recentCheckinsProvider);
    final entries = ref.watch(journalEntriesProvider);
    final userConsent = ref.watch(userDocProvider).value?['aiOptIn'] == true;
    final featureEnabled = ref.watch(cloudAiEnabledProvider).value ?? true;
    final consent = userConsent && featureEnabled;
    final recent = entries.value ?? [];
    final days = checkins.value ?? [];
    final cutoff = dayKeyFor(
      DateTime.now().subtract(Duration(days: range - 1)),
    );
    final selected = days
        .where((d) => d.dayKey.compareTo(cutoff) >= 0)
        .toList()
        .reversed
        .toList();
    final weekly = days
        .where(
          (d) =>
              d.dayKey.compareTo(
                dayKeyFor(DateTime.now().subtract(const Duration(days: 6))),
              ) >=
              0,
        )
        .toList();
    final risky =
        recent.any((e) => riskFlag('${e.entry.title} ${e.entry.body}')) ||
        weekly.any((d) => riskFlag(d.note));
    final effects = tagEffects(weekly);
    final latest = recent
        .where((e) => dayKeyFor(e.entry.createdAt).compareTo(cutoff) >= 0)
        .firstOrNull;
    return Scaffold(
      appBar: AppBar(title: const Text('Zen Lens')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('Estimates for self-reflection, not a diagnosis.'),
          if (risky) ...[
            const CrisisResourcesCard(),
            const Text(
              'Campus counseling is also available. Insights are paused for now.',
            ),
          ] else if (checkins.isLoading || entries.isLoading)
            const LinearProgressIndicator()
          else if (checkins.hasError || entries.hasError)
            const Text('Could not load your data. Try again when connected.')
          else ...[
            SegmentedButton<int>(
              segments: const [
                ButtonSegment(value: 7, label: Text('7 days')),
                ButtonSegment(value: 30, label: Text('30 days')),
              ],
              selected: {range},
              onSelectionChanged: (s) => setState(() => range = s.first),
            ),
            const SizedBox(height: 16),
            Text(
              'Mood trend • ${selected.length} check-ins',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            if (selected.isEmpty)
              const Text('No check-ins in this period.')
            else ...[
              SizedBox(
                height: 130,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    for (final d in selected)
                      Expanded(
                        child: Tooltip(
                          message: '${d.dayKey}: ${d.mood}/5',
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 2),
                            child: Container(
                              height: d.mood * 23.0,
                              decoration: BoxDecoration(
                                color: Theme.of(context).colorScheme.primary,
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              Text(
                'Average: ${mean(selected.map((d) => d.mood)).toStringAsFixed(1)} / 5',
              ),
            ],
            const Divider(),
            Text(
              'Weekly insights',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            if (hidden)
              TextButton(
                onPressed: () => setState(() => hidden = false),
                child: const Text('Show insight'),
              )
            else if (weekly.length < 4 || effects.isEmpty)
              const Text('Not enough signal yet. Keep checking in.')
            else ...[
              Text(
                'Why: ${weekly.length} days • basic analysis • ${weekly.length >= 7 ? 'moderate' : 'low'} confidence. Associations are not causes.',
              ),
              for (final e in [
                ...effects.where((e) => e.difference > 0).take(2),
                ...effects.reversed.where((e) => e.difference < 0).take(2),
              ])
                ListTile(
                  title: Text(e.tag),
                  subtitle: Text(
                    '${e.withCount} with tag / ${e.withoutCount} without',
                  ),
                  trailing: Text(
                    '${e.difference > 0 ? '+' : ''}${e.difference.toStringAsFixed(1)}',
                  ),
                ),
              const Text('Try a short grounding exercise from your toolkit.'),
              TextButton(
                onPressed: () => context.go(Routes.toolkit),
                child: const Text('Open toolkit'),
              ),
              TextButton(
                onPressed: () => setState(() => hidden = true),
                child: const Text('Hide insight'),
              ),
            ],
            if (latest != null) ...[
              const Divider(),
              const Text('Latest journal sentiment'),
              Text(
                'Basic analysis: ${sentimentLabel(baselineScore(latest.entry.body))} (${baselineScore(latest.entry.body).toStringAsFixed(2)})',
              ),
              if (baselineScore(latest.entry.body).abs() < .2)
                const Text('Not enough signal yet'),
              if (userConsent && !featureEnabled)
                const Text(
                  'Cloud analysis is temporarily disabled; basic analysis remains available.',
                ),
              if (consent && latest.pendingSync)
                const Text('Sync this entry before requesting cloud analysis.'),
              if (consent && !latest.pendingSync)
                OutlinedButton(
                  onPressed: busy
                      ? null
                      : () => analyze(latest.entry.id, latest.entry.body),
                  child: const Text('Analyze with cloud AI'),
                ),
              if (consent &&
                  !latest.pendingSync &&
                  cloud != null &&
                  cloudId == latest.entry.id &&
                  cloudBody == latest.entry.body)
                Text(cloud!),
            ],
          ],
        ],
      ),
    );
  }
}
