import 'package:flutter/services.dart';
import 'package:intl/intl.dart' show Bidi;
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/chats/utils/correction_diff.dart';

enum CorrectionStatus { pending, accepted, dismissed }

/// Expressive word-level diff card for language corrections, shared by both
/// preview conversations and signed-in DM threads (mirrors Angular web).
class ChatCorrectionCard extends StatelessWidget {
  const ChatCorrectionCard({
    required this.original,
    required this.corrected,
    this.tip,
    this.eventAt,
    this.status = CorrectionStatus.pending,
    this.onAccept,
    this.onDismiss,
    super.key,
  });

  final String original;
  final String corrected;
  final String? tip;
  final DateTime? eventAt;
  final CorrectionStatus status;
  final VoidCallback? onAccept;
  final VoidCallback? onDismiss;

  @override
  Widget build(BuildContext context) {
    final diff = computeCorrectionDiff(original, corrected);
    final colors = context.colors;
    final positive = SadaAccent.positive.colors(colors);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final removedBg = colors.errorContainer.withValues(
      alpha: dark ? 0.55 : 0.72,
    );
    final removedFg = colors.onErrorContainer;
    final addedBg = positive.container;
    final addedFg = positive.onContainer;
    final originalDir = Bidi.detectRtlDirectionality(original)
        ? TextDirection.rtl
        : TextDirection.ltr;
    final correctedDir = Bidi.detectRtlDirectionality(corrected)
        ? TextDirection.rtl
        : TextDirection.ltr;
    final canResolve =
        status == CorrectionStatus.pending &&
        (onAccept != null || onDismiss != null);

    return DecoratedBox(
      decoration: ShapeDecoration(
        color: colors.surfaceContainerLowest.withValues(
          alpha: dark ? 0.45 : 0.85,
        ),
        shape: SadaShapes.medium,
        shadows: [
          BoxShadow(
            color: colors.shadow.withValues(alpha: 0.04),
            blurRadius: 4,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(Space.sm),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: Space.xs,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              spacing: Space.xs,
              children: [
                SadaEnergyMark(
                  eventAt: eventAt,
                  accent: SadaEnergy.lilac,
                  child: Icon(
                    Icons.edit_note,
                    size: 18,
                    color: colors.tertiary,
                  ),
                ),
                Text(
                  context.l.dmCorrection,
                  style: context.text.labelMedium?.copyWith(
                    color: colors.tertiary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (status != CorrectionStatus.pending)
                  _StatusBadge(status: status),
              ],
            ),
            Text.rich(
              TextSpan(
                children: [
                  for (final part in diff.originalParts)
                    part.changed
                        ? WidgetSpan(
                            alignment: PlaceholderAlignment.baseline,
                            baseline: TextBaseline.alphabetic,
                            child: Semantics(
                              label: 'Removed wording: ${part.text}',
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  color: removedBg,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 3,
                                    vertical: 1,
                                  ),
                                  child: Text(
                                    part.text,
                                    style: context.text.bodyMedium?.copyWith(
                                      color: removedFg,
                                      decoration: TextDecoration.lineThrough,
                                      decorationColor: removedFg,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          )
                        : TextSpan(
                            text: part.text,
                            style: context.text.bodyMedium?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                ],
              ),
              textDirection: originalDir,
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 4,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 3),
                  child: Icon(
                    Icons.subdirectory_arrow_right,
                    size: 16,
                    color: addedFg,
                  ),
                ),
                Flexible(
                  child: Text.rich(
                    TextSpan(
                      children: [
                        for (final part in diff.correctedParts)
                          part.changed
                              ? WidgetSpan(
                                  alignment: PlaceholderAlignment.baseline,
                                  baseline: TextBaseline.alphabetic,
                                  child: Semantics(
                                    label: 'Added wording: ${part.text}',
                                    child: DecoratedBox(
                                      decoration: BoxDecoration(
                                        color: addedBg,
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 3,
                                          vertical: 1,
                                        ),
                                        child: Text(
                                          part.text,
                                          style: context.text.bodyMedium
                                              ?.copyWith(
                                                color: addedFg,
                                                fontWeight: FontWeight.w700,
                                              ),
                                        ),
                                      ),
                                    ),
                                  ),
                                )
                              : TextSpan(
                                  text: part.text,
                                  style: context.text.bodyMedium?.copyWith(
                                    color: colors.onSurface,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                      ],
                    ),
                    textDirection: correctedDir,
                  ),
                ),
              ],
            ),
            if (tip != null && tip!.trim().isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 4,
                  children: [
                    Icon(
                      Icons.lightbulb_outline,
                      size: 15,
                      color: colors.tertiary,
                    ),
                    Flexible(
                      child: Text(
                        tip!.trim(),
                        style: context.text.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            if (canResolve)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: Space.xs,
                  children: [
                    if (onAccept != null)
                      FilledButton.tonalIcon(
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(48, 36),
                          padding: const EdgeInsets.symmetric(
                            horizontal: Space.sm,
                          ),
                          visualDensity: VisualDensity.compact,
                        ),
                        onPressed: () {
                          HapticFeedback.lightImpact();
                          onAccept!();
                        },
                        icon: const Icon(Icons.check, size: 16),
                        label: Text(context.l.accept),
                      ),
                    if (onDismiss != null)
                      TextButton(
                        style: TextButton.styleFrom(
                          minimumSize: const Size(48, 36),
                          padding: const EdgeInsets.symmetric(
                            horizontal: Space.sm,
                          ),
                          visualDensity: VisualDensity.compact,
                        ),
                        onPressed: () {
                          HapticFeedback.selectionClick();
                          onDismiss!();
                        },
                        child: Text(context.l.decline),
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

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.status});

  final CorrectionStatus status;

  @override
  Widget build(BuildContext context) {
    final accepted = status == CorrectionStatus.accepted;
    final colors = context.colors;
    final positive = SadaAccent.positive.colors(colors);
    final bg = accepted ? positive.container : colors.surfaceContainerHighest;
    final fg = accepted ? positive.onContainer : colors.onSurfaceVariant;
    return DecoratedBox(
      decoration: ShapeDecoration(color: bg, shape: const StadiumBorder()),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: Space.xs, vertical: 1),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 2,
          children: [
            if (accepted) Icon(Icons.check, size: 12, color: fg),
            Text(
              accepted ? 'Accepted' : 'Dismissed',
              style: context.text.labelSmall?.copyWith(
                color: fg,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
