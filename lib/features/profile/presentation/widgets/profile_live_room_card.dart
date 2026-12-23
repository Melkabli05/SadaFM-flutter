import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';

/// Profile context for the room the owner is currently hosting.
class ProfileLiveRoomCard extends StatelessWidget {
  const ProfileLiveRoomCard({
    required this.title,
    required this.count,
    required this.onReturnToRoom,
    this.preview = false,
    super.key,
  });

  final String title;
  final int count;
  final VoidCallback onReturnToRoom;
  final bool preview;

  @override
  Widget build(BuildContext context) {
    final tone = SadaAccent.coral.colors(context.colors);
    return Card.filled(
      margin: EdgeInsets.zero,
      color: tone.container,
      shape: SadaShapes.surface,
      child: Padding(
        padding: const EdgeInsets.all(Space.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            SadaStatusCue(
              icon: preview ? Icons.visibility_outlined : Icons.graphic_eq,
              label: preview
                  ? context.l.demoPreview
                  : context.l.profileYouAreLive,
              color: tone.onContainer,
            ),
            const SizedBox(height: Space.xs),
            Text(
              title,
              style: context.text.sectionTitle?.copyWith(
                color: tone.onContainer,
              ),
            ),
            const SizedBox(height: Space.xs),
            Text(
              context.l.roomAttendance(count),
              style: context.text.bodyMedium?.copyWith(color: tone.onContainer),
            ),
            const SizedBox(height: Space.sm),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                minimumSize: const Size(48, 56),
                sizeVariant: ButtonSizeVariant.medium,
                shapeVariant: ButtonShapeVariant.round,
                animationDuration: SadaMotion.shouldReduceMotion(context)
                    ? Duration.zero
                    : null,
                shape: SadaMotion.shouldReduceMotion(context)
                    ? SadaShapes.pill
                    : null,
              ),
              onPressed: onReturnToRoom,
              icon: const Icon(Icons.headphones_outlined),
              label: Text(context.l.returnRoom),
            ),
          ],
        ),
      ),
    );
  }
}
