import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/chats/models/message.dart';
import 'package:sadafm_mobile/l10n/language_labels.dart';

/// Material You card for a shared live voice room inside a chat thread,
/// using `SadaAccent.positive` semantic tokens and a full-width `FilledButton`.
class ChatRoomShareCard extends StatelessWidget {
  const ChatRoomShareCard({required this.share, this.onJoin, super.key});

  final ChatRoomShare share;
  final VoidCallback? onJoin;

  @override
  Widget build(BuildContext context) {
    final positive = SadaAccent.positive.colors(context.colors);
    return Card(
      margin: EdgeInsets.zero,
      elevation: 1,
      shadowColor: context.colors.shadow.withValues(alpha: 0.12),
      color: context.colors.surfaceContainerLowest,
      shape: SadaShapes.large,
      child: Padding(
        padding: const EdgeInsets.all(Space.md),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: Space.xs,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 6,
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: positive.ink,
                    shape: BoxShape.circle,
                  ),
                  child: const SizedBox.square(dimension: 8),
                ),
                Text(
                  'Live voice room',
                  style: context.text.labelMedium?.copyWith(
                    color: positive.ink,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            Text(
              share.title,
              style: context.text.titleMedium?.copyWith(
                color: context.colors.onSurface,
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              '${languageLabel(context, share.language)} · ${share.participantCount} participants',
              style: context.text.bodySmall?.copyWith(
                color: context.colors.onSurfaceVariant,
              ),
            ),
            if (onJoin != null) ...[
              const SizedBox(height: Space.xs),
              FilledButton(
                onPressed: onJoin,
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(44),
                  shape: const StadiumBorder(),
                ),
                child: Text(context.l.join),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
