import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_cupertino_dock_button.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/live_voice_provider.dart';

/// Direct room-level reactions keep the same labeled 48dp target in all docks.
class RoomReactionShortcut extends StatelessWidget {
  const RoomReactionShortcut({
    required this.onPressed,
    this.selected = false,
    super.key,
  });

  final VoidCallback? onPressed;
  final bool selected;

  @override
  Widget build(BuildContext context) => TextFieldTapRegion(
    child: usesCupertinoRoomControls(context)
        ? RoomCupertinoDockButton(
            key: const ValueKey('room-reaction-shortcut'),
            label: context.l.reactToRoom,
            icon: selected
                ? Icons.sentiment_satisfied_alt
                : Icons.sentiment_satisfied_alt_outlined,
            toggled: selected,
            foreground: context.colors.onPrimaryContainer,
            background: selected ? context.colors.primaryContainer : null,
            onPressed: onPressed,
          )
        : IconButton(
            key: const ValueKey('room-reaction-shortcut'),
            tooltip: context.l.reactToRoom,
            onPressed: onPressed,
            isSelected: selected,
            icon: const Icon(Icons.sentiment_satisfied_alt_outlined, size: 18),
            selectedIcon: const Icon(Icons.sentiment_satisfied_alt, size: 18),
            style: IconButton.styleFrom(
              sizeVariant: ButtonSizeVariant.small,
              shapeVariant: ButtonShapeVariant.round,
              foregroundColor: context.colors.onPrimaryContainer,
              backgroundColor: selected
                  ? context.colors.primaryContainer
                  : null,
              animationDuration: SadaMotion.duration(context, SadaMotion.fast),
            ),
            constraints: const BoxConstraints.tightFor(
              width: Space.xxxxl,
              height: Space.xxxxl,
            ),
          ),
  );
}

abstract final class RoomReactions {
  static const reactions = [
    ('THUMBS_UP', '👍'),
    ('HEART', '❤️'),
    ('LAUGH', '😂'),
    ('CLAP', '👏'),
    ('FIRE', '🔥'),
    ('PARTY', '🎉'),
    ('SMILE', '😊'),
    ('SPARKLES', '✨'),
    ('WOW', '😮'),
    ('THANKS', '🙏'),
  ];

  static String label(BuildContext context, String reaction) =>
      switch (reaction) {
        'THUMBS_UP' => context.l.reactionThumbsUp,
        'HEART' => context.l.reactionHeart,
        'LAUGH' => context.l.reactionLaugh,
        'CLAP' => context.l.reactionClap,
        'FIRE' => context.l.reactionFire,
        'PARTY' => context.l.reactionParty,
        'SMILE' => context.l.reactionSmile,
        'SPARKLES' => context.l.reactionSparkles,
        'WOW' => context.l.reactionWow,
        'THANKS' => context.l.reactionThanks,
        _ => context.l.reaction,
      };
}

/// A horizontal tray above the dock. It doesn't take focus from the editor.
class RoomReactionStrip extends StatelessWidget {
  const RoomReactionStrip({required this.onReaction, super.key});

  final ValueChanged<(String, String)> onReaction;

  @override
  Widget build(BuildContext context) => TextFieldTapRegion(
    child: Semantics(
      container: true,
      label: context.l.reactToRoom,
      child: Material(
        key: const ValueKey('room-reaction-strip'),
        color: context.colors.surfaceContainerLowest,
        shape: SadaShapes.pill.copyWith(
          side: BorderSide(color: context.colors.outlineVariant),
        ),
        clipBehavior: Clip.antiAlias,
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          primary: false,
          padding: const EdgeInsets.symmetric(horizontal: Space.xs),
          child: Row(
            children: [
              for (final reaction in RoomReactions.reactions)
                IconButton(
                  key: ValueKey('room-reaction-${reaction.$1}'),
                  tooltip: RoomReactions.label(context, reaction.$1),
                  style: IconButton.styleFrom(
                    fixedSize: const Size.square(48),
                    minimumSize: const Size.square(48),
                    visualDensity: VisualDensity.standard,
                    animationDuration: SadaMotion.duration(
                      context,
                      SadaMotion.fast,
                    ),
                  ).copyWith(shape: SadaShapes.press(context)),
                  icon: ExcludeSemantics(
                    child: Text(
                      reaction.$2,
                      textScaler: TextScaler.noScaling,
                      style: const TextStyle(fontSize: 23),
                    ),
                  ),
                  onPressed: () {
                    HapticFeedback.selectionClick();
                    onReaction(reaction);
                  },
                ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Only show a few recent server-confirmed reactions, without owning dock space.
class RoomReactionBursts extends StatelessWidget {
  const RoomReactionBursts(this.voice, {super.key});
  final LiveVoice voice;

  @override
  Widget build(BuildContext context) {
    final bursts = voice.reactionBursts;
    return IgnorePointer(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: Space.xs,
        children: [
          for (final burst in bursts.skip(
            (bursts.length - 3).clamp(0, bursts.length),
          ))
            RoomReactionPulse(
              key: ValueKey(burst.id),
              reaction: burst.reaction,
              emoji: burst.emoji,
            ),
        ],
      ),
    );
  }
}

SadaAccent _reactionAccent(String reaction) => switch (reaction) {
  'HEART' || 'FIRE' => SadaAccent.coral,
  'PARTY' || 'SPARKLES' => SadaAccent.lavender,
  _ => SadaAccent.ocean,
};

/// A short one-shot lift. The badge has the same size before and after it.
class RoomReactionPulse extends StatelessWidget {
  const RoomReactionPulse({
    required this.reaction,
    required this.emoji,
    super.key,
  });
  final String reaction, emoji;

  @override
  Widget build(BuildContext context) {
    final tone = _reactionAccent(reaction).colors(context.colors);
    final badge = Semantics(
      label: RoomReactions.label(context, reaction),
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: ShapeDecoration(
          color: tone.container,
          shape: SadaShapes.pill,
        ),
        child: Padding(
          padding: const EdgeInsets.all(Space.xs),
          child: Text(
            emoji,
            style: context.text.titleLarge?.copyWith(color: tone.onContainer),
          ),
        ),
      ),
    );
    if (SadaMotion.shouldReduceMotion(context)) return badge;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: SadaMotion.emphasized,
      curve: SadaMotion.spatialCurve,
      child: badge,
      builder: (context, progress, child) => Transform.translate(
        offset: Offset(0, (1 - progress) * 8),
        child: Transform.scale(scale: .8 + .2 * progress, child: child),
      ),
    );
  }
}
