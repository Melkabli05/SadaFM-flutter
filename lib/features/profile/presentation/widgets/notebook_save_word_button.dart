import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/auth/presentation/providers/session_provider.dart';
import 'package:sadafm_mobile/features/profile/presentation/providers/notebook_api_provider.dart';

class NotebookSaveWordButton extends ConsumerStatefulWidget {
  const NotebookSaveWordButton({
    required this.word,
    required this.clue,
    required this.languageCode,
    super.key,
  });

  final String word, clue, languageCode;

  @override
  ConsumerState<NotebookSaveWordButton> createState() =>
      _NotebookSaveWordButtonState();
}

class _NotebookSaveWordButtonState
    extends ConsumerState<NotebookSaveWordButton> {
  bool _working = false;
  bool _saved = false;
  bool _failed = false;

  Future<void> _save(String subject) async {
    setState(() {
      _working = true;
      _failed = false;
    });
    try {
      await ref
          .read(notebookApiProvider)
          .saveWordClue(widget.word, widget.clue, widget.languageCode);
      if (mounted && ref.read(sessionProvider).asData?.value == subject) {
        setState(() => _saved = true);
      }
    } catch (_) {
      if (mounted && ref.read(sessionProvider).asData?.value == subject) {
        setState(() => _failed = true);
      }
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final subject = ref.watch(sessionProvider).asData?.value;
    ref.listen(sessionProvider, (before, after) {
      if (before?.asData?.value != after.asData?.value) {
        setState(() {
          _saved = false;
          _failed = false;
        });
      }
    });
    if (subject == null) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_saved)
          Semantics(liveRegion: true, child: Text(context.l.notebookSaved))
        else
          TextButton.icon(
            onPressed: _working ? null : () => _save(subject),
            icon: const Icon(Icons.bookmark_add_outlined),
            label: Text(context.l.notebookSave),
          ),
        if (_failed)
          Semantics(
            liveRegion: true,
            child: Text(context.l.notebookSaveFailed),
          ),
      ],
    );
  }
}
