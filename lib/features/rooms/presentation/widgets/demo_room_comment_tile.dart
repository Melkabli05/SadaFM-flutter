import 'package:intl/intl.dart' show Bidi;
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/reaction_feedback.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/rooms/data/demo_avatars.dart';
import 'package:sadafm_mobile/features/rooms/models/room.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_correction_card.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_comment_actions.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_comment_gesture.dart';

/// An offline example of a comment, using the same correction and reaction
/// visuals as a live room without pretending to change anyone else's data.
class DemoRoomCommentTile extends StatelessWidget {
  const DemoRoomCommentTile(
    this.comment, {
    this.original,
    this.authorOverride,
    this.onReply,
    required this.onActions,
    required this.onReaction,
    this.myReaction,
    super.key,
  });

  final DemoRoomComment comment;
  final DemoRoomComment? original;
  final VoidCallback? onReply;
  final ValueChanged<BuildContext> onActions;
  final ValueChanged<String> onReaction;
  final String? myReaction;

  final String? authorOverride;

  String get _author => authorOverride ?? comment.author;

  Future<void> _showOriginal(BuildContext context, DemoRoomComment source) =>
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        showDragHandle: true,
        shape: SadaShapes.sheet,
        sheetAnimationStyle: SadaMotion.controlSheet(context),
        builder: (context) => SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(Space.lg, 0, Space.lg, Space.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              spacing: Space.xs,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        context.l.originalMessage,
                        style: context.text.titleLarge,
                      ),
                    ),
                    IconButton(
                      tooltip: context.l.close,
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
                Text(source.author, style: context.text.labelLarge),
                Text(
                  source.text,
                  textDirection: _direction(source.text),
                  style: context.text.bodyMedium,
                ),
              ],
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final counts = {...comment.reactions};
    final local = myReaction;
    final localEmoji = local == null ? null : roomCommentReactions[local];
    if (localEmoji != null) counts[localEmoji] = (counts[localEmoji] ?? 0) + 1;
    return RoomCommentGesture(
      label: '$_author. ${comment.gif == null ? comment.text : context.l.gif}',
      onReplySelected: onReply,
      onOpenActions: () => onActions(context),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: Space.sm),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: Space.sm,
          children: [
            PersonAvatar(_author, radius: 16, imageUrl: demoAvatarFor(_author)),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: Space.xxs,
                children: [
                  Text(_author, style: context.text.labelLarge),
                  if (original case final source?)
                    TextButton.icon(
                      onPressed: () => _showOriginal(context, source),
                      icon: const Icon(Icons.reply, size: 16),
                      label: Text(
                        comment.corrected == null
                            ? context.l.replyingTo(source.text)
                            : context.l.originalMessage,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      style: TextButton.styleFrom(
                        alignment: AlignmentDirectional.centerStart,
                        minimumSize: const Size(0, 48),
                        padding: const EdgeInsetsDirectional.symmetric(
                          horizontal: Space.xs,
                        ),
                      ),
                    ),
                  if (comment.gif case final gif?)
                    Semantics(
                      image: true,
                      label: '${context.l.gif}: ${gif.title}',
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(SadaRadii.medium),
                        child: Image.asset(
                          SadaMotion.shouldReduceMotion(context)
                              ? gif.previewUrl
                              : gif.url,
                          key: const ValueKey('demo-room-inline-gif'),
                          width: 192,
                          height: 120,
                          fit: BoxFit.cover,
                          excludeFromSemantics: true,
                          errorBuilder: (_, _, _) =>
                              Text(context.l.gifUnavailable),
                        ),
                      ),
                    )
                  else if (comment.corrected case final corrected?)
                    RoomCorrectionCard(
                      original: comment.text,
                      corrected: corrected,
                    )
                  else
                    Text(
                      comment.text,
                      textDirection: _direction(comment.text),
                      style: context.text.bodyMedium,
                    ),
                  if (comment.tip case final tip?)
                    Text(
                      tip,
                      textDirection: _direction(tip),
                      style: context.text.bodySmall,
                    ),
                  if (counts.isNotEmpty)
                    Wrap(
                      spacing: Space.xs,
                      runSpacing: Space.xxs,
                      children: [
                        for (final entry in counts.entries)
                          SadaReactionChip(
                            emoji: entry.key,
                            count: entry.value,
                            selected: entry.key == localEmoji,
                            scale: const AlwaysStoppedAnimation(1),
                            onPressed: () {
                              final reaction = roomCommentReactions.entries
                                  .where((item) => item.value == entry.key)
                                  .firstOrNull;
                              if (reaction != null) onReaction(reaction.key);
                            },
                          ),
                      ],
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  static TextDirection _direction(String text) =>
      Bidi.detectRtlDirectionality(text)
      ? TextDirection.rtl
      : TextDirection.ltr;
}
