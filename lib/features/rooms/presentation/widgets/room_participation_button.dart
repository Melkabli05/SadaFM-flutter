import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_cupertino_dock_button.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';

// Use a directional pair so these actions cannot be mistaken for audio
// settings, sending a comment, or hanging up.
const roomJoinStageIcon = Icons.arrow_circle_up_outlined;
const roomBackToAudienceIcon = Icons.arrow_circle_down_outlined;

// Material Expressive small icon button: 40dp painted, 48dp padded target.
const roomDockButtonSize = Size.square(40);

/// The same motion, shape, and focus feedback for live and preview controls.
/// Only confirmed state changes morph the shape; the touch target never moves.
class RoomParticipationButton extends StatefulWidget {
  const RoomParticipationButton({
    required this.label,
    required this.icon,
    required this.onPressed,
    this.toggled,
    this.attention = false,
    this.prominent = false,
    this.showLabel = false,
    this.onAccentSurface = false,
    super.key,
  });

  final String label;
  final IconData icon;
  final VoidCallback? onPressed;
  final bool? toggled;
  final bool attention;
  final bool prominent;
  final bool showLabel;
  final bool onAccentSurface;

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
    final emphasized = _active || widget.attention || widget.prominent;
    if (usesCupertinoRoomControls(context) && !widget.showLabel) {
      final colors = context.colors;
      return Semantics(
        liveRegion: widget.attention,
        child: RoomCupertinoDockButton(
          key: const ValueKey('room-participation'),
          label: widget.label,
          icon: widget.icon,
          toggled: widget.toggled,
          iconSize: 20,
          onPressed: widget.onPressed,
          foreground: emphasized ? colors.onPrimary : colors.onPrimaryContainer,
          background: widget.onPressed == null
              ? colors.surfaceContainerHigh
              : emphasized
              ? colors.primary
              : widget.onAccentSurface
              ? colors.surface
              : colors.primaryContainer,
        ),
      );
    }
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
          final shape = switch ((widget.showLabel, progress)) {
            (true, final amount) => OutlinedBorder.lerp(
              SadaShapes.pill,
              SadaShapes.large,
              amount,
            )!,
            (_, 0.0) => const CircleBorder(),
            (_, 1.0) => SadaShapes.large,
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
                : widget.onAccentSurface
                ? context.colors.surface
                : context.colors.primaryContainer,
            child: widget.showLabel
                ? Tooltip(
                    message: widget.label,
                    excludeFromSemantics: true,
                    child: TextButton.icon(
                      key: const ValueKey('room-participation'),
                      onPressed: widget.onPressed,
                      style: TextButton.styleFrom(
                        shape: shape,
                        padding: const EdgeInsets.symmetric(
                          horizontal: Space.sm,
                        ),
                        foregroundColor: emphasized
                            ? context.colors.onPrimary
                            : context.colors.onPrimaryContainer,
                      ),
                      icon: icon!,
                      label: Text(
                        widget.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  )
                : IconButton(
                    key: const ValueKey('room-participation'),
                    tooltip: widget.label,
                    isSelected: widget.toggled,
                    onPressed: widget.onPressed,
                    style: IconButton.styleFrom(
                      sizeVariant: ButtonSizeVariant.medium,
                      shapeVariant: ButtonShapeVariant.round,
                      shape: shape,
                      animationDuration: Duration.zero,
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

/// Leaving the stage is a neutral listening action, not a room exit.
class RoomReturnToAudienceButton extends StatelessWidget {
  const RoomReturnToAudienceButton({
    required this.onPressed,
    this.compact = false,
    super.key,
  });

  final VoidCallback? onPressed;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final tone = SadaAccent.lavender.colors(context.colors);
    void onReturn() {
      HapticFeedback.selectionClick();
      onPressed!();
    }

    if (usesCupertinoRoomControls(context)) {
      return RoomCupertinoDockButton(
        key: const ValueKey('room-return-to-audience'),
        label: context.l.roomBackToAudience,
        icon: roomBackToAudienceIcon,
        onPressed: onPressed == null ? null : onReturn,
        foreground: tone.onContainer,
        background: tone.container,
      );
    }
    return IconButton.filledTonal(
      key: const ValueKey('room-return-to-audience'),
      tooltip: context.l.roomBackToAudience,
      style: IconButton.styleFrom(
        minimumSize: compact
            ? roomDockButtonSize
            : const Size.square(Space.xxxxl),
        fixedSize: compact ? roomDockButtonSize : null,
        visualDensity: compact ? VisualDensity.standard : null,
        tapTargetSize: MaterialTapTargetSize.padded,
        sizeVariant: ButtonSizeVariant.small,
        shapeVariant: ButtonShapeVariant.square,
        backgroundColor: tone.container,
        foregroundColor: tone.onContainer,
        animationDuration: SadaMotion.duration(context, SadaMotion.fast),
      ),
      onPressed: onPressed == null ? null : onReturn,
      icon: Icon(roomBackToAudienceIcon, size: compact ? 18 : 22),
    );
  }
}
