import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';

/// The same motion, shape, and focus feedback for live and preview controls.
class RoomParticipationButton extends StatelessWidget {
  const RoomParticipationButton({
    required this.label,
    required this.icon,
    required this.onPressed,
    this.toggled,
    this.attention = false,
    super.key,
  });

  final String label;
  final IconData icon;
  final VoidCallback? onPressed;
  final bool? toggled;
  final bool attention;

  @override
  Widget build(BuildContext context) {
    final active = toggled == true;
    final emphasized = active || attention;
    final shape = active ? SadaShapes.large : const CircleBorder();
    return Semantics(
      liveRegion: attention,
      toggled: toggled,
      child: Material(
        key: const ValueKey('room-primary-shape'),
        animationDuration: SadaMotion.duration(context, SadaMotion.fast),
        shape: shape,
        color: onPressed == null
            ? context.colors.surfaceContainerHigh
            : emphasized
            ? context.colors.primary
            : context.colors.primaryContainer,
        child: IconButton(
          key: const ValueKey('room-participation'),
          tooltip: label,
          onPressed: onPressed,
          style: IconButton.styleFrom(
            shape: shape,
            foregroundColor: emphasized
                ? context.colors.onPrimary
                : context.colors.onPrimaryContainer,
          ),
          icon: AnimatedSwitcher(
            duration: SadaMotion.duration(context, SadaMotion.fast),
            switchInCurve: SadaMotion.effectsCurve,
            switchOutCurve: SadaMotion.effectsCurve,
            child: Icon(icon, key: ValueKey(icon)),
          ),
        ),
      ),
    );
  }
}
