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
  bool _sendingText = false;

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

  Future<void> _submitText(JoinedRoom expected, bool story) async {
    final voice = widget.voice;
    final current = voice.joined;
    final active = current?.activity;
    final draftKey = expected.activityDraftKey;
    final value = text.text.trim();
    if (_sendingText ||
        value.isEmpty ||
        draftKey == null ||
        current == null ||
        active == null ||
        current.activityDraftKey != draftKey ||
        !voice.connected ||
        !voice.fresh ||
        voice.busy) {
      return;
    }
    final allowed = story
        ? active['type'] == 'FINISH_SENTENCE' &&
              current.activityTurnUserId == widget.me &&
              current.role != 'LISTENER' &&
              active['storyLineSubmitted'] != true &&
              value.characters.length <= 300
        : active['type'] == 'WORD_CHALLENGE' &&
              active['authorId'] != widget.me &&
              active['answerText'] == null &&
              value.characters.length <= 120;
    if (!allowed) return;
    setState(() => _sendingText = true);
    try {
      final actions = ref.read(liveActivityActionsProvider(voice));
      final ok = story
          ? await actions.storyLine(value)
          : await actions.wordGuess(value);
      if (ok &&
          mounted &&
          widget.room.activityDraftKey == draftKey &&
          text.text.trim() == value) {
        text.clear();
        voice.clearActivityDraft();
        FocusManager.instance.primaryFocus?.unfocus();
      }
    } finally {
      if (mounted) setState(() => _sendingText = false);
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
    final rawChain = a?['wordChain'];
    final wordChain =
        rawChain is Map<String, dynamic> &&
            rawChain['currentNumber'] is int &&
            rawChain['totalCount'] is int &&
            rawChain['remainingCount'] is int &&
            (rawChain['currentNumber'] as int) >= 1 &&
            (rawChain['totalCount'] as int) >=
                (rawChain['currentNumber'] as int) &&
            (rawChain['remainingCount'] as int) >= 0
        ? rawChain
        : null;
    final categoryLabel = wordChain?['categoryLabel'] as String?;
    final chainProgress = wordChain == null
        ? null
        : c.l.wordChainProgress(
            wordChain['currentNumber'] as int,
            wordChain['totalCount'] as int,
            wordChain['remainingCount'] as int,
          );
    final turnName = room.speakers
        .where((speaker) => speaker.id == room.activityTurnUserId)
        .firstOrNull
        ?.name;
    final turnLabel = turn
        ? c.l.activityYourTurn
        : turnName == null
        ? null
        : c.l.activityTurnOf(turnName);
    final String? activitySummary;
    if (wordChain == null) {
      activitySummary = a?['prompt'] as String?;
    } else {
      activitySummary = categoryLabel == null || categoryLabel.isEmpty
          ? chainProgress
          : '$categoryLabel · $chainProgress';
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
    final activityForeground = c.colors.onSurface;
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
        detail: wordChain == null ? activitySummary : categoryLabel,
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
          Card.filled(
            semanticContainer: false,
            margin: EdgeInsets.zero,
            color: c.colors.surfaceContainerLow,
            shape: SadaShapes.large,
            key: const ValueKey('room-expanded-activity'),
            child: Padding(
              padding: const EdgeInsets.all(Space.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ActivityHeading(
                    code: type is String ? type : null,
                    title: activityTitle,
                  ),
                  const SizedBox(height: Space.sm),
                  DefaultTextStyle.merge(
                    style: c.text.bodyMedium!.copyWith(
                      color: activityForeground,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: Space.sm,
                      children: [
                        if (turnLabel != null)
                          Semantics(
                            liveRegion: true,
                            child: SadaStatusCue(
                              icon: Icons.record_voice_over_outlined,
                              label: turnLabel,
                              color: turn
                                  ? c.colors.primary
                                  : c.colors.onSurfaceVariant,
                            ),
                          ),
                        if (quizProgress != null)
                          ActivityRoundProgress(
                            current: currentRound as int,
                            total: totalRounds as int,
                            label: quizProgress,
                            code: 'QUIZ_ROUND',
                          ),
                        if (a['prompt'] is String)
                          ActivityPromptCard(
                            code: type is String ? type : null,
                            prompt: a['prompt'] as String,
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
                        if (!hasAnswer && a['wordMask'] is String)
                          Text(
                            a['wordMask'] as String,
                            style: c.text.roomTitle?.copyWith(
                              color: activityForeground,
                            ),
                          ),
                        if (wordChain != null && activitySummary != null)
                          ActivityRoundProgress(
                            current: wordChain['currentNumber'] as int,
                            total: wordChain['totalCount'] as int,
                            label: activitySummary,
                            code: 'WORD_CHALLENGE',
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
                            padding: EdgeInsets.zero,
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
                          ActivityRevealedAnswer(
                            text: a['answerText'] as String,
                            correct: true,
                            chosenWrong: false,
                          ),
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
                          Padding(
                            padding: const EdgeInsetsDirectional.only(
                              start: Space.xs,
                            ),
                            child: Text.rich(
                              TextSpan(
                                children: [
                                  TextSpan(
                                    text: '${line['author']} · ',
                                    style: c.text.bodyMediumEmphasized,
                                  ),
                                  TextSpan(text: '${line['text']}'),
                                ],
                              ),
                            ),
                          ),
                        if (storyTurn || canGuess) ...[
                          TextField(
                            key: const ValueKey('live-activity-draft'),
                            style: c.text.bodyMedium,
                            controller: text,
                            onChanged: (value) =>
                                setState(() => _saveDraft(value)),
                            maxLength: storyTurn ? 300 : 120,
                            minLines: 1,
                            maxLines: storyTurn ? 3 : 1,
                            textInputAction: storyTurn
                                ? TextInputAction.newline
                                : TextInputAction.send,
                            onSubmitted: storyTurn
                                ? null
                                : (_) => _submitText(room, false),
                            decoration: InputDecoration(
                              labelText: storyTurn
                                  ? c.l.storyLine
                                  : c.l.yourGuess,
                            ),
                          ),
                          SadaPrimaryAction(
                            label: c.l.send,
                            busy: _sendingText,
                            compact: true,
                            onPressed: enabled && text.text.trim().isNotEmpty
                                ? () => _submitText(room, storyTurn)
                                : null,
                          ),
                        ],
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
