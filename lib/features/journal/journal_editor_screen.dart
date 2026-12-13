import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../data/providers.dart';
import '../../data/demo_telemetry.dart';
import '../../models/checkin.dart' show kDefaultTags;
import '../../models/journal_entry.dart';
import 'photo_service.dart';
import '../insights/sentiment.dart';
import '../toolkit/toolkit_screen.dart';

/// Create (entryId == null) or edit a journal entry.
class JournalEditorScreen extends ConsumerStatefulWidget {
  const JournalEditorScreen({super.key, this.entryId});
  final String? entryId;

  @override
  ConsumerState<JournalEditorScreen> createState() =>
      _JournalEditorScreenState();
}

class _JournalEditorScreenState extends ConsumerState<JournalEditorScreen> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _body = TextEditingController();
  final Set<String> _tags = {};
  JournalEntry? _original;
  bool _loading = false;
  bool _notFound = false;

  // Photo state. The photo uploads as soon as it is picked; the entry keeps
  // only its storage path.
  String? _entryId;
  String? _photoPath;
  String? _removedPhotoPath;
  String? _photoError;
  bool _uploading = false;

  bool get _isNew => widget.entryId == null;

  @override
  void initState() {
    super.initState();
    if (!_isNew) _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final entry = await ref
        .read(journalRepositoryProvider)
        .get(widget.entryId!);
    if (!mounted) return;
    setState(() {
      _loading = false;
      if (entry == null) {
        _notFound = true;
        return;
      }
      _original = entry;
      _title.text = entry.title;
      _body.text = entry.body;
      _tags.addAll(entry.tags);
      _entryId = entry.id;
      _photoPath = entry.photoPath;
    });
  }

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  bool get _hasChanges {
    final o = _original;
    if (o == null)
      return _title.text.isNotEmpty ||
          _body.text.isNotEmpty ||
          _tags.isNotEmpty;
    return o.title != _title.text ||
        o.body != _body.text ||
        !_sameTags(o.tags) ||
        o.photoPath != _photoPath;
  }

  bool _sameTags(List<String> other) =>
      other.length == _tags.length && other.every(_tags.contains);

  /// The entry id, created on first use so a photo can be uploaded under it
  /// before the entry itself is saved.
  String get _id => _entryId ??= ref.read(journalRepositoryProvider).newId();

  JournalEntry buildEntry() {
    final now = DateTime.now();
    final base =
        _original ??
        JournalEntry(
          id: _id,
          title: '',
          body: '',
          tags: const [],
          createdAt: now,
          updatedAt: now,
        );
    return base.copyWith(
      title: _title.text.trim(),
      body: _body.text.trim(),
      tags: _tags.toList(),
      photoPath: _photoPath,
      clearPhoto: _photoPath == null,
      updatedAt: now,
    );
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_uploading) return;
    final entry = buildEntry();
    if (riskFlag('${entry.title} ${entry.body}')) {
      await showDialog<void>(
        context: context,
        builder: (c) => AlertDialog(
          title: const Text('Support is available'),
          content: const SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CrisisResourcesCard(),
                Text('You can also contact your campus counseling center.'),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c),
              child: const Text('Continue saving'),
            ),
          ],
        ),
      );
      if (!mounted) return;
    }
    final removed = _removedPhotoPath;
    if (removed != null && removed != _photoPath) {
      ref.read(photoServiceProvider).delete(removed).catchError((Object e) {
        debugPrint('Photo delete failed: $e');
      });
    }
    // Not awaited: works offline, syncs later.
    DemoTelemetry.event('journal_saved');
    ref.read(journalRepositoryProvider).save(entry).catchError((Object e) {
      debugPrint('Journal sync failed: $e');
    });
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Entry saved')));
    Navigator.of(context).pop();
  }

  Future<void> _delete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Delete this entry?'),
        content: const Text(
          'This permanently removes the entry. It cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            key: const ValueKey('confirm-delete'),
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await onDelete(_original!);
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Entry deleted')));
    Navigator.of(context).pop();
  }

  /// Deletes the entry and its photo (if any).
  Future<void> onDelete(JournalEntry entry) async {
    ref.read(journalRepositoryProvider).delete(entry.id).catchError((Object e) {
      debugPrint('Delete sync failed: $e');
    });
    final photo = entry.photoPath;
    if (photo != null) {
      ref.read(photoServiceProvider).delete(photo).catchError((Object e) {
        debugPrint('Photo delete failed: $e');
      });
    }
  }

  Future<void> _pickPhoto() async {
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 2048,
      imageQuality: 85,
    );
    if (picked == null || !mounted) return; // user cancelled
    final bytes = await picked.readAsBytes();
    final error = validatePhoto(fileName: picked.name, sizeBytes: bytes.length);
    if (error != null) {
      setState(() => _photoError = error);
      return;
    }
    setState(() {
      _uploading = true;
      _photoError = null;
    });
    try {
      final path = await ref
          .read(photoServiceProvider)
          .upload(entryId: _id, fileName: picked.name, bytes: bytes);
      if (!mounted) return;
      setState(() {
        if (_photoPath != null && _photoPath != path)
          _removedPhotoPath = _photoPath;
        _photoPath = path;
      });
    } catch (e) {
      if (!mounted) return;
      setState(
        () => _photoError =
            'Could not upload the photo. Check your connection and try again.',
      );
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  void _removePhoto() => setState(() {
    _removedPhotoPath = _photoPath;
    _photoPath = null;
  });

  Future<bool> _confirmDiscard() async {
    if (!_hasChanges) return true;
    final discard = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Discard changes?'),
        content: const Text('Your unsaved changes will be lost.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Keep editing'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Discard'),
          ),
        ],
      ),
    );
    return discard == true;
  }

  List<Widget> extraFields() => [
    const SizedBox(height: 16),
    Text('Photo', style: Theme.of(context).textTheme.titleSmall),
    const SizedBox(height: 8),
    if (_uploading)
      const LinearProgressIndicator()
    else if (_photoPath != null)
      _PhotoPreview(path: _photoPath!, onRemove: _removePhoto)
    else
      OutlinedButton.icon(
        key: const ValueKey('add-photo'),
        onPressed: _pickPhoto,
        icon: const Icon(Icons.add_photo_alternate_outlined),
        label: const Text('Add photo (max 5 MB)'),
      ),
    if (_photoError != null)
      Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Text(
          _photoError!,
          style: TextStyle(color: Theme.of(context).colorScheme.error),
        ),
      ),
  ];

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (_notFound) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: Text('This entry no longer exists.')),
      );
    }

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        if (await _confirmDiscard() && context.mounted)
          Navigator.of(context).pop();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(_isNew ? 'New entry' : 'Edit entry'),
          actions: [
            if (!_isNew)
              IconButton(
                key: const ValueKey('delete'),
                tooltip: 'Delete',
                icon: const Icon(Icons.delete_outline),
                onPressed: _delete,
              ),
          ],
        ),
        body: Form(
          key: _formKey,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  key: const ValueKey('title'),
                  controller: _title,
                  maxLength: kMaxTitleLength,
                  decoration: const InputDecoration(
                    labelText: 'Title (optional)',
                  ),
                  validator: (v) => JournalValidator.title(v ?? ''),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  key: const ValueKey('body'),
                  controller: _body,
                  minLines: 8,
                  maxLines: null,
                  maxLength: kMaxBodyLength,
                  keyboardType: TextInputType.multiline,
                  decoration: const InputDecoration(
                    labelText: 'What is on your mind?',
                    alignLabelWithHint: true,
                  ),
                  validator: (v) => JournalValidator.body(v ?? ''),
                ),
                const SizedBox(height: 12),
                Text('Tags', style: Theme.of(context).textTheme.titleSmall),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final tag in kDefaultTags)
                      FilterChip(
                        label: Text(tag),
                        selected: _tags.contains(tag),
                        onSelected: (on) => setState(
                          () => on ? _tags.add(tag) : _tags.remove(tag),
                        ),
                      ),
                  ],
                ),
                ...extraFields(),
                const SizedBox(height: 24),
                FilledButton(
                  key: const ValueKey('save-entry'),
                  onPressed: _save,
                  child: const Text('Save entry'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PhotoPreview extends ConsumerWidget {
  const _PhotoPreview({required this.path, required this.onRemove});
  final String path;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Stack(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: FutureBuilder<String>(
            future: ref.read(photoServiceProvider).downloadUrl(path),
            builder: (context, snap) {
              if (snap.hasError) {
                return const SizedBox(
                  height: 120,
                  child: Center(child: Text('Photo unavailable offline')),
                );
              }
              if (!snap.hasData) {
                return const SizedBox(
                  height: 180,
                  child: Center(child: CircularProgressIndicator()),
                );
              }
              return Image.network(
                snap.data!,
                height: 180,
                width: double.infinity,
                fit: BoxFit.cover,
              );
            },
          ),
        ),
        Positioned(
          top: 4,
          right: 4,
          child: IconButton.filledTonal(
            tooltip: 'Remove photo',
            icon: const Icon(Icons.close),
            onPressed: onRemove,
          ),
        ),
      ],
    );
  }
}
