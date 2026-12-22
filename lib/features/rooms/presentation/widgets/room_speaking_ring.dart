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

/// A state badge layered over the avatar, not an extra row under every name.
class RoomSpeakerStateBadge extends StatelessWidget {
  const RoomSpeakerStateBadge({
    required this.speaking,
    required this.muted,
    super.key,
  });

  final bool speaking;
  final bool? muted;

  @override
  Widget build(BuildContext context) {
    final active = speaking && muted != true;
    final colors = context.colors;
    final tone = SadaAccent.ocean.colors(colors);
    final glyph = active
        ? Icons.graphic_eq_rounded
        : muted == true
        ? Icons.mic_off_outlined
        : null;
    final badge = glyph == null
        ? const SizedBox.shrink(key: ValueKey('speaker-badge-idle'))
        : DecoratedBox(
            key: ValueKey(glyph),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: active ? tone.container : colors.surfaceContainerHighest,
              border: Border.all(color: colors.surface, width: 1.5),
            ),
            child: Padding(
              padding: const EdgeInsets.all(3),
              child: Icon(
                glyph,
                size: 12,
                color: active ? tone.onContainer : colors.onSurfaceVariant,
              ),
            ),
          );
    // The parent tile already announces the participant and microphone state.
    return ExcludeSemantics(
      child: IgnorePointer(
        child: AnimatedSwitcher(
          duration: SadaMotion.duration(context, SadaMotion.fast),
          switchInCurve: SadaMotion.spatialCurve,
          child: badge,
        ),
      ),
    );
  }
}

/// Shared stage avatar. The live and preview owners supply confirmed or scripted state.
class RoomSpeakerAvatar extends StatelessWidget {
  const RoomSpeakerAvatar({
    required this.avatar,
    required this.speaking,
    required this.muted,
    this.seconds,
    this.turnMark,
    this.ringKey,
    super.key,
  });

  final Widget avatar;
  final bool speaking;
  final bool? muted;
  final int? seconds;
  final Widget? turnMark;
  final Key? ringKey;

  @override
  Widget build(BuildContext context) => Stack(
    clipBehavior: Clip.none,
    children: [
      RoomSpeakingRing(key: ringKey, speaking: speaking, child: avatar),
      if (seconds case final remaining?)
        PositionedDirectional(
          start: -2,
          top: -2,
          child: RoomShortTurnBadge(remaining),
        ),
      if (turnMark case final mark?)
        PositionedDirectional(end: -2, top: -2, child: mark),
      PositionedDirectional(
        end: -2,
        bottom: -2,
        child: RoomSpeakerStateBadge(speaking: speaking, muted: muted),
      ),
    ],
  );
}

/// Shared short-turn badge. The owning session supplies the remaining time.
class RoomShortTurnBadge extends StatelessWidget {
  const RoomShortTurnBadge(this.seconds, {super.key});
  final int seconds;

  @override
  Widget build(BuildContext context) {
    final tone = SadaAccent.coral.colors(context.colors);
    return DecoratedBox(
      decoration: ShapeDecoration(
        color: tone.container,
        shape: SadaShapes.pill,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: Space.xs,
          vertical: Space.xxs,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: Space.xxs,
          children: [
            Icon(Icons.timer_outlined, color: tone.onContainer, size: 12),
            Text(
              MaterialLocalizations.of(context).formatDecimal(seconds),
              semanticsLabel: context.l.microMicSecondsLeft(seconds),
              style: context.text.labelSmall?.copyWith(
                color: tone.onContainer,
                fontWeight: FontWeight.w700,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
