import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';

/// The first-message welcome offers editable text, never a send action.
class DmGreetingWelcome extends StatelessWidget {
  const DmGreetingWelcome({
    required this.name,
    required this.starters,
    required this.onUseStarter,
    super.key,
  });

  final String name;
  final List<String> starters;
  final ValueChanged<String> onUseStarter;

  @override
  Widget build(BuildContext context) {
    final tone = SadaAccent.ocean.colors(context.colors);
    return Align(
      alignment: Alignment.bottomCenter,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(Space.md),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Material(
            color: tone.container,
            shape: SadaShapes.expressiveSurface,
            child: Padding(
              padding: const EdgeInsets.all(Space.md),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: Space.sm,
                children: [
                  Row(
                    spacing: Space.sm,
                    children: [
                      ExcludeSemantics(
                        child: Icon(
                          Icons.waving_hand_outlined,
                          color: tone.onContainer,
                        ),
                      ),
                      Expanded(
                        child: Semantics(
                          header: true,
                          child: Text(
                            context.l.peopleQuickHiTo(name),
                            style: context.text.titleLarge?.copyWith(
                              color: tone.onContainer,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  Text(
                    context.l.dmGreetingHint,
                    style: context.text.bodyMedium?.copyWith(
                      color: tone.onContainer,
                    ),
                  ),
                  for (final (index, starter) in starters.indexed)
                    FilledButton.tonal(
                      key: ValueKey('dm-starter-$index'),
                      style: FilledButton.styleFrom(
                        backgroundColor: context.colors.surfaceContainerLowest,
                        foregroundColor: context.colors.onSurface,
                        alignment: AlignmentDirectional.centerStart,
                        padding: const EdgeInsets.symmetric(
                          horizontal: Space.md,
                          vertical: Space.sm,
                        ),
                        shape: SadaShapes.medium,
                      ),
                      onPressed: () => onUseStarter(starter),
                      child: Text(starter),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
