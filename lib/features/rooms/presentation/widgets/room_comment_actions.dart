import 'package:material_ui/material_ui.dart';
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

const roomCommentReactions = <String, (String, String)>{
  'HEART': ('❤️', 'reactionHeart'),
  'THUMBS_UP': ('👍', 'reactionThumbsUp'),
  'LAUGH': ('😂', 'reactionLaugh'),
  'CLAP': ('👏', 'reactionClap'),
  'FIRE': ('🔥', 'reactionFire'),
  'SMILE': ('😊', 'reactionSmile'),
  'SPARKLES': ('✨', 'reactionSparkles'),
  'WOW': ('😮', 'reactionWow'),
  'THANKS': ('🙏', 'reactionThanks'),
  'PARTY': ('🎉', 'reactionParty'),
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

class RoomCommentActionsSheet extends StatelessWidget {
  const RoomCommentActionsSheet({
    required this.author,
    required this.content,
    required this.actions,
    required this.canReact,
    required this.selectedReaction,
    super.key,
  });

  final String author;
  final String content;
  final List<RoomCommentAction> actions;
  final bool canReact;
  final String? selectedReaction;

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight:
            (MediaQuery.sizeOf(context).height -
                    MediaQuery.viewInsetsOf(context).bottom)
                .clamp(0.0, MediaQuery.sizeOf(context).height)
                .toDouble() *
            0.82,
      ),
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          Space.lg,
          Space.md,
          Space.lg,
          MediaQuery.viewInsetsOf(context).bottom + Space.lg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(author, style: context.text.titleSmall),
            ),
            const SizedBox(height: Space.xs),
            Text(content, maxLines: 4, overflow: TextOverflow.ellipsis),
            const SizedBox(height: Space.sm),
            if (canReact || selectedReaction != null)
              Wrap(
                alignment: WrapAlignment.center,
                children: [
                  for (final entry in roomCommentReactions.entries)
                    IconButton(
                      constraints: const BoxConstraints.tightFor(
                        width: 48,
                        height: 48,
                      ),
                      tooltip: roomCommentReactionLabel(
                        context,
                        entry.value.$2,
                      ),
                      isSelected: entry.key == selectedReaction,
                      style: IconButton.styleFrom(
                        animationDuration: SadaMotion.duration(
                          context,
                          SadaMotion.fast,
                        ),
                        backgroundColor: entry.key == selectedReaction
                            ? context.colors.primaryContainer
                            : null,
                      ).copyWith(shape: SadaShapes.press(context)),
                      onPressed: canReact
                          ? () => Navigator.pop(
                              context,
                              RoomCommentActionResult.reaction(entry.key),
                            )
                          : null,
                      icon: Text(
                        entry.value.$1,
                        style: const TextStyle(fontSize: 24),
                      ),
                    ),
                ],
              ),
            const Divider(),
            for (final action in actions)
              ListTile(
                minTileHeight: 48,
                iconColor: action == RoomCommentAction.delete
                    ? context.colors.error
                    : null,
                textColor: action == RoomCommentAction.delete
                    ? context.colors.error
                    : null,
                leading: Icon(_actionIcon(action)),
                title: Text(_actionLabel(context, action)),
                onTap: () => Navigator.pop(
                  context,
                  RoomCommentActionResult.action(action),
                ),
              ),
          ],
        ),
      ),
    ),
  );
}

String _actionLabel(BuildContext context, RoomCommentAction action) =>
    switch (action) {
      RoomCommentAction.copy => context.l.copyMessage,
      RoomCommentAction.reply => context.l.reply,
      RoomCommentAction.correct => context.l.suggestCorrection,
      RoomCommentAction.translate => context.l.translateComment,
      RoomCommentAction.report => context.l.roomReportComment,
      RoomCommentAction.pin => context.l.pinChatComment,
      RoomCommentAction.unpin => context.l.unpinChatComment,
      RoomCommentAction.mute => context.l.muteInRoomChat,
      RoomCommentAction.unmute => context.l.unmuteInRoomChat,
      RoomCommentAction.delete => context.l.deleteChatComment,
    };

IconData _actionIcon(RoomCommentAction action) => switch (action) {
  RoomCommentAction.copy => Icons.copy_all_outlined,
  RoomCommentAction.reply => Icons.reply,
  RoomCommentAction.correct => Icons.translate,
  RoomCommentAction.translate => Icons.g_translate,
  RoomCommentAction.report => Icons.flag_outlined,
  RoomCommentAction.pin || RoomCommentAction.unpin => Icons.push_pin_outlined,
  RoomCommentAction.mute ||
  RoomCommentAction.unmute => Icons.volume_off_outlined,
  RoomCommentAction.delete => Icons.delete_outline,
};

String roomCommentReactionLabel(BuildContext context, String key) =>
    switch (key) {
      'reactionHeart' => context.l.reactionHeart,
      'reactionThumbsUp' => context.l.reactionThumbsUp,
      'reactionLaugh' => context.l.reactionLaugh,
      'reactionClap' => context.l.reactionClap,
      'reactionFire' => context.l.reactionFire,
      'reactionSmile' => context.l.reactionSmile,
      'reactionSparkles' => context.l.reactionSparkles,
      'reactionWow' => context.l.reactionWow,
      'reactionThanks' => context.l.reactionThanks,
      _ => context.l.reactionParty,
    };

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
