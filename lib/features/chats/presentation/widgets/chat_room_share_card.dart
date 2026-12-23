import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/chats/models/message.dart';
import 'package:sadafm_mobile/l10n/language_labels.dart';

/// Explicitly local room data; the authenticated adapter supplies confirmed
/// availability rather than treating an invitation as a live room.
class ChatRoomShareCard extends StatelessWidget {
  const ChatRoomShareCard({required this.share, this.onJoin, super.key});

  final ChatRoomShare share;
  final VoidCallback? onJoin;

  @override
  Widget build(BuildContext context) => ChatRoomInvitationCard(
    title: share.title,
    metadata:
        '${languageLabel(context, share.language)} · ${context.l.roomAttendance(share.participantCount)}',
    live: true,
    onJoin: onJoin,
  );
}

/// One view for demo shares and confirmed live invitations. Unknown/ended
/// states are deliberately neutral and never expose Join.
class ChatRoomInvitationCard extends StatelessWidget {
  const ChatRoomInvitationCard({
    required this.title,
    required this.metadata,
    required this.live,
    this.onJoin,
    this.onCheck,
    super.key,
  });
  final String title, metadata;
  final bool? live;
  final VoidCallback? onJoin, onCheck;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final active = live == true;
    final ink = active ? colors.onSecondaryContainer : colors.onSurface;
    final reduce = SadaMotion.shouldReduceMotion(context);
    return Card.filled(
      margin: EdgeInsets.zero,
      color: active ? colors.secondaryContainer : colors.surfaceContainerLowest,
      shape: SadaShapes.large,
      child: Padding(
        padding: const EdgeInsets.all(Space.md),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: Space.xs,
          children: [
            Row(
              spacing: Space.xs,
              children: [
                ExcludeSemantics(
                  child: Icon(
                    active
                        ? Icons.spatial_audio_off
                        : Icons.headphones_outlined,
                    size: 20,
                    color: ink,
                  ),
                ),
                Expanded(
                  child: Text(
                    active ? context.l.alertLiveNow : context.l.dmRoomInvite,
                    style: context.text.labelLarge?.copyWith(
                      color: ink,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            Text(
              title,
              style: context.text.titleMedium?.copyWith(
                color: ink,
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(metadata, style: context.text.bodySmall?.copyWith(color: ink)),
            if (!active)
              Text(
                live == false
                    ? context.l.roomUnavailable
                    : context.l.dmAvailabilityUnknown,
                style: context.text.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            if (active && onJoin != null)
              FilledButton.icon(
                onPressed: onJoin,
                style: FilledButton.styleFrom(
                  minimumSize: const Size(48, 56),
                  sizeVariant: ButtonSizeVariant.medium,
                  shapeVariant: ButtonShapeVariant.round,
                  animationDuration: reduce ? Duration.zero : null,
                  shape: reduce ? SadaShapes.pill : null,
                ),
                icon: const Icon(Icons.headphones_outlined),
                label: Text(context.l.join),
              )
            else if (live == null && onCheck != null)
              FilledButton.tonal(
                onPressed: onCheck,
                child: Text(context.l.alertCheckRoom),
              ),
          ],
        ),
      ),
    );
  }
}
