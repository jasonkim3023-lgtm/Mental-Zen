import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/app_router.dart';
import '../../data/journal_repository.dart';
import '../../data/providers.dart';

/// Lists journal entries, newest first, with search by tag/title/text.
/// Entries saved offline show a "waiting to sync" icon until uploaded.
class JournalListScreen extends ConsumerStatefulWidget {
  const JournalListScreen({super.key});

  @override
  ConsumerState<JournalListScreen> createState() => _JournalListScreenState();
}

class _JournalListScreenState extends ConsumerState<JournalListScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final entries = ref.watch(journalEntriesProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Journal')),
      floatingActionButton: FloatingActionButton.extended(
        key: const ValueKey('new-entry'),
        onPressed: () => context.push(Routes.journalNew),
        icon: const Icon(Icons.edit),
        label: const Text('New entry'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: TextField(
              key: const ValueKey('search'),
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: 'Search by tag or text',
              ),
              onChanged: (v) => setState(() => _query = v),
            ),
          ),
          Expanded(
            child: entries.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => _Message(
                icon: Icons.error_outline,
                text: 'Could not load your journal.\n$e',
              ),
              data: (all) {
                if (all.isEmpty) {
                  return const _Message(
                    icon: Icons.book_outlined,
                    text: 'No entries yet.\nTap "New entry" to write your first one.',
                  );
                }
                final shown = all.where((e) => e.entry.matches(_query)).toList();
                if (shown.isEmpty) {
                  return _Message(icon: Icons.search_off, text: 'No entries match "$_query".');
                }
                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
                  itemCount: shown.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, i) => _EntryCard(item: shown[i]),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _EntryCard extends StatelessWidget {
  const _EntryCard({required this.item});
  final SyncedEntry item;

  @override
  Widget build(BuildContext context) {
    final e = item.entry;
    final date = MaterialLocalizations.of(context).formatMediumDate(e.createdAt);
    return Card(
      child: ListTile(
        onTap: () => context.push(Routes.journalEdit(e.id)),
        leading: e.photoPath != null ? const Icon(Icons.photo_outlined) : null,
        title: Text(e.displayTitle, maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(date),
            if (e.tags.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(e.tags.map((t) => '#$t').join('  '),
                    maxLines: 1, overflow: TextOverflow.ellipsis),
              ),
          ],
        ),
        trailing: item.pendingSync
            ? const Tooltip(
                message: 'Saved on this device, waiting to sync',
                child: Icon(Icons.cloud_upload_outlined),
              )
            : null,
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 48, color: Theme.of(context).colorScheme.outline),
              const SizedBox(height: 12),
              Text(text, textAlign: TextAlign.center),
            ],
          ),
        ),
      );
}
