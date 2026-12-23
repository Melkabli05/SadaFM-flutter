import 'package:sadafm_mobile/design_system/primary_action.dart';
import 'package:flag/flag.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/features/engagements/models/quiz_flag.dart';
import 'package:sadafm_mobile/features/engagements/presentation/widgets/activity_editor.dart';
import 'package:sadafm_mobile/features/engagements/presentation/widgets/activity_appearance.dart';
import 'package:sadafm_mobile/features/engagements/presentation/widgets/activity_answer_option.dart';
import 'package:sadafm_mobile/features/engagements/presentation/providers/live_activity_actions.dart';
import 'package:sadafm_mobile/features/profile/presentation/widgets/notebook_save_word_button.dart';
import 'package:sadafm_mobile/features/rooms/models/joined_room.dart';
import 'package:sadafm_mobile/features/rooms/models/room_standings.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_standings_sheet.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_session_sheet.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/live_voice_provider.dart';

class LiveActivityPanel extends ConsumerStatefulWidget {
  const LiveActivityPanel(
    this.voice,
    this.room,
    this.me, {
    this.onOpenFocus,
    super.key,
  });
  final LiveVoice voice;
  final JoinedRoom room;
  final String me;
  final VoidCallback? onOpenFocus;
  @override
  ConsumerState<LiveActivityPanel> createState() => _PanelState();
}

class _PanelState extends ConsumerState<LiveActivityPanel> {
  late final text = TextEditingController(text: _restoredDraft());
  bool _endedWhileFocused = false;
  bool _quizEndedWhileFocused = false;
  (String, int)? _pendingGuess;

  Future<void> _guess(
    JoinedRoom expectedRoom,
    String activityId,
    int choice,
  ) async {
    final voice = widget.voice;
    if (_pendingGuess != null ||
        voice.joined?.activityDraftKey != expectedRoom.activityDraftKey ||
        voice.joined?.activity?['quizChain']?['currentNumber'] !=
            expectedRoom.activity?['quizChain']?['currentNumber']) {
      return;
    }
    setState(() => _pendingGuess = (activityId, choice));
    try {
      await ref
          .read(liveActivityActionsProvider(voice))
          .guess(activityId, choice);
    } finally {
      if (mounted) setState(() => _pendingGuess = null);
    }
  }

  String _restoredDraft() {
    final voice = widget.voice;
    final key = widget.room.activityDraftKey;
    return key != null && voice.activityDraftKey == key
        ? voice.activityDraft
        : '';
  }

  void _saveDraft(String value) {
    final key = widget.room.activityDraftKey;
    if (key == null) return;
    widget.voice.activityDraftKey = key;
    widget.voice.activityDraft = value;
  }

