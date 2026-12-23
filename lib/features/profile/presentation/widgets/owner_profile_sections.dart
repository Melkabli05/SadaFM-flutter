import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';

class OwnerProfileEditButton extends StatelessWidget {
  const OwnerProfileEditButton({required this.onPressed, super.key});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => FilledButton.icon(
    key: const ValueKey('owner-profile-edit'),
    onPressed: onPressed,
    icon: const Icon(Icons.edit_outlined),
    label: Text(context.l.editProfile, textAlign: TextAlign.center),
    style: FilledButton.styleFrom(
      minimumSize: const Size(48, 56),
      sizeVariant: ButtonSizeVariant.medium,
      shapeVariant: ButtonShapeVariant.round,
      animationDuration: SadaMotion.shouldReduceMotion(context)
          ? Duration.zero
          : null,
      shape: SadaMotion.shouldReduceMotion(context) ? SadaShapes.pill : null,
    ),
  );
}

/// The person's own words are the feature; no placeholder voice or filler.
class OwnerProfileBio extends StatelessWidget {
  const OwnerProfileBio(this.bio, {super.key});

  final String bio;

  @override
  Widget build(BuildContext context) => Card.filled(
    key: const ValueKey('owner-profile-bio'),
    margin: EdgeInsets.zero,
    color: context.colors.surfaceContainerLow,
    shape: SadaShapes.expressiveSurface,
    child: Padding(
      padding: const EdgeInsets.all(Space.md),
      child: Text(bio, style: context.text.bodyMedium),
    ),
  );
}
