import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';

class ConversationStarterSuggestion extends StatelessWidget {
  const ConversationStarterSuggestion({
    required this.title,
    required this.conversationTitle,
    required this.isCurrentRoomTitle,
    required this.selectedLabel,
    required this.useAsTitleLabel,
    required this.showAnotherLabel,
    required this.onUseAsTitle,
    required this.onShowAnother,
    super.key,
  });

  final String title;
  final String conversationTitle;
  final bool isCurrentRoomTitle;
  final String selectedLabel;
  final String useAsTitleLabel;
  final String showAnotherLabel;
  final VoidCallback? onUseAsTitle;
  final VoidCallback? onShowAnother;

  @override
  Widget build(BuildContext context) => Card.filled(
    color: context.colors.secondaryContainer,
    shape: SadaShapes.large,
    child: Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        Space.md,
        Space.xs,
        Space.xs,
        Space.xs,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                Icons.lightbulb_outline,
                size: 20,
                color: context.colors.onSecondaryContainer,
              ),
              const SizedBox(width: Space.xs),
              Expanded(
                child: Text(
                  title,
                  style: context.text.titleSmall?.copyWith(
                    color: context.colors.onSecondaryContainer,
                  ),
                ),
              ),
              IconButton(
                tooltip: showAnotherLabel,
                onPressed: onShowAnother,
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(
              Space.sm,
              0,
              Space.sm,
              Space.xs,
            ),
            child: Text(
              conversationTitle,
              style: context.text.titleMedium?.copyWith(
                color: context.colors.onSecondaryContainer,
              ),
            ),
          ),
          if (isCurrentRoomTitle)
            Padding(
              padding: const EdgeInsetsDirectional.only(
                start: Space.sm,
                bottom: Space.xs,
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.check_circle_outline,
                    size: 18,
                    color: context.colors.onSecondaryContainer,
                  ),
                  const SizedBox(width: Space.xs),
                  Expanded(
                    child: Text(
                      selectedLabel,
                      style: context.text.bodyMedium?.copyWith(
                        color: context.colors.onSecondaryContainer,
                      ),
                    ),
                  ),
                ],
              ),
            )
          else
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton(
                onPressed: onUseAsTitle,
                child: Text(useAsTitleLabel),
              ),
            ),
        ],
      ),
    ),
  );
}