  @override
  void didUpdateWidget(LiveActivityPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.room.activity != null &&
        widget.room.activity == null &&
        oldWidget.onOpenFocus == null) {
      _endedWhileFocused = true;
      _quizEndedWhileFocused = oldWidget.room.activity?['type'] == 'QUIZ_ROUND';
    } else if (widget.room.activity != null || widget.onOpenFocus != null) {
      _endedWhileFocused = false;
      _quizEndedWhileFocused = false;
    }
    if (oldWidget.room.activityDraftKey != widget.room.activityDraftKey) {
      widget.voice.clearActivityDraft();
      text.clear();
    }
  }

  @override
  void dispose() {
    text.dispose();
    super.dispose();
  }

  Future<void> stopWordChain(
    BuildContext context,
    LiveActivityActions actions,
    String activityId,
  ) async {
    final confirm = await confirmRoomSessionAction(
      context,
      widget.voice,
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
    final actions = ref.read(liveActivityActionsProvider(voice));
    final a = room.activity;
    final enabled = voice.connected && voice.fresh && !voice.busy;
    final type = a?['type'], turn = room.activityTurnUserId == me;
    final selectedOption = room.snapshot['engagement']?['myGuess'];
    final flagAsset = type == 'QUIZ_ROUND' && a != null
        ? a['flagAssetId']
        : null;
    final flagCountry = quizFlagCountry(flagAsset);
    final missingFlag = flagAsset != null && flagCountry == null;
    final quizChain = type == 'QUIZ_ROUND' && a != null ? a['quizChain'] : null;
    final currentRound = quizChain is Map ? quizChain['currentNumber'] : null;
    final totalRounds = quizChain is Map ? quizChain['totalCount'] : null;
    final quizProgress =
        currentRound is int &&
            totalRounds is int &&
            currentRound >= 1 &&
            totalRounds >= currentRound
        ? c.l.quizRoundProgress(currentRound, totalRounds)
        : null;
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
    final activityTone = activityAccent(type is String ? type : null)
        .colors(c.colors);
    final activityBackground = activityTone.container;
    final activityForeground = activityTone.onContainer;
    final revealedOption = a?['answerIndex'] ?? a?['oddIndex'];
    final activityTitle =
        RoomActivity.values
            .where((v) => v.code == type)
            .firstOrNull
            ?.label(c) ??
        c.l.roomActivity;
    final stripDetail = hasAnswer
        ? c.l.activityResultsReady
        : turn
        ? c.l.activityYourTurn
        : selectedOption is int &&
              options != null &&
              selectedOption >= 0 &&
              selectedOption < options.length
        ? c.l.activityAnswerSubmitted
        : quizProgress ?? chainProgress;
    if (widget.onOpenFocus case final open?) {
      if (a == null) return const SizedBox.shrink();
      return RoomActivityPeek(
        key: const ValueKey('room-activity-strip'),
        code: type is String ? type : null,
        title: activityTitle,
        status: stripDetail,
        detail: wordChain == null ? activitySummary : categoryLabel as String?,
        onOpen: open,
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (a == null && _endedWhileFocused) ...[
          Semantics(liveRegion: true, child: Text(c.l.activityEndedNotice)),
          if (_quizEndedWhileFocused &&
              room.standings.forMode(RoomStandingMode.quiz).isNotEmpty)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                icon: const Icon(Icons.leaderboard_outlined),
                label: Text(c.l.roomStandings),
                onPressed: () =>
                    showRoomStandings(c, voice, me, quizResults: true),
              ),
            ),
        ],
        if (a != null)
          Material(
            color: activityBackground,
            shape: SadaShapes.expressiveSurface,
            key: const ValueKey('room-expanded-activity'),
            child: Padding(
              padding: const EdgeInsets.all(Space.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    activityTitle,
                    style: c.text.roomSectionTitle?.copyWith(
                      color: activityForeground,
                    ),
                  ),
                  const SizedBox(height: Space.xs),
                  DefaultTextStyle.merge(
                    style: c.text.bodyMedium!.copyWith(
                      color: activityForeground,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (quizProgress != null)
                          Padding(
                            padding: const EdgeInsets.only(bottom: Space.xs),
                            child: Text(
                              quizProgress,
                              style: c.text.labelMedium,
                            ),
                          ),
                        if (a['prompt'] is String)
                          Text(
                            a['prompt'] as String,
                            style: c.text.roomActivityPrompt?.copyWith(
                              color: activityForeground,
                            ),
                          ),
                        if (flagAsset != null)
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              vertical: Space.sm,
                            ),
                            child: flagCountry == null
                                ? Text(c.l.quizFlagUnavailable)
                                : _QuizFlagClue(flagCountry),
                          ),
                        if (a['wordMask'] is String)
                          Text(
                            a['wordMask'] as String,
                            style: c.text.roomTitle?.copyWith(
                              color: activityForeground,
                            ),
                          ),
                        if (wordChain != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Text(activitySummary!),
                          ),
                        if (!hasAnswer &&
                            selectedOption is int &&
                            options != null &&
                            selectedOption >= 0 &&
                            selectedOption < options.length)
                          Padding(
                            padding: const EdgeInsets.only(top: Space.xs),
                            child: Text(
                              c.l.activityAnswerSubmitted,
                              style: c.text.labelMedium?.copyWith(
                                color: activityForeground,
                              ),
                            ),
                          ),
                        if (options != null)
                          Padding(
                            padding: const EdgeInsets.only(top: Space.sm),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              spacing: Space.xs,
                              children: [
                                for (var i = 0; i < options.length; i++)
                                  if (revealedOption is int)
                                    ActivityRevealedAnswer(
                                      key: ValueKey('revealed-answer-$i'),
                                      text: options[i] as String,
                                      correct: revealedOption == i,
                                      chosenWrong:
                                          selectedOption == i &&
                                          revealedOption != i,
                                    )
                                  else
                                    ActivityAnswerOption(
                                      index: i,
                                      text: options[i] as String,
                                      selected: selectedOption == i,
                                      pending: _pendingGuess == (a['id'], i),
                                      onPressed:
                                          enabled &&
                                              _pendingGuess == null &&
                                              selectedOption != i &&
                                              !hasAnswer &&
                                              !missingFlag &&
                                              (type != 'TWO_TRUTHS' ||
                                                  a['authorId'] != me)
                                          ? () => _guess(
                                              room,
                                              a['id'] as String,
                                              i,
                                            )
                                          : null,
                                    ),
                              ],
                            ),
                          ),
                        if (a['answerText'] is String)
                          Text(a['answerText'] as String),
                        if (a['answerText'] case final String word
                            when type == 'WORD_CHALLENGE' &&
                                word.trim().isNotEmpty)
                          Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: NotebookSaveWordButton(
                              key: ValueKey((me, room.room.id, a['id'], word)),
                              word: word,
                              clue: a['prompt'] as String? ?? '',
                              languageCode: room.room.language,
                            ),
                          ),
                        if ((type == 'QUIZ_ROUND' && hasAnswer
                                ? a['explanation']
                                : null)
                            case final String explanation)
                          if (explanation.trim().isNotEmpty) Text(explanation),
                        for (final line in a['storyLines'] as List? ?? [])
                          Text('${line['author']} · ${line['text']}'),
                        if (storyTurn || canGuess)
                          TextField(
                            style: c.text.bodyMedium,
                            controller: text,
                            onChanged: (value) =>
                                setState(() => _saveDraft(value)),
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
                                        final draftKey = room.activityDraftKey;
                                        if (draftKey == null ||
                                            voice.joined?.activityDraftKey !=
                                                draftKey) {
                                          return;
                                        }
                                        final ok = storyTurn
                                            ? await actions.storyLine(value)
                                            : await actions.wordGuess(value);
                                        if (ok &&
                                            mounted &&
                                            widget.room.activityDraftKey ==
                                                draftKey &&
                                            text.text.trim() == value) {
                                          setState(() {
                                            text.clear();
                                            voice.clearActivityDraft();
                                          });
                                        }
                                      },
                              ),
                            ),
                          ),
                        if ((type == 'HOT_SEAT' || type == 'FINISH_SENTENCE') &&
                            (room.canManage || turn))
                          SadaPrimaryAction(
                            label: c.l.nextTurn,
                            compact: true,
                            onPressed: enabled
                                ? () => actions.nextTurn(a['id'] as String)
                                : null,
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
                                SadaPrimaryAction(
                                  label: c.l.nextWordInChain,
                                  compact: true,
                                  onPressed: enabled
                                      ? () => actions.advanceWordChain(
                                          a['id'] as String,
                                        )
                                      : null,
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
                            (type == 'TWO_TRUTHS' ||
                                type == 'WORD_CHALLENGE') &&
                            !hasAnswer &&
                            (room.canManage || a['authorId'] == me))
                          SadaPrimaryAction(
                            label: c.l.revealAnswer,
                            compact: true,
                            onPressed: enabled
                                ? () => actions.reveal(a['id'] as String)
                                : null,
                          ),
                        if (room.canManage)
                          Wrap(
                            spacing: Space.sm,
                            children: [
                              if (availableRoomActivities(room)
                                  .contains(RoomActivity.poll))
                                TextButton.icon(
                                  onPressed: enabled
                                      ? () => showRoomActivityPicker(
                                          c,
                                          voice,
                                          room,
                                        )
                                      : null,
                                  icon: const Icon(Icons.poll_outlined),
                                  label: Text(c.l.poll),
                                ),
                              TextButton(
                                onPressed: enabled
                                    ? () => actions.clearActivity(
                                        a['id'] as String,
                                      )
                                    : null,
                                child: Text(c.l.endActivity),
                              ),
                            ],
                          ),
                      ],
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

/// Preserve the challenge without exposing the country in accessibility text.
class _QuizFlagClue extends StatelessWidget {
  const _QuizFlagClue(this.country);

  final String country;

  @override
  Widget build(BuildContext context) {
    final labels = context.l;
    final description = quizFlagDescription(labels, country);
    return Semantics(
      image: true,
      label: description,
      child: ExcludeSemantics(
        child: Flag.fromString(
          country,
          width: 128,
          height: 96,
          borderRadius: Space.xs,
        ),
      ),
    );
  }
}
