import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/features/engagements/presentation/widgets/activity_editor.dart';
import 'package:sadafm_mobile/features/engagements/presentation/providers/live_activity_actions.dart';
import 'package:sadafm_mobile/features/rooms/models/joined_room.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/live_voice_provider.dart';

class LiveActivityPanel extends ConsumerStatefulWidget {
  const LiveActivityPanel(
    this.voice,
    this.room,
    this.me, {
    this.expandedForFocus = false,
    this.showActivityControls = true,
    this.onOpenFocus,
    super.key,
  });
  final LiveVoice voice;
  final JoinedRoom room;
  final String me;
  final bool expandedForFocus;
  final bool showActivityControls;
  final VoidCallback? onOpenFocus;
  @override
  ConsumerState<LiveActivityPanel> createState() => _PanelState();
}

class _PanelState extends ConsumerState<LiveActivityPanel> {
  final text = TextEditingController();
  late final ExpansibleController expansionController;

  @override
  void initState() {
    super.initState();
    expansionController = ExpansibleController();
    if (widget.expandedForFocus) expansionController.expand();
  }

  @override
  void didUpdateWidget(LiveActivityPanel old) {
    super.didUpdateWidget(old);
    if (old.room.activity?['id'] != widget.room.activity?['id']) text.clear();
    if (old.expandedForFocus != widget.expandedForFocus) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if (widget.expandedForFocus) {
          expansionController.expand();
        } else {
          expansionController.collapse();
        }
      });
    }
  }

  @override
  void dispose() {
    text.dispose();
    expansionController.dispose();
    super.dispose();
  }

  Future<void> stopWordChain(
    BuildContext context,
    LiveActivityActions actions,
    String activityId,
  ) async {
    final confirm = await confirmAction(
      context,
      context.l.stopWordChain,
      description: context.l.stopWordChainPrompt,
      action: context.l.stopWordChain,
      isDestructive: true,
    );
    if (!confirm || !context.mounted) return;
    await actions.stopWordChain(activityId);
  }

  @override
  Widget build(BuildContext c) {
    final voice = widget.voice, room = widget.room, me = widget.me;
    final actions = ref.read(liveActivityActionsProvider(voice)),
        a = room.activity,
        poll = room.poll;
    final showControls = widget.showActivityControls;
    final enabled = voice.fresh && !voice.busy;
    final modes = [
      if (showControls && a == null && room.canManage)
        ...RoomActivity.values.where((v) => v != RoomActivity.poll)
      else if (showControls && a == null && room.role == 'SPEAKER')
        RoomActivity.truths,
      if (showControls && room.canManage && poll?['status'] != 'OPEN')
        RoomActivity.poll,
    ];
    final type = a?['type'], turn = a?['speakerUserId'] == me;
    final wordChain = a?['wordChain'] as Map<String, dynamic>?;
    final categoryLabel = wordChain?['categoryLabel'];
    final chainProgress = wordChain == null
        ? null
        : c.l.wordChainProgress(
            wordChain['currentNumber'] as int,
            wordChain['totalCount'] as int,
            wordChain['remainingCount'] as int,
          );
    final String? activitySummary;
    if (wordChain == null) {
      activitySummary = a?['prompt'] as String?;
    } else {
      activitySummary = '$categoryLabel · $chainProgress';
    }
    final hasAnswer =
        a?['oddIndex'] != null ||
        a?['answerIndex'] != null ||
        a?['answerText'] != null;
    final options = (a?['options'] ?? a?['statements']) as List?;
    final storyTurn =
        type == 'FINISH_SENTENCE' &&
        turn &&
        room.role != 'LISTENER' &&
        a?['storyLineSubmitted'] != true;
    final canGuess =
        type == 'WORD_CHALLENGE' && a?['authorId'] != me && !hasAnswer;
    final socialActivity = const {
      'HOT_SEAT',
      'TWO_TRUTHS',
      'POLL',
    }.contains(type);
    final activityBackground = socialActivity
        ? c.colors.secondaryContainer
        : c.colors.tertiaryContainer;
    final activityForeground = socialActivity
        ? c.colors.onSecondaryContainer
        : c.colors.onTertiaryContainer;
    final activityTitle =
        RoomActivity.values
            .where((v) => v.code == type)
            .firstOrNull
            ?.label(c) ??
        c.l.roomActivity;
    if (widget.onOpenFocus case final open?) {
      if (a == null) return const SizedBox.shrink();
      return Material(
        color: activityBackground,
        shape: SadaShapes.expressiveSurface,
        child: ListTile(
          key: const ValueKey('room-activity-strip'),
          minTileHeight: Space.xxxxl,
          contentPadding: const EdgeInsetsDirectional.symmetric(
            horizontal: Space.md,
          ),
          leading: Icon(Icons.interests_outlined, color: activityForeground),
          textColor: activityForeground,
          title: Text(activityTitle),
          subtitle: activitySummary == null && !hasAnswer
              ? null
              : Text(
                  hasAnswer ? c.l.activityResultsReady : activitySummary!,
                  maxLines: SadaLayout.stacksForLargeText(c) ? null : 1,
                  overflow: SadaLayout.stacksForLargeText(c)
                      ? null
                      : TextOverflow.ellipsis,
                ),
          trailing: Icon(Icons.open_in_full, color: activityForeground),
          onTap: open,
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (a != null)
          Material(
            color: activityBackground,
            shape: SadaShapes.expressiveSurface,
            child: ExpansionTile(
              key: PageStorageKey('room-activity-${room.room.id}'),
              controller: expansionController,
              maintainState: true,
              onExpansionChanged: (_) {
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (mounted) setState(() {});
                });
                WidgetsBinding.instance.ensureVisualUpdate();
              },
              title: Text(
                activityTitle,
                style: c.text.titleMedium?.copyWith(color: activityForeground),
              ),
              subtitle:
                  !expansionController.isExpanded && activitySummary != null
                  ? Text(
                      activitySummary,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: c.text.bodySmall?.copyWith(
                        color: activityForeground,
                      ),
                    )
                  : null,
              childrenPadding: const EdgeInsetsDirectional.fromSTEB(
                Space.md,
                0,
                Space.md,
                Space.md,
              ),
              children: [
                DefaultTextStyle.merge(
                  style: TextStyle(color: activityForeground),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (a['prompt'] is String) Text(a['prompt'] as String),
                      if (a['wordMask'] is String)
                        Text(
                          a['wordMask'] as String,
                          style: c.text.headlineSmall,
                        ),
                      if (wordChain != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(activitySummary!),
                        ),
                      if (options != null)
                        Wrap(
                          spacing: 8,
                          children: [
                            for (var i = 0; i < options.length; i++)
                              ChoiceChip(
                                label: Text(options[i] as String),
                                selected: hasAnswer
                                    ? (a['answerIndex'] ?? a['oddIndex']) == i
                                    : room.snapshot['engagement']?['myGuess'] ==
                                          i,
                                onSelected:
                                    enabled &&
                                        !hasAnswer &&
                                        (type != 'TWO_TRUTHS' ||
                                            a['authorId'] != me)
                                    ? (_) => actions.guess(a['id'] as String, i)
                                    : null,
                              ),
                          ],
                        ),
                      if (a['answerText'] is String)
                        Text(a['answerText'] as String),
                      for (final line in a['storyLines'] as List? ?? [])
                        Text('${line['author']} · ${line['text']}'),
                      if (storyTurn || canGuess)
                        TextField(
                          controller: text,
                          onChanged: (_) => setState(() {}),
                          maxLength: storyTurn ? 300 : 120,
                          decoration: InputDecoration(
                            labelText: storyTurn
                                ? c.l.storyLine
                                : c.l.yourGuess,
                            suffixIcon: IconButton(
                              tooltip: c.l.send,
                              icon: const Icon(Icons.send),
                              onPressed: !enabled || text.text.trim().isEmpty
                                  ? null
                                  : () async {
                                      final value = text.text.trim();
                                      final ok = storyTurn
                                          ? await actions.storyLine(value)
                                          : await actions.wordGuess(value);
                                      if (ok &&
                                          mounted &&
                                          text.text.trim() == value) {
                                        setState(text.clear);
                                      }
                                    },
                            ),
                          ),
                        ),
                      if ((type == 'HOT_SEAT' || type == 'FINISH_SENTENCE') &&
                          (room.canManage || turn))
                        TextButton(
                          onPressed: enabled
                              ? () => actions.nextTurn(a['id'] as String)
                              : null,
                          child: Text(c.l.nextTurn),
                        ),
                      if (type == 'WORD_CHALLENGE' &&
                          room.canManage &&
                          a['canRevealWordHint'] == true)
                        TextButton(
                          onPressed: enabled
                              ? () => actions.hint(a['id'] as String)
                              : null,
                          child: Text(c.l.wordHint),
                        ),
                      if (wordChain != null &&
                          room.canManage &&
                          (wordChain['remainingCount'] as int) > 0)
                        Wrap(
                          spacing: 8,
                          children: [
                            if (hasAnswer)
                              TextButton(
                                onPressed: enabled
                                    ? () => actions.advanceWordChain(
                                        a['id'] as String,
                                      )
                                    : null,
                                child: Text(c.l.nextWordInChain),
                              ),
                            TextButton(
                              onPressed: enabled
                                  ? () => stopWordChain(
                                      c,
                                      actions,
                                      a['id'] as String,
                                    )
                                  : null,
                              child: Text(c.l.stopWordChain),
                            ),
                          ],
                        ),
                      if (type != 'QUIZ_ROUND' &&
                          (type == 'TWO_TRUTHS' || type == 'WORD_CHALLENGE') &&
                          !hasAnswer &&
                          (room.canManage || a['authorId'] == me))
                        TextButton(
                          onPressed: enabled
                              ? () => actions.reveal(a['id'] as String)
                              : null,
                          child: Text(c.l.revealAnswer),
                        ),
                      if (room.canManage)
                        TextButton(
                          onPressed: enabled ? actions.clearActivity : null,
                          child: Text(c.l.endActivity),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        if (showControls && poll?['status'] == 'OPEN' && room.canManage)
          TextButton(
            onPressed: enabled
                ? () => actions.closePoll(poll!['id'] as String)
                : null,
            child: Text(c.l.closePoll),
          ),
        if (modes.isNotEmpty)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: FilledButton.tonalIcon(
              icon: const Icon(Icons.interests_outlined),
              label: Text(c.l.startActivity),
              onPressed: enabled
                  ? () => showModalBottomSheet<void>(
                      context: c,
                      isScrollControlled: true,
                      useSafeArea: true,
                      builder: (_) => ActivityEditor(
                        voice,
                        modes,
                        roomTopic: room.room.topic,
                      ),
                    )
                  : null,
            ),
          ),
      ],
    );
  }
}
