import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/request_feedback.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/auth/presentation/providers/session_provider.dart';
import 'package:sadafm_mobile/features/profile/data/notebook_api.dart';
import 'package:sadafm_mobile/features/profile/presentation/providers/notebook_api_provider.dart';
import 'package:sadafm_mobile/l10n/language_labels.dart';

class NotebookScreen extends ConsumerWidget {
  const NotebookScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider).asData?.value;
    if (session == null) return const SizedBox.shrink();
    return _NotebookPage(
      key: ValueKey(session),
      subject: session,
      api: ref.watch(notebookApiProvider),
    );
  }
}

enum _EntryAction { edit, remove }

class _NotebookPage extends StatefulWidget {
  const _NotebookPage({required this.api, required this.subject, super.key});

  final NotebookApi api;
  final String subject;

  @override
  State<_NotebookPage> createState() => _NotebookPageState();
}

class _NotebookPageState extends State<_NotebookPage> {
  late Future<List<NotebookEntry>> _entries = widget.api.list();
  String _search = '';
  String? _revealed;
  bool _busy = false;

  Future<void> _mutate(
    List<NotebookEntry> entries,
    String id,
    Future<NotebookEntry?> Function() update,
  ) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final changed = await update();
      if (!mounted) return;
      setState(() {
        _entries = Future.value([
          for (final entry in entries)
            if (entry.id != id) entry else ?changed,
        ]);
        _revealed = null;
      });
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(requestMessage(context, error))));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _remove(List<NotebookEntry> entries, NotebookEntry entry) async {
    final confirm = await confirmAction(
      context,
      context.l.notebookRemove,
      action: context.l.remove,
      isDestructive: true,
    );
    if (!mounted || !confirm) return;
    await _mutate(entries, entry.id, () async {
      await widget.api.remove(entry.id);
      return null;
    });
  }

  Future<void> _edit(List<NotebookEntry> entries, NotebookEntry entry) async {
    final api = widget.api;
    final changed = await showModalBottomSheet<NotebookEntry>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) =>
          _NotebookEditor(entry: entry, api: api, subject: widget.subject),
    );
    if (!mounted || changed == null) return;
    setState(() {
      _entries = Future.value([
        for (final previous in entries)
          if (previous.id == entry.id) changed else previous,
      ]);
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(context.l.myNotebook)),
    body: SafeArea(
      child: FutureBuilder<List<NotebookEntry>>(
        future: _entries,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: RequestFeedback(snapshot.error!, () {
                setState(() => _entries = widget.api.list());
              }),
            );
          }
          final entries = snapshot.data;
          if (entries == null) {
            return const Center(child: CircularProgressIndicator());
          }
          if (entries.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(Space.lg),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.bookmark_border, color: context.colors.primary),
                    const SizedBox(height: Space.sm),
                    Text(
                      context.l.notebookEmpty,
                      style: context.text.titleLarge,
                    ),
                    const SizedBox(height: Space.sm),
                    Text(
                      context.l.notebookEmptyHint,
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            );
          }
          final filtered = entries.where((entry) {
            final query = _search.trim().toLowerCase();
            return [
              entry.word,
              entry.clue,
              entry.categoryLabel,
              entry.personalNote,
              entry.languageCode,
            ].any((text) => text?.toLowerCase().contains(query) ?? false);
          }).toList();
          return CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.all(Space.lg),
                sliver: SliverList.list(
                  children: [
                    _reviewCard(context, entries),
                    const SizedBox(height: Space.lg),
                    TextField(
                      decoration: InputDecoration(
                        prefixIcon: const Icon(Icons.search),
                        labelText: context.l.notebookSearch,
                      ),
                      onChanged: (value) => setState(() => _search = value),
                    ),
                    if (filtered.isEmpty)
                      Padding(
                        padding: const EdgeInsets.all(Space.lg),
                        child: Text(
                          context.l.notebookNoMatches,
                          textAlign: TextAlign.center,
                        ),
                      ),
                  ],
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  Space.lg,
                  0,
                  Space.lg,
                  Space.lg,
                ),
                sliver: SliverList.builder(
                  itemCount: filtered.length,
                  itemBuilder: (context, index) {
                    final entry = filtered[index];
                    final metadata = [
                      if (entry.languageCode case final language?
                          when language.isNotEmpty)
                        languageLabel(context, language),
                      if (entry.categoryLabel case final category?
                          when category.isNotEmpty)
                        category == 'Word Clue' ? context.l.wordClue : category,
                    ].join(' · ');
                    return Card(
                      child: ListTile(
                        title: Text(entry.word),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (metadata.isNotEmpty)
                              Text(metadata, style: context.text.labelMedium),
                            if (entry.clue.isNotEmpty) Text(entry.clue),
                            if (entry.personalNote case final note?
                                when note.isNotEmpty)
                              Text(note),
                          ],
                        ),
                        trailing: PopupMenuButton<_EntryAction>(
                          enabled: !_busy,
                          onSelected: (action) => switch (action) {
                            _EntryAction.edit => _edit(entries, entry),
                            _EntryAction.remove => _remove(entries, entry),
                          },
                          itemBuilder: (context) => [
                            PopupMenuItem(
                              value: _EntryAction.edit,
                              child: Text(context.l.notebookEdit),
                            ),
                            PopupMenuItem(
                              value: _EntryAction.remove,
                              child: Text(context.l.remove),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    ),
  );

  Widget _reviewCard(BuildContext context, List<NotebookEntry> entries) {
    final now = DateTime.now();
    final target = entries.length < 3 ? entries.length : 3;
    final pending =
        entries.where((entry) {
          final ms = entry.reviewedAt;
          return ms == null ||
              !DateUtils.isSameDay(
                now,
                DateTime.fromMillisecondsSinceEpoch(ms),
              );
        }).toList()..sort(
          (a, b) =>
              (a.reviewedAt ?? a.savedAt).compareTo(b.reviewedAt ?? b.savedAt),
        );
    final reviewed = (entries.length - pending.length).clamp(0, target);
    final entry = reviewed == target ? null : pending.first;
    final revealed = entry != null && entry.id == _revealed;
    return Card(
      color: context.colors.tertiaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(Space.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              context.l.notebookTodayReview,
              style: context.text.titleMedium,
            ),
            const SizedBox(height: Space.sm),
            if (entry == null)
              Text(context.l.notebookReviewComplete)
            else ...[
              LinearProgressIndicator(
                value: reviewed / target,
                semanticsLabel: context.l.notebookTodayReview,
              ),
              const SizedBox(height: Space.sm),
              Text(entry.word, style: context.text.headlineSmall),
              if (revealed) ...[
                if (entry.clue.isNotEmpty) Text(entry.clue),
                if (entry.personalNote case final note? when note.isNotEmpty)
                  Text(note),
                if (entry.clue.isEmpty && (entry.personalNote?.isEmpty ?? true))
                  Text(context.l.notebookMissingContext),
              ],
              const SizedBox(height: Space.sm),
              FilledButton.tonal(
                style: context.tonalActionStyle,
                onPressed: _busy
                    ? null
                    : () async {
                        if (revealed) {
                          await _mutate(
                            entries,
                            entry.id,
                            () => widget.api.review(entry.id),
                          );
                        } else {
                          setState(() => _revealed = entry.id);
                        }
                      },
                child: Text(
                  revealed
                      ? context.l.notebookMarkReviewed
                      : context.l.notebookShowContext,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _NotebookEditor extends ConsumerStatefulWidget {
  const _NotebookEditor({
    required this.entry,
    required this.api,
    required this.subject,
  });

  final NotebookEntry entry;
  final NotebookApi api;
  final String subject;

  @override
  ConsumerState<_NotebookEditor> createState() => _NotebookEditorState();
}

class _NotebookEditorState extends ConsumerState<_NotebookEditor> {
  late final _word = TextEditingController(text: widget.entry.word);
  late final _clue = TextEditingController(text: widget.entry.clue);
  late final _note = TextEditingController(text: widget.entry.personalNote);
  bool _busy = false;
  Object? _error;

  @override
  void dispose() {
    _word.dispose();
    _clue.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (ref.read(sessionProvider).asData?.value != widget.subject) return;
    final old = widget.entry;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final edited = await widget.api.upsert(
        NotebookEntry(
          id: old.id,
          word: _word.text.trim(),
          clue: _clue.text.trim(),
          personalNote: _note.text.trim(),
          categoryLabel: old.categoryLabel,
          languageCode: old.languageCode,
          savedAt: old.savedAt,
          reviewedAt: old.reviewedAt,
        ),
      );
      if (mounted &&
          ref.read(sessionProvider).asData?.value == widget.subject) {
        Navigator.pop(context, edited);
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = error;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (ref.watch(sessionProvider).asData?.value != widget.subject) {
      // This route does not belong to the newly displayed account.
      final route = ModalRoute.of(context);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && route?.isCurrent == true) Navigator.pop(context);
      });
      return const SizedBox.shrink();
    }
    return SafeArea(
      top: false,
      child: ListView(
        shrinkWrap: true,
        padding: EdgeInsets.fromLTRB(
          Space.lg,
          0,
          Space.lg,
          Space.lg + MediaQuery.viewInsetsOf(context).bottom,
        ),
        children: [
          Text(context.l.notebookEdit, style: context.text.titleLarge),
          const SizedBox(height: Space.lg),
          TextField(
            controller: _word,
            enabled: !_busy,
            maxLength: 120,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(labelText: context.l.notebookWord),
          ),
          TextField(
            controller: _clue,
            enabled: !_busy,
            maxLength: 300,
            maxLines: 2,
            decoration: InputDecoration(labelText: context.l.notebookContext),
          ),
          TextField(
            controller: _note,
            enabled: !_busy,
            maxLength: 500,
            maxLines: 2,
            decoration: InputDecoration(labelText: context.l.notebookNote),
          ),
          if (_error case final error?)
            Semantics(
              liveRegion: true,
              child: Text(
                requestMessage(context, error),
                style: TextStyle(color: context.colors.error),
              ),
            ),
          FilledButton(
            onPressed: _busy || _word.text.trim().isEmpty ? null : _save,
            child: Text(context.l.save),
          ),
        ],
      ),
    );
  }
}
