import 'package:intl/intl.dart' show Bidi;
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';

class RoomCorrectionCard extends StatelessWidget {
  const RoomCorrectionCard({
    required this.original,
    required this.corrected,
    this.eventAt,
    super.key,
  });

  final String original, corrected;
  final DateTime? eventAt;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(top: Space.xs),
    padding: const EdgeInsets.all(Space.sm),
    decoration: BoxDecoration(
      color: context.colors.tertiaryContainer,
      borderRadius: BorderRadius.circular(SadaRadii.commentBubble),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            SadaEnergyMark(
              eventAt: eventAt,
              accent: SadaEnergy.lilac,
              child: Icon(
                Icons.translate,
                size: 16,
                color: context.colors.onTertiaryContainer,
              ),
            ),
            const SizedBox(width: Space.xs),
            Flexible(
              child: Text(
                context.l.suggestedCorrection,
                style: context.text.labelMedium?.copyWith(
                  color: context.colors.onTertiaryContainer,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: Space.xs),
        Text(context.l.originalMessage, style: context.text.labelSmall),
        Text(
          original,
          textDirection: _messageDirection(original),
          style: context.text.bodySmall?.copyWith(
            color: context.colors.onTertiaryContainer,
            decoration: TextDecoration.lineThrough,
          ),
        ),
        const SizedBox(height: Space.xs),
        Text(context.l.roomCorrectedText, style: context.text.labelSmall),
        Text(
          corrected,
          textDirection: _messageDirection(corrected),
          style: context.text.bodyMedium?.copyWith(
            color: context.colors.onTertiaryContainer,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    ),
  );
}

TextDirection _messageDirection(String text) =>
    Bidi.detectRtlDirectionality(text) ? TextDirection.rtl : TextDirection.ltr;
