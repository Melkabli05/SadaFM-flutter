import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';

class ConversationTopicSuggestions extends StatelessWidget {
  const ConversationTopicSuggestions({
    required this.title,
    required this.topics,
    required this.showAnotherLabel,
    required this.useTopicLabel,
    required this.onSelected,
    required this.onShowAnother,
    super.key,
  });

  final String title;
  final List<String> topics;
  final String showAnotherLabel;
  final String useTopicLabel;
  final ValueChanged<String> onSelected;
  final VoidCallback onShowAnother;

  @override
  Widget build(BuildContext context) {
    final sheetWidth = math.min(
      MediaQuery.sizeOf(context).width,
      SadaBreakpoints.modalMaxWidth,
    );
    final maximumLabelWidth = math.max(
      0.0,
      sheetWidth - Space.lg * 2 - Space.xxl,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: context.text.titleSmall),
        const SizedBox(height: Space.xs),
        Wrap(
          spacing: Space.sm,
          runSpacing: Space.xs,
          children: [
            for (final topic in topics)
              ActionChip(
                tooltip: useTopicLabel,
                label: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: maximumLabelWidth),
                  child: Text(
                    topic,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                backgroundColor: context.colors.secondaryContainer,
                onPressed: () => onSelected(topic),
              ),
          ],
        ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            onPressed: onShowAnother,
            icon: const Icon(Icons.refresh),
            label: Text(showAnotherLabel),
            style: TextButton.styleFrom(
              minimumSize: const Size(48, 48),
              padding: const EdgeInsetsDirectional.only(end: Space.sm),
            ),
          ),
        ),
      ],
    );
  }
}
