import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../api.dart';
import '../config.dart';
import '../theme.dart';
import '../widgets/ui.dart';

const maxBulk = 10;

enum _State { waiting, uploading, ready, saving, saved, failed }

class _Job {
  _Job(this.path);
  final String path;
  _State state = _State.waiting;
  Map<String, dynamic>? draft;
  String? category;
  String? error;
}

/// Several photos at once: each is cut out and tagged, she checks the categories, then adds them all.
class BulkAddScreen extends ConsumerStatefulWidget {
  const BulkAddScreen({super.key, required this.paths});
  final List<String> paths;

  @override
  ConsumerState<BulkAddScreen> createState() => _BulkAddScreenState();
}

class _BulkAddScreenState extends ConsumerState<BulkAddScreen> {
  late final List<_Job> _jobs = [for (final p in widget.paths.take(maxBulk)) _Job(p)];
  bool _saving = false;
  bool _stopped = false; // a plan limit was hit

  @override
  void initState() {
    super.initState();
    _uploadAll();
  }

  /// Two at a time, so the photo service isn't flooded.
  Future<void> _uploadAll() async {
    final queue = [..._jobs];
    Future<void> worker() async {
      while (queue.isNotEmpty && mounted && !_stopped) {
        await _upload(queue.removeAt(0));
      }
    }

    await Future.wait([worker(), worker()]);
  }

  Future<void> _upload(_Job j) async {
    setState(() {
      j.state = _State.uploading;
      j.error = null;
    });
    try {
      final d = await ref.read(apiProvider).matchItem(j.path);
      if (!mounted) return;
      setState(() {
        j.draft = d;
        j.category = categories.contains(d['suggested_category']) ? d['suggested_category'] as String : null;
        j.state = _State.ready;
      });
    } on ApiError catch (e) {
      if (!mounted) return;
      if (e.isPlanLimit) _stopped = true;
      setState(() {
        j.state = _State.failed;
        j.error = e.isPlanLimit ? 'Free limit reached' : 'Couldn\'t read this photo';
      });
    }
  }

  Future<void> _saveAll() async {
    setState(() => _saving = true);
    final api = ref.read(apiProvider);
    var saved = 0;
    String? limit;
    for (final j in _jobs.where((j) => j.state == _State.ready && j.category != null)) {
      setState(() => j.state = _State.saving);
      try {
        await api.confirmItem(draftId: j.draft!['draft_id'] as String, category: j.category!);
        saved++;
        setState(() => j.state = _State.saved);
      } on ApiError catch (e) {
        setState(() {
          j.state = _State.failed;
          j.error = e.isPlanLimit ? 'Free limit reached' : e.toString();
        });
        if (e.isPlanLimit) {
          limit = e.code;
          break;
        }
      }
    }
    ref.invalidate(itemsProvider);
    if (!mounted) return;
    setState(() => _saving = false);
    if (limit != null) {
      context.push('/paywall', extra: limit);
      return;
    }
    if (_jobs.every((j) => j.state == _State.saved)) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Added $saved ${saved == 1 ? 'item' : 'items'} to your wardrobe')));
      context.go('/wardrobe');
    }
  }

  void _remove(_Job j) => setState(() => _jobs.remove(j));

  Future<void> _pickCategory(_Job j) async {
    final c = await showModalBottomSheet<String>(
      context: context,
      builder: (sheet) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const Text('What is it?', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
            const SizedBox(height: 14),
            CategoryPills(
              options: categories,
              labels: categoryLabels,
              selected: j.category,
              onTap: (c) => Navigator.pop(sheet, c),
            ),
          ]),
        ),
      ),
    );
    if (c != null) setState(() => j.category = c);
  }

  @override
  Widget build(BuildContext context) {
    final busy = _jobs.any((j) => j.state == _State.waiting || j.state == _State.uploading);
    final ready = _jobs.where((j) => j.state == _State.ready && j.category != null).length;
    final needsCategory = _jobs.where((j) => j.state == _State.ready && j.category == null).length;
    final done = _jobs.where((j) => j.state != _State.waiting && j.state != _State.uploading).length;
    final skipped = widget.paths.length - maxBulk;

    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        leading: IconButton(icon: const Icon(Icons.close), tooltip: 'Close', onPressed: () => context.pop()),
        title: Text('${_jobs.length} new ${_jobs.length == 1 ? 'item' : 'items'}',
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
      ),
      body: SafeArea(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 4, 24, 0),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text(
                busy
                    ? 'Cutting out $done of ${_jobs.length}…'
                    : needsCategory > 0
                        ? 'Tap the ones marked "Pick" to choose what they are.'
                        : 'Check the categories, then add them all.',
                style: const TextStyle(fontSize: 14, color: AppColors.muted),
              ),
              if (busy) ...[
                const SizedBox(height: 10),
                LinearProgressIndicator(value: _jobs.isEmpty ? 0 : done / _jobs.length, borderRadius: BorderRadius.circular(4)),
              ],
              if (skipped > 0) ...[
                const SizedBox(height: 10),
                Text('You picked ${widget.paths.length}. We took the first $maxBulk; add the rest next.',
                    style: const TextStyle(fontSize: 12, color: AppColors.muted)),
              ],
            ]),
          ),
          Expanded(
            child: GridView.builder(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                mainAxisSpacing: 14,
                crossAxisSpacing: 10,
                childAspectRatio: 0.62,
              ),
              itemCount: _jobs.length,
              itemBuilder: (_, i) => _JobTile(
                job: _jobs[i],
                onCategory: () => _pickCategory(_jobs[i]),
                onRemove: _saving ? null : () => _remove(_jobs[i]),
                onRetry: () => _upload(_jobs[i]),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 12),
            child: FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(54)),
              onPressed: busy || _saving || ready == 0 ? null : _saveAll,
              child: _saving
                  ? const Row(mainAxisSize: MainAxisSize.min, children: [
                      SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)),
                      SizedBox(width: 12),
                      Text('Making the studio looks…'),
                    ])
                  : Text(ready == 0 ? 'Add to wardrobe' : 'Add $ready to wardrobe', style: const TextStyle(fontSize: 16)),
            ),
          ),
        ]),
      ),
    );
  }
}

