import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/message_actions.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';

Future<void> explainUnavailableRoomCommentReport(BuildContext context) =>
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.l.roomReportComment),
        content: Text(context.l.roomCommentReportUnavailable),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(context.l.close),
          ),
        ],
      ),
    );

const roomCommentReactions = <String, String>{
  'HEART': '❤️',
  'THUMBS_UP': '👍',
  'LAUGH': '😂',
  'CLAP': '👏',
  'FIRE': '🔥',
  'SMILE': '😊',
  'SPARKLES': '✨',
  'WOW': '😮',
  'THANKS': '🙏',
  'PARTY': '🎉',
};

enum RoomCommentAction {
  copy,
  reply,
  correct,
  translate,
  report,
  pin,
  unpin,
  mute,
  unmute,
  delete,
}

class RoomCommentActionResult {
  const RoomCommentActionResult.action(this.action) : reaction = null;
  const RoomCommentActionResult.reaction(this.reaction) : action = null;
  final RoomCommentAction? action;
  final String? reaction;
}

Future<RoomCommentActionResult?> showRoomCommentActions({
  required BuildContext context,
  required String author,
  required String content,
  required bool own,
  required List<RoomCommentAction> actions,
  required bool canReact,
  required String? selectedReaction,
  Listenable? session,
  bool Function()? sessionIsCurrent,
}) async {
  RoomCommentActionResult? result;

  MessageMenuAction item(RoomCommentAction action) => (
    label: switch (action) {
      RoomCommentAction.copy => context.l.dmCopy,
      RoomCommentAction.reply => context.l.reply,
      RoomCommentAction.correct => context.l.suggestCorrection,
      RoomCommentAction.translate => context.l.translateComment,
      RoomCommentAction.report => context.l.roomReportComment,
      RoomCommentAction.pin => context.l.pinChatComment,
      RoomCommentAction.unpin => context.l.unpinChatComment,
      RoomCommentAction.mute => context.l.muteInRoomChat,
      RoomCommentAction.unmute => context.l.unmuteInRoomChat,
      RoomCommentAction.delete => context.l.deleteChatComment,
    },
    icon: switch (action) {
      RoomCommentAction.copy => Icons.copy_outlined,
      RoomCommentAction.reply => Icons.reply,
      RoomCommentAction.correct => Icons.spellcheck,
      RoomCommentAction.translate => Icons.g_translate,
      RoomCommentAction.report => Icons.flag_outlined,
      RoomCommentAction.pin ||
      RoomCommentAction.unpin => Icons.push_pin_outlined,
      RoomCommentAction.mute => Icons.volume_off_outlined,
      RoomCommentAction.unmute => Icons.volume_up_outlined,
      RoomCommentAction.delete => Icons.delete_outline,
    },
    color: switch (action) {
      RoomCommentAction.correct => context.colors.tertiary,
      RoomCommentAction.delete => context.colors.error,
      _ => null,
    },
    onTap: () => result = RoomCommentActionResult.action(action),
  );

  await showMessageActions(
    context: context,
    own: own,
    preview: MessageActionPreview(author: author, text: content, own: own),
    selectedReaction: roomCommentReactions[selectedReaction],
    onReact: canReact
        ? (emoji) {
            final match = roomCommentReactions.entries
                .where((entry) => entry.value == emoji)
                .firstOrNull;
            if (match != null) {
              result = RoomCommentActionResult.reaction(match.key);
            }
          }
        : null,
    primaryActions: [
      for (final action in const [
        RoomCommentAction.reply,
        RoomCommentAction.copy,
        RoomCommentAction.correct,
        RoomCommentAction.translate,
      ])
        if (actions.contains(action)) item(action),
    ],
    secondaryActions: [
      for (final action in actions)
        if (action.index >= RoomCommentAction.report.index) item(action),
    ],
    session: session,
    sessionIsCurrent: sessionIsCurrent,
  );
  return result;
}

class RoomCorrectionDraft {
  const RoomCorrectionDraft(this.corrected, this.explanation);
  final String corrected;
  final String? explanation;
}

class RoomCorrectionComposer extends StatefulWidget {
  const RoomCorrectionComposer({
    required this.original,
    required this.canSubmit,
    required this.onSubmit,
    super.key,
  });
  final String original;
  final bool canSubmit;
  final Future<bool> Function(RoomCorrectionDraft draft) onSubmit;

  @override
  State<RoomCorrectionComposer> createState() => _RoomCorrectionComposerState();
}

class _RoomCorrectionComposerState extends State<RoomCorrectionComposer> {
  late final _corrected = TextEditingController();
  late final _explanation = TextEditingController();
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _corrected.dispose();
    _explanation.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final corrected = _corrected.text.trim();
    if (corrected.isEmpty || !widget.canSubmit || _submitting) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    final submitted = await widget.onSubmit(
      RoomCorrectionDraft(
        corrected,
        _explanation.text.trim().isEmpty ? null : _explanation.text.trim(),
      ),
    );
    if (!mounted) return;
    if (submitted) {
      Navigator.pop(context);
    } else {
      setState(() {
        _submitting = false;
        _error = context.l.requestFailed;
      });
    }
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(
      Space.lg,
      Space.lg,
      Space.lg,
      MediaQuery.viewInsetsOf(context).bottom + Space.lg,
    ),
    child: SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(context.l.suggestCorrection, style: context.text.titleLarge),
          const SizedBox(height: Space.md),
          Text(context.l.originalMessage, style: context.text.labelMedium),
          const SizedBox(height: Space.xs),
          Text(widget.original),
          const SizedBox(height: Space.md),
          TextField(
            key: const ValueKey('room-correction-text'),
            controller: _corrected,
            autofocus: true,
            maxLength: 500,
            minLines: 1,
            maxLines: 3,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(labelText: context.l.correctedSentence),
          ),
          const SizedBox(height: Space.sm),
          TextField(
            key: const ValueKey('room-correction-tip'),
            controller: _explanation,
            maxLength: 200,
            minLines: 1,
            maxLines: 2,
            decoration: InputDecoration(
              labelText: context.l.correctionExplanation,
            ),
          ),
          if (_corrected.text.trim().isNotEmpty)
            Container(
              padding: const EdgeInsets.all(Space.md),
              decoration: BoxDecoration(
                color: context.colors.tertiaryContainer,
                borderRadius: BorderRadius.circular(SadaRadii.large),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.l.correctionPreview,
                    style: context.text.labelLarge,
                  ),
                  const SizedBox(height: Space.sm),
                  Text(
                    widget.original,
                    style: const TextStyle(
                      decoration: TextDecoration.lineThrough,
                    ),
                  ),
                  const SizedBox(height: Space.xs),
                  Text(_corrected.text, style: context.text.titleMedium),
                ],
              ),
            ),
          const SizedBox(height: Space.md),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: Space.sm),
              child: Semantics(
                liveRegion: true,
                child: Text(
                  _error!,
                  style: TextStyle(color: context.colors.error),
                ),
              ),
            ),
          FilledButton(
            onPressed:
                _corrected.text.trim().isEmpty ||
                    !widget.canSubmit ||
                    _submitting
                ? null
                : _submit,
            child: _submitting
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(context.l.sendCorrection),
          ),
        ],
      ),
    ),
  );
}
