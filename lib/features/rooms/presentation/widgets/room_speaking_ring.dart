import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';

/// Keep avatar geometry steady on every audio update. Paint a single state
/// transition rather than looping while the participant is speaking.
class RoomSpeakingRing extends StatelessWidget {
  const RoomSpeakingRing({
    required this.speaking,
    required this.child,
    super.key,
  });

  final bool speaking;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final ink = SadaEnergy.speaking(context);
    return SadaEnergySweep(
      active: speaking,
      accent: SadaEnergy.electricAqua,
      strokeWidth: Space.xxs,
      child: AnimatedContainer(
        duration: SadaMotion.duration(
          context,
          speaking ? SadaMotion.fast : SadaMotion.standard,
        ),
        curve: SadaMotion.effectsCurve,
        foregroundDecoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: speaking ? ink : ink.withValues(alpha: 0),
            width: Space.xxs,
          ),
        ),
        child: Padding(padding: const EdgeInsets.all(Space.xxs), child: child),
      ),
    );
  }
}