class _JobTile extends StatelessWidget {
  const _JobTile({required this.job, required this.onCategory, required this.onRemove, required this.onRetry});
  final _Job job;
  final VoidCallback onCategory;
  final VoidCallback? onRemove;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final url = job.draft?['own_photo_url'] as String?;
    final Widget photo = url != null
        ? Image.network(url, fit: BoxFit.contain)
        : ClipRRect(borderRadius: BorderRadius.circular(10), child: Image.file(File(job.path), fit: BoxFit.cover));
    final Widget label = switch (job.state) {
      _State.waiting || _State.uploading => const Text('Cutting out…', style: TextStyle(fontSize: 12, color: AppColors.muted)),
      _State.failed => GestureDetector(
          onTap: job.error == 'Free limit reached' ? null : onRetry,
          child: Text(job.error == 'Free limit reached' ? job.error! : 'Failed · Retry',
              style: const TextStyle(fontSize: 12, color: Color(0xFFC0392B), fontWeight: FontWeight.w500)),
        ),
      _State.saving => const Text('Saving…', style: TextStyle(fontSize: 12, color: AppColors.muted)),
      _State.saved => const Row(children: [
          Icon(Icons.check, size: 14),
          SizedBox(width: 4),
          Text('Added', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
        ]),
      _State.ready => Semantics(
          button: true,
          label: 'Category: ${categoryLabels[job.category] ?? 'not chosen'}. Change',
          child: GestureDetector(
            onTap: onCategory,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: job.category == null ? AppColors.text : AppColors.blushSoft,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Flexible(
                  child: Text(categoryLabels[job.category] ?? 'Pick',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: job.category == null ? Colors.white : AppColors.text)),
                ),
                const SizedBox(width: 2),
                Icon(Icons.expand_more, size: 14, color: job.category == null ? Colors.white : AppColors.text),
              ]),
            ),
          ),
        ),
    };
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      AspectRatio(
        aspectRatio: 3 / 4,
        child: Stack(children: [
          Positioned.fill(
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(16)),
              child: Opacity(opacity: job.state == _State.uploading || job.state == _State.waiting ? 0.5 : 1, child: photo),
            ),
          ),
          if (job.state == _State.uploading)
            const Center(child: SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2))),
          if (onRemove != null && job.state != _State.saved)
            Positioned(
              top: 4,
              right: 4,
              child: Semantics(
                button: true,
                label: 'Remove photo',
                child: GestureDetector(
                  onTap: onRemove,
                  child: Container(
                    width: 26,
                    height: 26,
                    decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                    child: const Icon(Icons.close, size: 16),
                  ),
                ),
              ),
            ),
        ]),
      ),
      const SizedBox(height: 6),
      label,
    ]);
  }
}
