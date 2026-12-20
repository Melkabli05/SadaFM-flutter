import 'package:flutter/physics.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';

/// The same motion, shape, and focus feedback for live and preview controls.
/// Only confirmed state changes morph the shape; the touch target never moves.
class RoomParticipationButton extends StatefulWidget {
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
  State<RoomParticipationButton> createState() =>
      _RoomParticipationButtonState();
}

class _RoomParticipationButtonState extends State<RoomParticipationButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _shape;
  bool get _active => widget.toggled == true;
  double get _target => _active ? 1 : 0;

  @override
  void initState() {
    super.initState();
    _shape = AnimationController.unbounded(vsync: this, value: _target);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (SadaMotion.shouldReduceMotion(context)) _shape.value = _target;
  }

  @override
  void didUpdateWidget(RoomParticipationButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if ((oldWidget.toggled == true) == _active) return;
    if (SadaMotion.shouldReduceMotion(context)) {
      _shape.value = _target;
    } else {
      _shape.animateWith(
        SpringSimulation(
          Springs.expressiveDefaultSpatial,
          _shape.value,
          _target,
          _shape.velocity,
          snapToEnd: true,
        ),
      );
    }
  }

  @override
  void dispose() {
    _shape.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final emphasized = _active || widget.attention;
    return Semantics(
      liveRegion: widget.attention,
      toggled: widget.toggled,
      child: AnimatedBuilder(
        animation: _shape,
        child: AnimatedSwitcher(
          duration: SadaMotion.duration(context, SadaMotion.fast),
          switchInCurve: SadaMotion.effectsCurve,
          switchOutCurve: SadaMotion.effectsCurve,
          child: Icon(widget.icon, key: ValueKey(widget.icon)),
        ),
        builder: (context, icon) {
          final progress = _shape.value.clamp(0.0, 1.0);
          final shape = switch (progress) {
            0.0 => const CircleBorder(),
            1.0 => SadaShapes.large,
            _ => OutlinedBorder.lerp(
              const CircleBorder(),
              SadaShapes.large,
              progress,
            )!,
          };
          return Material(
            key: const ValueKey('room-primary-shape'),
            // Spatial motion is owned by the spring, not a second implicit tween.
            animationDuration: SadaMotion.instant,
            shape: shape,
            color: widget.onPressed == null
                ? context.colors.surfaceContainerHigh
                : emphasized
                ? context.colors.primary
                : context.colors.primaryContainer,
            child: IconButton(
              key: const ValueKey('room-participation'),
              tooltip: widget.label,
              onPressed: widget.onPressed,
              style: IconButton.styleFrom(
                shape: shape,
                foregroundColor: emphasized
                    ? context.colors.onPrimary
                    : context.colors.onPrimaryContainer,
              ),
              icon: icon!,
            ),
          );
        },
      ),
    );
  }
}
