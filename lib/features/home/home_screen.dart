import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/app_router.dart';
import '../../data/providers.dart';
import '../reminders/reminder_service.dart';

import 'package:flutter/foundation.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});
  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  @override
  void initState() {
    super.initState();
    if (!kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.android ||
            defaultTargetPlatform == TargetPlatform.iOS)) {
      ref
          .read(reminderServiceProvider)
          .init(ref.read(uidProvider))
          .catchError((Object _) {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final today = ref.watch(todayCheckinProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Mental Zen'),
        actions: [
          IconButton(
            tooltip: 'Settings',
            onPressed: () => context.push(Routes.settings),
            icon: const Icon(Icons.settings),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Text(
            'How are you feeling today?',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          Text(
            today.when(
              data: (d) => d == null
                  ? 'Take a moment to check in.'
                  : 'Today’s mood: ${d.mood}/5',
              error: (_, __) => 'Check-in unavailable',
              loading: () => 'Loading check-in…',
            ),
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: () => context.push(Routes.checkin),
            child: const Text('Mood check-in'),
          ),
          OutlinedButton(
            onPressed: () => context.push(Routes.journalNew),
            child: const Text('Write in journal'),
          ),
          OutlinedButton(
            onPressed: () => context.go(Routes.insights),
            child: const Text('View Zen Lens insights'),
          ),
        ],
      ),
    );
  }
}
