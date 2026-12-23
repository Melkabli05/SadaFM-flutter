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
    this.inlineVote = false,
    this.alternate,
    super.key,
  });

  final LiveVoice voice;
  final JoinedRoom room;
  final VoidCallback? onOpenFocus;
  final bool inlineVote;
  final Widget? alternate;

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
    final resultsHidden = poll['resultsHidden'] == true;
    final named = poll['anonymous'] == false;
    // Only server-provided voter IDs may be associated with visible room names.
    final people = {
      for (final person in [...room.speakers, ...room.audience])
        if (person.name?.trim().isNotEmpty == true) person.id: person.name!,
    };
    List<String> namesFor(String choice) {
      final raw = poll['voters$choice'];
      if (!named || resultsHidden || raw is! List) return const [];
      return raw
          .whereType<String>()
          .toSet()
          .map((id) => people[id])
          .whereType<String>()
          .toList();
    }

    final selected = room.snapshot['engagement']['myPollVote'];
    final question = poll['question'] as String;
    final deadline = poll['endsAt'];
    final startedAt = poll['startedAt'];
    Widget? countdown({bool compact = true}) =>
        open && deadline is int && deadline > 0
        ? ActivityCountdown(
            endsAt: deadline,
            startedAt: startedAt is int ? startedAt : null,
            now: () => voice.serverNowMillis,
            compact: compact,
          )
        : null;
    final pollId = poll['id'] as String;
    final canVote =
        open &&
        voice.connected &&
        voice.fresh &&
        !voice.busy &&
        _pendingVote == null;
    if (widget.onOpenFocus case final expand?) {
      final contained =
          widget.inlineVote &&
          ((open && !named) || (poll['status'] == 'CLOSED' && !resultsHidden));
      return RoomActivityRail(
        code: 'POLL',
        alternate: widget.alternate,
        peek: RoomActivityPeek(
          key: const ValueKey('room-poll-strip'),
          contained: contained,
          code: 'POLL',
          title: context.l.poll,
          detailLines: 2,
          status: named && open
              ? context.l.activityNamedVoting
              : !open
              ? context.l.activityResultsReady
              : selected != null && !widget.inlineVote
              ? context.l.activityAnswerSubmitted
              : null,
          detail: question,
          countdown: countdown(),
          onOpen: expand,
        ),
        inlineContent: contained
            ? InlineRoomChoices(
                key: const ValueKey('room-inline-poll'),
                options: [poll['optionA'] as String, poll['optionB'] as String],
                counts: [
                  if (!resultsHidden && poll['countA'] is int)
                    poll['countA'] as int
                  else
                    null,
                  if (!resultsHidden && poll['countB'] is int)
                    poll['countB'] as int
                  else
                    null,
                ],
                selectedIndex: selected == 'A'
                    ? 0
                    : selected == 'B'
                    ? 1
                    : null,
                pendingIndex: _pendingVote == (pollId, 'A')
                    ? 0
                    : _pendingVote == (pollId, 'B')
                    ? 1
                    : null,
                enabled: canVote,
                results: !open,
                onVote: (index) => _vote(pollId, index == 0 ? 'A' : 'B'),
              )
            : null,
      );
    }

    final a = poll['countA'], b = poll['countB'];
    final total = !resultsHidden && a is int && b is int && a >= 0 && b >= 0
        ? a + b
        : null;
    return Card.filled(
      semanticContainer: false,
      key: const ValueKey('room-expanded-poll'),
      margin: EdgeInsets.zero,
      color: context.colors.surfaceContainerLow,
      shape: SadaShapes.surface,
      child: Padding(
        padding: const EdgeInsets.all(Space.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: Space.sm,
          children: [
            ActivityHeading(
              code: 'POLL',
              title: context.l.poll,
              trailing: room.canManage && open
                  ? IconButton(
                      tooltip: context.l.closePoll,
                      onPressed: canVote
                          ? () => ref
                                .read(liveActivityActionsProvider(voice))
                                .closePoll(poll['id'] as String)
                          : null,
                      icon: const Icon(Icons.stop_circle_outlined),
                    )
                  : null,
            ),
            ActivityPromptCard(code: 'POLL', prompt: question),
            ?countdown(compact: false),
            if (named && open)
              Text(
                context.l.activityNamedVoteNotice,
                style: context.text.bodySmall,
              ),
            if (!open)
              Text(
                context.l.activityResultsReady,
                style: context.text.labelMedium?.copyWith(
                  color: context.colors.onSurfaceVariant,
                ),
              ),
            if (open && resultsHidden)
              Text(
                context.l.activityResultsHidden,
                style: context.text.bodySmall,
              ),
            if (open && selected != null)
              Text(
                context.l.activityAnswerSubmitted,
                style: context.text.labelMedium?.copyWith(
                  color: context.colors.onSurfaceVariant,
                ),
              ),
            for (final choice in ['A', 'B']) ...[
              ActivityAnswerOption.poll(
                optionKey: ValueKey('room-poll-option-$choice'),
                groupShape: InlineRoomChoices.shapeFor(
                  choice == 'A' ? 0 : 1,
                  2,
                ),
                text: poll['option$choice'] as String,
                selected: selected == choice,
                count: !resultsHidden && poll['count$choice'] is int
                    ? poll['count$choice'] as int
                    : null,
                total: total,
                pending: open && _pendingVote == (pollId, choice),
                results: !open,
                onPressed: canVote && selected != choice
                    ? () => _vote(pollId, choice)
                    : null,
              ),
              if (namesFor(choice) case final names when names.isNotEmpty)
                Text(names.join(', '), style: context.text.bodySmall),
            ],
          ],
        ),
      ),
    );
  }
}
