import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/engagements/presentation/providers/live_activity_actions.dart';
import 'package:sadafm_mobile/features/engagements/presentation/widgets/activity_appearance.dart';
import 'package:sadafm_mobile/features/rooms/models/joined_room.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/live_voice_provider.dart';

/// A poll is independent of the current game. Keep votes and totals server-owned.
class RoomPollPanel extends ConsumerWidget {
  const RoomPollPanel({
    required this.voice,
    required this.room,
    this.onOpenFocus,
    super.key,
  });

  final LiveVoice voice;
  final JoinedRoom room;
  final VoidCallback? onOpenFocus;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final poll = room.poll;
    if (poll == null) return const SizedBox.shrink();
    final open = poll['status'] == 'OPEN';
    final selected = room.snapshot['engagement']['myPollVote'];
    final question = poll['question'] as String;
    final canVote = open && voice.connected && voice.fresh && !voice.busy;
    if (onOpenFocus case final expand?) {
      return RoomActivityPeek(
        key: const ValueKey('room-poll-strip'),
        code: 'POLL',
        title: context.l.poll,
        status: !open
            ? context.l.activityResultsReady
            : selected != null
            ? context.l.activityAnswerSubmitted
            : null,
        detail: question,
        onOpen: expand,
      );
    }

    final tone = activityAccent('POLL').colors(context.colors);
    return Material(
      key: const ValueKey('room-expanded-poll'),
      color: tone.container,
      shape: SadaShapes.expressiveSurface,
      child: Padding(
        padding: const EdgeInsets.all(Space.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: Space.sm,
          children: [
            Row(
              children: [
                Icon(activityIcon('POLL'), color: tone.onContainer),
                const SizedBox(width: Space.sm),
                Expanded(
                  child: Text(
                    context.l.poll,
                    style: context.text.roomSectionTitle?.copyWith(
                      color: tone.onContainer,
                    ),
                  ),
                ),
                if (room.canManage && open)
                  IconButton(
                    tooltip: context.l.closePoll,
                    onPressed: canVote
                        ? () => ref
                              .read(liveActivityActionsProvider(voice))
                              .closePoll(poll['id'] as String)
                        : null,
                    icon: const Icon(Icons.stop_circle_outlined),
                    color: tone.onContainer,
                  ),
              ],
            ),
            Text(
              question,
              style: context.text.roomActivityPrompt?.copyWith(
                color: tone.onContainer,
              ),
            ),
            if (!open)
              Text(
                context.l.activityResultsReady,
                style: context.text.labelMedium?.copyWith(
                  color: tone.onContainer,
                ),
              ),
            for (final choice in ['A', 'B'])
              Semantics(
                selected: selected == choice,
                child: OutlinedButton(
                  key: ValueKey('room-poll-option-$choice'),
                  onPressed: canVote
                      ? () => voice.perform(
                          (id) =>
                              voice.api.vote(id, poll['id'] as String, choice),
                        )
                      : null,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(48, 48),
                    alignment: AlignmentDirectional.centerStart,
                    backgroundColor: selected == choice
                        ? context.colors.primaryContainer
                        : context.colors.surfaceContainerLowest,
                    foregroundColor: selected == choice
                        ? context.colors.onPrimaryContainer
                        : context.colors.onSurface,
                    padding: const EdgeInsets.all(Space.md),
                    animationDuration: SadaMotion.duration(
                      context,
                      SadaMotion.fast,
                    ),
                  ).copyWith(shape: SadaShapes.press(context)),
                  child: Row(
                    spacing: Space.sm,
                    children: [
                      Icon(
                        selected == choice
                            ? Icons.check_circle
                            : Icons.radio_button_unchecked,
                        size: 20,
                      ),
                      Expanded(child: Text(poll['option$choice'] as String)),
                      if (poll['count$choice'] case final int count)
                        Text(
                          MaterialLocalizations.of(context)
                              .formatDecimal(count),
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
}
