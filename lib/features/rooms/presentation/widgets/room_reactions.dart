import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/rooms/models/room_reaction.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/live_voice_provider.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_session_sheet.dart';

class RoomReactions extends StatelessWidget {
  const RoomReactions(this.voice, {this.tonal = true, super.key});
  final LiveVoice voice;
  final bool tonal;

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
    final id = voice.roomId;
    final reaction = await showRoomSessionSheet<String>(
      context: context,
      voice: voice,
      showDragHandle: true,
      builder: (_) => const RoomReactionPicker(),
    );
    if (reaction != null && context.mounted && voice.roomId == id) {
      await voice.sendReaction(reaction);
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
        : IconButton(
            tooltip: context.l.reaction,
            onPressed: react,
            icon: const Icon(Icons.add_reaction_outlined),
          );
  }
}

class RoomReactionPicker extends StatelessWidget {
  const RoomReactionPicker({super.key});

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(Space.md, 0, Space.md, Space.md),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: Space.xs,
        children: [
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: Text(context.l.reactToRoom, style: context.text.titleLarge),
          ),
          Wrap(
            spacing: Space.xs,
            runSpacing: Space.xs,
            alignment: WrapAlignment.center,
            children: [
              for (final entry in roomReactionEmojis.entries)
                IconButton.filledTonal(
                  key: ValueKey('room-react-${entry.key}'),
                  tooltip: RoomReactions.label(context, entry.key),
                  onPressed: () => Navigator.pop(context, entry.key),
                  icon: Text(entry.value, style: const TextStyle(fontSize: 24)),
                  style: IconButton.styleFrom(
                    minimumSize: const Size.square(Space.xxxxl),
                    animationDuration: SadaMotion.duration(
                      context,
                      SadaMotion.fast,
                    ),
                  ).copyWith(shape: SadaShapes.press(context)),
                ),
            ],
          ),
        ],
      ),
    ),
  );
}

/// Reactions float over the stage without moving speakers or comments.
/// Repeated emoji share a count; the last new event triggers one soft pop.
class RoomReactionStage extends StatelessWidget {
  const RoomReactionStage({
    required this.bursts,
    required this.child,
    super.key,
  });

  final List<RoomReactionBurst> bursts;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final latest = <String, RoomReactionBurst>{};
    final counts = <String, int>{};
    for (final burst in bursts.reversed) {
      latest.putIfAbsent(burst.reaction, () => burst);
      counts.update(burst.reaction, (count) => count + 1, ifAbsent: () => 1);
    }
    return Stack(
      clipBehavior: Clip.hardEdge,
      children: [
        child,
        if (latest.isNotEmpty)
          PositionedDirectional(
            top: Space.xs,
            end: Space.xs,
            child: IgnorePointer(
              child: Wrap(
                spacing: Space.xs,
                children: [
                  for (final burst in latest.values.take(3).toList().reversed)
                    TweenAnimationBuilder<double>(
                      key: ValueKey('stage-reaction-${burst.id}'),
                      tween: Tween(begin: .88, end: 1),
                      duration: SadaMotion.duration(
                        context,
                        SadaMotion.standard,
                      ),
                      curve: Curves.easeOutBack,
                      builder: (_, scale, child) =>
                          Transform.scale(scale: scale, child: child),
                      child: _ReactionPill(
                        burst: burst,
                        count: counts[burst.reaction]!,
                      ),
                    ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _ReactionPill extends StatelessWidget {
  const _ReactionPill({required this.burst, required this.count});

  final RoomReactionBurst burst;
  final int count;

  @override
  Widget build(BuildContext context) => Semantics(
    label: count == 1
        ? RoomReactions.label(context, burst.reaction)
        : context.l.reactionCount(burst.emoji, count),
    child: ExcludeSemantics(
      child: DecoratedBox(
        decoration: ShapeDecoration(
          color: context.colors.tertiaryContainer,
          shape: SadaShapes.pill,
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: Space.sm,
            vertical: Space.xxs,
          ),
          child: Text(
            count == 1 ? burst.emoji : '${burst.emoji} $count',
            style: context.text.labelLarge?.copyWith(
              color: context.colors.onTertiaryContainer,
            ),
          ),
        ),
      ),
    ),
  );
}
