import 'package:sadafm_mobile/design_system/primary_action.dart';
import 'package:flag/flag.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/features/engagements/models/quiz_flag.dart';
import 'package:sadafm_mobile/features/engagements/models/activity_topics.dart';
import 'package:sadafm_mobile/features/engagements/models/activity_input_mode.dart';
import 'package:sadafm_mobile/features/engagements/presentation/widgets/activity_composer_context.dart';
import 'package:sadafm_mobile/features/engagements/models/activity_story.dart';
import 'package:sadafm_mobile/features/engagements/presentation/widgets/activity_story_completion.dart';
import 'package:sadafm_mobile/features/engagements/presentation/widgets/activity_result_summary.dart';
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
    this.inlineAnswer = false,
    this.inlineWord = false,
    this.inlineQuick = false,
    this.inlineResult = false,
    this.alternate,
    this.onComposeActivity,
    this.composingActivity = false,
    super.key,
  });
  final LiveVoice voice;
  final JoinedRoom room;
  final String me;
  final VoidCallback? onOpenFocus;
  final bool inlineAnswer, inlineWord, inlineQuick, inlineResult;
  final Widget? alternate;
  final VoidCallback? onComposeActivity;
  final bool composingActivity;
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
              active['status'] != 'COMPLETED' &&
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
          ? await actions.storyLine(
              value,
              activityId: active['id'] as String,
              expectedTurn: active['turn'] is int
                  ? active['turn'] as int
                  : null,
            )
          : await actions.wordGuess(value, activityId: active['id'] as String);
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
    final deadline = hasAnswer && type == 'QUIZ_ROUND'
        ? (a?['quizReviewEndsAt'])
        : (a?['endsAt']);
    final startedAt = a?['startedAt'];
    Widget? countdown({bool compact = true}) =>
        (!hasAnswer || type == 'QUIZ_ROUND') && deadline is int && deadline > 0
        ? ActivityCountdown(
            endsAt: deadline,
            startedAt: startedAt is int ? startedAt : null,
            now: () => voice.serverNowMillis,
            compact: compact,
          )
        : null;
    final twist = storyTwistStarter(room.room.language);
    final storyCompleted =
        type == 'FINISH_SENTENCE' && a?['status'] == 'COMPLETED';
    final storyTurn =
        type == 'FINISH_SENTENCE' &&
        !storyCompleted &&
        turn &&
        room.role != 'LISTENER' &&
        a?['storyLineSubmitted'] != true;
    final ownGuesses =
        (a?['wordGuesses'] is List ? a!['wordGuesses'] as List : const [])
            .whereType<Map>()
            .where((guess) => guess['userId'] == me);
    final solved = ownGuesses.any((guess) => guess['result'] == 'solved');
    final lastGuess = ownGuesses.lastOrNull;
    final canGuess =
        type == 'WORD_CHALLENGE' &&
        a?['authorId'] != me &&
        !hasAnswer &&
        !solved;
    final wordGame = type == 'WORD_CHALLENGE';
    final wordOutcome =
        ownGuesses.where((guess) => guess['result'] == 'solved').lastOrNull ??
        lastGuess;
    final wordHint =
        wordGame &&
        !hasAnswer &&
        room.canManage &&
        a?['canRevealWordHint'] == true;
    final wordReveal =
        wordGame && !hasAnswer && (room.canManage || a?['authorId'] == me);
    final wordNext =
        wordGame &&
        hasAnswer &&
        room.canManage &&
        wordChain != null &&
        (wordChain['remainingCount'] as int) > 0;
    Widget wordActions() => WordClueHostActions(
      showHint: wordHint,
      showReveal: wordReveal,
      showNext: wordNext,
      onHint: enabled && wordHint
          ? () => actions.hint(a!['id'] as String)
          : null,
      onReveal: enabled && wordReveal
          ? () => actions.reveal(a!['id'] as String)
          : null,
      onNext: enabled && wordNext
          ? () => actions.advanceWordChain(a!['id'] as String)
          : null,
    );
    Widget wordFeedback() => WordClueFeedback(
      solved: solved,
      rank: wordOutcome?['rank'] is int ? wordOutcome!['rank'] as int : null,
      points: wordOutcome?['points'] is int
          ? wordOutcome!['points'] as int
          : null,
    );
    final inputMode = ActivityInputMode.forRoom(room, me);
    final directCompose = inputMode != null && widget.onComposeActivity != null;
    final storySummary = a?['storySummary'];
    final lineCount = storySummary is Map ? storySummary['lineCount'] : null;
    final targetBeats = storySummary is Map
        ? storySummary['targetBeats']
        : null;
    final activityForeground = c.colors.onSurface;
    final revealedOption = a?['answerIndex'] ?? a?['oddIndex'];
    final myOutcome =
        (a?['outcomes'] is List ? a!['outcomes'] as List : const [])
            .whereType<Map>()
            .where((entry) => entry['userId'] == me)
            .firstOrNull;
    final roundSummary = a?['roundSummary'];
    final resultPoints = hasAnswer ? (myOutcome?['points']) : null;
    final isTruthsAuthor = type == 'TWO_TRUTHS' && a?['authorId'] == me;
    final resultCorrect = isTruthsAuthor
        ? null
        : hasAnswer && myOutcome?['correct'] is bool
        ? myOutcome!['correct'] as bool
        : revealedOption is int && selectedOption is int
        ? revealedOption == selectedOption
        : null;
    final resultVotes = roundSummary is Map ? roundSummary['totalVotes'] : null;
    final resultCorrectVotes = roundSummary is Map
        ? roundSummary['correctCount']
        : null;
    final followUps =
        (a?['followUps'] is List ? a!['followUps'] as List : const [])
            .whereType<String>()
            .where((value) => value.trim().isNotEmpty)
            .take(4)
            .toList();
    final vocabHint = a?['vocabHint'];
    final activityTitle =
        RoomActivity.values
            .where((v) => v.code == type)
            .firstOrNull
            ?.label(c) ??
        c.l.roomActivity;
    final stripDetail = storyCompleted
        ? c.l.activityResultsReady
        : wordGame && solved
        ? c.l.activityWordSolved
        : wordGame &&
              !hasAnswer &&
              lastGuess != null &&
              !widget.composingActivity
        ? c.l.activityWordTryAgain
        : hasAnswer
        ? (revealedOption is int && selectedOption is int
              ? (revealedOption == selectedOption
                    ? c.l.correctAnswer
                    : c.l.incorrectAnswer)
              : c.l.activityResultsReady)
        : turn
        ? c.l.activityYourTurn
        : selectedOption is int &&
              options != null &&
              selectedOption >= 0 &&
              selectedOption < options.length
        ? c.l.activityAnswerSubmitted
        : quizProgress ??
              (wordChain == null
                  ? null
                  : c.l.wordClueRound(
                      wordChain['currentNumber'] as int,
                      wordChain['totalCount'] as int,
                    ));
    if (widget.onOpenFocus case final open?) {
      if (a == null) return const SizedBox.shrink();
      final quickNext =
          widget.inlineQuick &&
          (room.canManage || turn) &&
          (type == 'HOT_SEAT' ||
              (type == 'FINISH_SENTENCE' &&
                  !storyCompleted &&
                  a['storyLineSubmitted'] == true));
      final quickReveal =
          widget.inlineQuick &&
          type == 'TWO_TRUTHS' &&
          !hasAnswer &&
          (room.canManage || a['authorId'] == me);
      final explanation = type == 'TWO_TRUTHS'
          ? a['oddExplanation']
          : a['explanation'];
      final showExplanation =
          widget.inlineResult &&
          hasAnswer &&
          explanation is String &&
          explanation.trim().isNotEmpty;
      final contained =
          (widget.inlineWord && wordGame) ||
          (widget.inlineAnswer && options != null && !hasAnswer) ||
          quickNext ||
          quickReveal ||
          showExplanation;
      return RoomActivityRail(
        code: type is String ? type : null,
        alternate: widget.alternate,
        peek: RoomActivityPeek(
          key: const ValueKey('room-activity-strip'),
          contained: contained,
          code: type is String ? type : null,
          title: activityTitle,
          status: widget.inlineWord && solved ? null : stripDetail,
          detailLines: 2,
          detail:
              hasAnswer &&
                  revealedOption is int &&
                  options != null &&
                  revealedOption >= 0 &&
                  revealedOption < options.length
              ? options[revealedOption] as String
              : a['answerText'] is String
              ? a['answerText'] as String
              : type == 'WORD_CHALLENGE' && a['wordMask'] is String
              ? (widget.inlineWord || widget.composingActivity
                    ? (a['prompt'] as String?)
                    : '${a['wordMask']} · ${a['prompt'] ?? ''}')
              : wordChain == null
              ? activitySummary
              : categoryLabel,
          countdown:
              widget.composingActivity &&
                  (MediaQuery.viewInsetsOf(c).bottom > 0 ||
                      MediaQuery.sizeOf(c).height < 700)
              ? null
              : countdown(),
          onStandings:
              room.standings
                  .forMode(RoomStandingMode.forActivity(type))
                  .isNotEmpty
              ? () => showRoomStandings(
                  c,
                  voice,
                  me,
                  mode: RoomStandingMode.forActivity(type),
                )
              : null,
          onPrimaryAction: directCompose && enabled && !widget.composingActivity
              ? widget.onComposeActivity
              : null,
          primaryActionLabel:
              directCompose && !widget.composingActivity && !wordGame
              ? inputMode.hint(c)
              : null,
          onOpen: open,
        ),
        inlineContent: widget.inlineWord && wordGame
            ? Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (!hasAnswer && a['wordMask'] is String)
                    WordClueBoard(
                      mask: a['wordMask'] as String,
                      language: room.room.language,
                      compact: true,
                      embedded: true,
                      onGuess:
                          directCompose && enabled && !widget.composingActivity
                          ? widget.onComposeActivity
                          : null,
                    ),
                  if (solved && wordOutcome != null) wordFeedback(),
                  if (wordHint || wordReveal || wordNext) wordActions(),
                ],
              )
            : contained
            ? Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: Space.xs,
                children: [
                  if (widget.inlineAnswer && options != null && !hasAnswer)
                    InlineRoomChoices(
                      key: const ValueKey('room-inline-game'),
                      poll: false,
                      options: options.cast<String>(),
                      selectedIndex: selectedOption is int
                          ? selectedOption
                          : null,
                      pendingIndex: _pendingGuess?.$2,
                      enabled:
                          enabled &&
                          _pendingGuess == null &&
                          !missingFlag &&
                          (type != 'TWO_TRUTHS' || a['authorId'] != me),
                      onVote: (index) => _guess(room, a['id'] as String, index),
                    ),
                  if (showExplanation)
                    Text(
                      explanation,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: c.text.bodyMedium?.copyWith(
                        color: activityAccent(type as String?)
                            .colors(c.colors)
                            .onContainer,
                      ),
                    ),
                  if (quickNext)
                    FilledButton.tonalIcon(
                      key: const ValueKey('activity-quick-next-turn'),
                      onPressed: enabled
                          ? () => actions.nextTurn(
                              a['id'] as String,
                              expectedTurn: a['turn'] is int
                                  ? a['turn'] as int
                                  : null,
                            )
                          : null,
                      icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                      label: Text(c.l.nextTurn),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(48, 48),
                        backgroundColor: c.colors.surface,
                        foregroundColor: c.colors.primary,
                      ),
                    ),
                  if (quickReveal)
                    OutlinedButton.icon(
                      key: const ValueKey('activity-quick-reveal'),
                      onPressed: enabled
                          ? () => actions.reveal(a['id'] as String)
                          : null,
                      icon: const Icon(Icons.visibility_outlined, size: 18),
                      label: Text(c.l.revealAnswer),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(48, 48),
                      ),
                    ),
                ],
              )
            : null,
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
                        ?countdown(compact: false),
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
                          WordClueBoard(
                            mask: a['wordMask'] as String,
                            language: room.room.language,
                          ),
                        if (type == 'HOT_SEAT' &&
                            (followUps.isNotEmpty || vocabHint is String))
                          ExpansionTile(
                            tilePadding: EdgeInsets.zero,
                            childrenPadding: const EdgeInsets.only(
                              bottom: Space.sm,
                            ),
                            title: Text(c.l.activityConversationHelp),
                            children: [
                              for (final prompt in followUps)
                                ListTile(
                                  contentPadding: EdgeInsets.zero,
                                  title: Text(prompt),
                                ),
                              if (vocabHint is String &&
                                  vocabHint.trim().isNotEmpty)
                                ListTile(
                                  contentPadding: EdgeInsets.zero,
                                  leading: const Icon(Icons.translate),
                                  title: Text(vocabHint),
                                ),
                            ],
                          ),
                        if (hasAnswer && revealedOption is int)
                          ActivityResultSummary(
                            correct: resultCorrect,
                            bluffWin:
                                isTruthsAuthor && myOutcome?['bluffWin'] is bool
                                ? myOutcome!['bluffWin'] as bool
                                : null,
                            points: resultPoints is int ? resultPoints : null,
                            totalVotes: resultVotes is int ? resultVotes : null,
                            correctCount: resultCorrectVotes is int
                                ? resultCorrectVotes
                                : null,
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
                                      groupShape: InlineRoomChoices.shapeFor(
                                        i,
                                        options.length,
                                      ),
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
                        if ((hasAnswer
                                ? (type == 'TWO_TRUTHS'
                                      ? a['oddExplanation']
                                      : a['explanation'])
                                : null)
                            case final String explanation)
                          if (explanation.trim().isNotEmpty) Text(explanation),
                        if (wordGame &&
                            wordOutcome != null &&
                            (solved || !hasAnswer))
                          wordFeedback(),
                        if (type == 'FINISH_SENTENCE' &&
                            lineCount is int &&
                            targetBeats is int &&
                            targetBeats > 0 &&
                            lineCount >= 0)
                          ActivityRoundProgress(
                            current: lineCount.clamp(0, targetBeats),
                            total: targetBeats,
                            label: c.l.activityStoryProgress(
                              lineCount,
                              targetBeats,
                            ),
                            code: 'FINISH_SENTENCE',
                          ),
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
                        if (type == 'FINISH_SENTENCE')
                          ActivityStoryCompletion(
                            voice: voice,
                            story: ActivityStory(a),
                            me: me,
                          ),
                        if ((storyTurn || canGuess) &&
                            widget.onComposeActivity != null)
                          if (!widget.composingActivity)
                            SadaPrimaryAction(
                              label: inputMode!.hint(c),
                              compact: true,
                              onPressed: enabled
                                  ? widget.onComposeActivity
                                  : null,
                            )
                          else
                            SadaStatusCue(
                              icon: Icons.edit_outlined,
                              label: c.l.activityComposerActive,
                              color: c.colors.primary,
                            ),
                        if ((storyTurn || canGuess) &&
                            widget.onComposeActivity == null) ...[
                          if (storyTurn &&
                              twist != null &&
                              text.text.trim().isEmpty)
                            Align(
                              alignment: AlignmentDirectional.centerStart,
                              child: ActionChip(
                                avatar: const Icon(
                                  Icons.auto_stories_outlined,
                                  size: 18,
                                ),
                                label: Text(twist.trim()),
                                onPressed: enabled
                                    ? () {
                                        setState(() {
                                          text.value = TextEditingValue(
                                            text: twist,
                                            selection: TextSelection.collapsed(
                                              offset: twist.length,
                                            ),
                                          );
                                          _saveDraft(twist);
                                        });
                                      }
                                    : null,
                                materialTapTargetSize:
                                    MaterialTapTargetSize.padded,
                              ),
                            ),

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
                        if ((type == 'HOT_SEAT' ||
                                (type == 'FINISH_SENTENCE' &&
                                    !storyCompleted)) &&
                            (room.canManage || turn))
                          SadaPrimaryAction(
                            label: c.l.nextTurn,
                            compact: true,
                            onPressed: enabled
                                ? () => actions.nextTurn(
                                    a['id'] as String,
                                    expectedTurn: a['turn'] is int
                                        ? a['turn'] as int
                                        : null,
                                  )
                                : null,
                          ),
                        if (room.canManage &&
                            (type == 'HOT_SEAT' ||
                                (type == 'FINISH_SENTENCE' &&
                                    !storyCompleted)) &&
                            a['turn'] is int &&
                            room.speakers.length > 1)
                          Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: TextButton.icon(
                              icon: const Icon(Icons.person_add_alt_1_outlined),
                              label: Text(c.l.activityChooseSpeaker),
                              onPressed: enabled
                                  ? () async {
                                      final chosen = await showRoomSessionSheet<String>(
                                        context: c,
                                        voice: voice,
                                        adaptiveSheet: true,
                                        builder: (context) => ListenableBuilder(
                                          listenable: voice,
                                          builder: (context, _) {
                                            final current = voice.joined;
                                            final eligible =
                                                current?.canManage == true &&
                                                voice.connected &&
                                                voice.fresh &&
                                                !voice.busy &&
                                                current?.activity?['id'] ==
                                                    a['id'] &&
                                                current?.activity?['turn'] ==
                                                    a['turn'];
                                            return SafeArea(
                                              top: false,
                                              child: ListView(
                                                shrinkWrap: true,
                                                controller:
                                                    roomSheetScrollController(
                                                      context,
                                                    ),
                                                children: [
                                                  SectionHeading(
                                                    context
                                                        .l
                                                        .activityChooseSpeaker,
                                                  ),
                                                  for (final speaker
                                                      in (eligible
                                                              ? current!
                                                                    .speakers
                                                              : const <
                                                                  RoomSpeaker
                                                                >[])
                                                          .where(
                                                            (speaker) =>
                                                                speaker.id !=
                                                                current
                                                                    ?.activityTurnUserId,
                                                          ))
                                                    ListTile(
                                                      title: Text(
                                                        speaker.name ??
                                                            context
                                                                .l
                                                                .participant,
                                                      ),
                                                      onTap: () =>
                                                          Navigator.pop(
                                                            context,
                                                            speaker.id,
                                                          ),
                                                    ),
                                                  if (!eligible)
                                                    Text(
                                                      context
                                                          .l
                                                          .activityStartUnavailable,
                                                    ),
                                                ],
                                              ),
                                            );
                                          },
                                        ),
                                      );
                                      if (chosen == null || !c.mounted) return;
                                      await actions.nextTurn(
                                        a['id'] as String,
                                        expectedTurn: a['turn'] as int,
                                        speakerUserId: chosen,
                                      );
                                    }
                                  : null,
                            ),
                          ),
                        if (room.isHost && voice.canPaceActivity)
                          SwitchListTile.adaptive(
                            contentPadding: EdgeInsets.zero,
                            title: Text(
                              type == 'HOT_SEAT'
                                  ? c.l.activityAutoAdvance
                                  : c.l.activityAutoReveal,
                            ),
                            subtitle: voice.activityPacingEnabled
                                ? Text(c.l.activityPacingForeground)
                                : null,
                            value: voice.activityPacingEnabled,
                            onChanged: enabled ? voice.setActivityPacing : null,
                          ),
                        if (wordHint || wordReveal || wordNext) wordActions(),
                        if (wordChain != null &&
                            room.canManage &&
                            (wordChain['remainingCount'] as int) > 0)
                          Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: TextButton(
                              onPressed: enabled
                                  ? () => stopWordChain(
                                      c,
                                      actions,
                                      a['id'] as String,
                                    )
                                  : null,
                              child: Text(c.l.stopWordChain),
                            ),
                          ),
                        if (type == 'TWO_TRUTHS' &&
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
                                    ? () async {
                                        final confirmed =
                                            await confirmRoomSessionAction(
                                              c,
                                              voice,
                                              c.l.endActivity,
                                              description:
                                                  c.l.activityEndConfirmation,
                                              action: c.l.endActivity,
                                              isDestructive: true,
                                            );
                                        if (confirmed && c.mounted) {
                                          await actions.clearActivity(
                                            a['id'] as String,
                                          );
                                        }
                                      }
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
