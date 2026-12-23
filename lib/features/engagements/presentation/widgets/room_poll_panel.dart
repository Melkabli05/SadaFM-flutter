import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/engagements/presentation/providers/live_activity_actions.dart';
import 'package:sadafm_mobile/features/engagements/presentation/widgets/activity_appearance.dart';
import 'package:sadafm_mobile/features/engagements/presentation/widgets/activity_answer_option.dart';
import 'package:sadafm_mobile/features/rooms/models/joined_room.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/live_voice_provider.dart';

/// A poll is independent of the current game. Keep votes and totals server-owned.
class RoomPollPanel extends ConsumerStatefulWidget {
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
  ConsumerState<RoomPollPanel> createState() => _RoomPollPanelState();
}

class _RoomPollPanelState extends ConsumerState<RoomPollPanel> {
  (String, String)? _pendingVote;

  Future<void> _vote(String pollId, String choice) async {
    if (_pendingVote != null) return;
    setState(() => _pendingVote = (pollId, choice));
    try {
      await ref
          .read(liveActivityActionsProvider(widget.voice))
          .vote(pollId, choice);
    } finally {
      if (mounted) setState(() => _pendingVote = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final voice = widget.voice, room = widget.room;
    final poll = room.poll;
    if (poll == null) return const SizedBox.shrink();
    final open = poll['status'] == 'OPEN';
    final selected = room.snapshot['engagement']['myPollVote'];
    final question = poll['question'] as String;
    final pollId = poll['id'] as String;
    final canVote =
        open &&
        voice.connected &&
        voice.fresh &&
        !voice.busy &&
        _pendingVote == null;
    if (widget.onOpenFocus case final expand?) {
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
    return Card.filled(
      key: const ValueKey('room-expanded-poll'),
      margin: EdgeInsets.zero,
      color: tone.container,
      shape: SadaShapes.surface,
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
            if (open && selected != null)
              Text(
                context.l.activityAnswerSubmitted,
                style: context.text.labelMedium?.copyWith(
                  color: tone.onContainer,
                ),
              ),
            for (final choice in ['A', 'B'])
              ActivityAnswerOption.poll(
                optionKey: ValueKey('room-poll-option-$choice'),
                text: poll['option$choice'] as String,
                selected: selected == choice,
                count: poll['count$choice'] is int
                    ? poll['count$choice'] as int
                    : null,
                pending: open && _pendingVote == (pollId, choice),
                results: !open,
                onPressed: canVote && selected != choice
                    ? () => _vote(pollId, choice)
                    : null,
              ),
          ],
        ),
      ),
    );
  }
}
