import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/message_actions.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';

Future<void> explainUnavailableRoomCommentReport(BuildContext context) =>
    showAdaptiveDialog<void>(
      context: context,
      builder: (context) => AlertDialog.adaptive(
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
