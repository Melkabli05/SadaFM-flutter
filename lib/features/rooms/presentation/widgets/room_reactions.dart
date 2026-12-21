import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/live_voice_provider.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_session_sheet.dart';

/// Direct room-level reactions keep the same labeled 48dp target in all docks.
class RoomReactionShortcut extends StatelessWidget {
  const RoomReactionShortcut({required this.onPressed, super.key});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => IconButton(
    key: const ValueKey('room-reaction-shortcut'),
    tooltip: context.l.reactToRoom,
    onPressed: onPressed,
    icon: const Icon(Icons.sentiment_satisfied_alt_outlined, size: 18),
    style: IconButton.styleFrom(
      foregroundColor: context.colors.onPrimaryContainer,
      animationDuration: SadaMotion.duration(context, SadaMotion.fast),
    ).copyWith(shape: SadaShapes.press(context, rest: SadaShapes.pill)),
    constraints: const BoxConstraints.tightFor(
      width: Space.xxxxl,
      height: Space.xxxxl,
    ),
  );
}

class RoomReactions extends StatelessWidget {
  const RoomReactions(this.voice, {this.tonal = true, super.key});
  final LiveVoice voice;
  final bool tonal;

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

  Future<void> openPicker(BuildContext context) async {
    final roomId = voice.roomId;
    final reaction = await showRoomReactionPicker(context, voice: voice);
    if (reaction != null && context.mounted && voice.roomId == roomId) {
      await voice.sendReaction(reaction.$1);
    }
  }

  @override
  Widget build(BuildContext context) {
    final VoidCallback? react = voice.connected && voice.fresh && !voice.busy
        ? () => openPicker(context)
        : null;
    return tonal
        ? IconButton.filledTonal(
            style: context.tonalActionStyle,
            tooltip: context.l.reaction,
            constraints: const BoxConstraints.tightFor(width: 48, height: 48),
            onPressed: react,
            icon: const Icon(Icons.add_reaction_outlined),
          )
        : RoomReactionShortcut(onPressed: react);
  }
}

/// Same labeled picker in the offline preview and the live room.
Future<(String, String)?> showRoomReactionPicker(
  BuildContext context, {
  LiveVoice? voice,
}) {
  Widget content(BuildContext context) {
    final colors = context.colors;
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(Space.md, 0, Space.md, Space.md),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: Space.sm,
          children: [
            Padding(
              padding: const EdgeInsetsDirectional.only(start: Space.xs),
              child: Text(
                context.l.reactToRoom,
                style: context.text.titleLarge,
              ),
            ),
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 272),
                child: Wrap(
                  alignment: WrapAlignment.center,
                  spacing: Space.xs,
                  runSpacing: Space.xs,
                  children: [
                    for (final reaction in RoomReactions.reactions)
                      IconButton.filledTonal(
                        tooltip: RoomReactions.label(context, reaction.$1),
                        style: IconButton.styleFrom(
                          minimumSize: const Size.square(48),
                          fixedSize: const Size.square(48),
                          visualDensity: VisualDensity.standard,
                          backgroundColor: _reactionAccent(reaction.$1)
                              .colors(colors)
                              .container,
                          foregroundColor: _reactionAccent(reaction.$1)
                              .colors(colors)
                              .onContainer,
                          animationDuration: SadaMotion.duration(
                            context,
                            SadaMotion.fast,
                          ),
                        ).copyWith(shape: SadaShapes.press(context)),
                        icon: ExcludeSemantics(
                          child: Text(
                            reaction.$2,
                            style: const TextStyle(fontSize: 24),
                          ),
                        ),
                        onPressed: () {
                          HapticFeedback.selectionClick();
                          Navigator.pop(context, reaction);
                        },
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  if (voice != null) {
    return showRoomSessionSheet<(String, String)>(
      context: context,
      voice: voice,
      builder: content,
      showDragHandle: true,
      isScrollControlled: true,
    );
  }
  return showModalBottomSheet<(String, String)>(
    context: context,
    useSafeArea: true,
    showDragHandle: true,
    isScrollControlled: true,
    sheetAnimationStyle: SadaMotion.controlSheet(context),
    builder: content,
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
