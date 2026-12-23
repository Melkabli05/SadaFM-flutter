import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_mention_text.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/reaction_feedback.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/rooms/data/demo_avatars.dart';
import 'package:sadafm_mobile/features/rooms/models/room.dart';
import 'package:sadafm_mobile/design_system/language_correction_card.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_comment_actions.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_comment_surface.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_comment_gesture.dart';

/// An offline example of a comment, using the same correction and reaction
/// visuals as a live room without pretending to change anyone else's data.
class DemoRoomCommentTile extends StatelessWidget {
  const DemoRoomCommentTile(
    this.comment, {
    this.original,
    this.authorOverride,
    this.onReply,
    this.onOpenOriginal,
    this.jumpAnchor,
    this.jumpHighlighted = false,
    required this.onActions,
    required this.onReaction,
    this.myReaction,
    super.key,
  });

  final DemoRoomComment comment;
  final DemoRoomComment? original;
  final VoidCallback? onReply, onOpenOriginal;
  final Key? jumpAnchor;
  final bool jumpHighlighted;
  final ValueChanged<BuildContext> onActions;
  final ValueChanged<String> onReaction;
  final String? myReaction;

  final String? authorOverride;

  String get _author => authorOverride ?? comment.author;

  @override
  Widget build(BuildContext context) {
    final counts = {...comment.reactions};
    final local = myReaction;
    final localEmoji = local == null ? null : roomCommentReactions[local];
    if (localEmoji != null) counts[localEmoji] = (counts[localEmoji] ?? 0) + 1;
    final inlineAuthor = comment.gif == null && comment.corrected == null;
    return RoomCommentGesture(
      key: jumpAnchor,
      jumpHighlighted: jumpHighlighted,
      label: '$_author. ${comment.gif == null ? comment.text : context.l.gif}',
      onReplySelected: onReply,
      onOpenActions: () => onActions(context),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: Space.xxs),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: Space.xs,
          children: [
            SizedBox.square(
              dimension: Space.xxxxl,
              child: Center(
                child: PersonAvatar(
                  _author,
                  radius: Space.lg,
                  imageUrl: demoAvatarFor(_author),
                ),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: Space.xxs,
                children: [
                  if (!inlineAuthor)
                    ExcludeSemantics(
                      child: Text(
                        _author,
                        style: context.text.roomPersonName?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  if (original case final source?)
                    RoomCommentQuoteButton(
                      onPressed: onOpenOriginal,
                      preview: source.gif == null ? source.text : context.l.gif,
                    )
                  else if (comment.replyTo != null)
                    Text(
                      context.l.roomOriginalUnavailable,
                      style: context.text.labelSmall,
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
                    LanguageCorrectionCard(
                      original: comment.text,
                      corrected: corrected,
                      tip: comment.tip,
                    )
                  else
                    RoomCommentBubble(
                      child: ExcludeSemantics(
                        child: RoomMentionText(
                          text: comment.text,
                          authorLabel: inlineAuthor ? _author : null,
                          mentions: comment.mentions,
                        ),
                      ),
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
}
