import 'package:sadafm_mobile/design_system/primary_action.dart';

import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/features/auth/presentation/providers/session_provider.dart';
import 'package:sadafm_mobile/features/engagements/data/quiz_rotation.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/request_feedback.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadafm_mobile/features/rooms/models/joined_room.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_session_sheet.dart';
import 'package:sadafm_mobile/features/engagements/presentation/providers/live_activity_actions.dart';
import 'package:sadafm_mobile/features/engagements/models/ready_quiz_pack.dart';
import 'package:sadafm_mobile/features/engagements/models/activity_topics.dart';
import 'package:sadafm_mobile/features/settings/presentation/providers/account_preferences.dart';
import 'package:sadafm_mobile/features/engagements/models/ready_game_pack.dart';
import 'package:sadafm_mobile/features/engagements/presentation/widgets/ready_game_picker.dart';
import 'package:sadafm_mobile/features/engagements/presentation/widgets/activity_appearance.dart';
import 'package:sadafm_mobile/features/engagements/presentation/widgets/ready_quiz_setup.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/live_voice_provider.dart';

typedef _QuizSetupChoice = ({
  String packId,
  QuizPackDifficulty difficulty,
  int count,
});
final _rememberedQuizSetups = Provider(
  (ref) => <(String, String), _QuizSetupChoice>{},
);
final _rememberedGamePacks = Provider(
  (ref) => <(String, String, RoomActivity), (String, String)>{},
);

enum RoomActivity {
  hotSeat('HOT_SEAT'),
  truths('TWO_TRUTHS'),
  story('FINISH_SENTENCE'),
  quiz('QUIZ_ROUND'),
  word('WORD_CHALLENGE'),
  poll('POLL');

  const RoomActivity(this.code);
  final String code;
  String label(BuildContext c) => switch (this) {
    hotSeat => c.l.hotSeat,
    truths => c.l.twoTruths,
    story => c.l.storyChain,
    quiz => c.l.quiz,
    word => c.l.wordClue,
    poll => c.l.poll,
  };
}

List<RoomActivity> availableRoomActivities(JoinedRoom room) => [
  if (room.canStartGame)
    ...RoomActivity.values.where((value) => value != RoomActivity.poll),
  if (room.canOpenPoll) RoomActivity.poll,
];

Future<void> showRoomActivityPicker(
  BuildContext context,
  LiveVoice voice,
  JoinedRoom room,
) async {
  final current = voice.joined;
  if (current == null ||
      voice.roomId != room.room.id ||
      current.room.id != room.room.id ||
      !voice.connected ||
      !voice.fresh ||
      voice.busy) {
    return;
  }
  final modes = availableRoomActivities(current);
  if (modes.isEmpty) return;
  await showRoomSessionSheet<void>(
    context: context,
    voice: voice,
    isScrollControlled: true,
    adaptiveSheet: true,
    builder: (_) => ActivityEditor(
      voice,
      modes,
      roomTopic: room.room.topic,
      roomTitle: room.room.title,
      roomLanguage: room.room.language,
      smartDefaults: true,
      studio: true,
    ),
  );
}

class ActivityEditor extends ConsumerStatefulWidget {
  const ActivityEditor(
    this.voice,
    this.modes, {
    this.roomTopic = '',
    this.roomTitle = '',
    this.roomLanguage = '',
    this.smartDefaults = false,
    this.studio = false,
    super.key,
  });
  final LiveVoice voice;
  final List<RoomActivity> modes;
  final String roomTopic, roomTitle, roomLanguage;
  final bool smartDefaults, studio;
  @override
  ConsumerState<ActivityEditor> createState() => _EditState();
}

class _EditState extends ConsumerState<ActivityEditor> {
  late RoomActivity mode = widget.smartDefaults
      ? widget.modes
                .where(
                  (item) =>
                      item.code ==
                      recommendedActivityCode(
                        widget.roomTopic,
                        speakers: widget.studio
                            ? widget.voice.joined?.speakers.length ?? 0
                            : 0,
                        listeners: widget.studio
                            ? widget.voice.joined?.audienceCount ?? 0
                            : 0,
                        hasRoomQuestion:
                            widget.roomTitle.trim().endsWith('?') ||
                            widget.roomTitle.trim().endsWith('؟'),
                        quizAvailable: ReadyQuizPack.forLanguage(
                          widget.roomLanguage,
                        ).isNotEmpty,
                      ),
                )
                .firstOrNull ??
            widget.modes.first
      : widget.modes.first;
  final Set<RoomActivity> _suggestionAttempted = {};
  final Set<RoomActivity> _edited = {};
  bool _customize = false;
  bool _hidePollResults = false;
  bool _anonymousPoll = true;
  final Map<RoomActivity, int?> _durations = {};
  int? get _duration => _durations[mode];
  bool get _timedMode => const [
    RoomActivity.poll,
    RoomActivity.quiz,
    RoomActivity.word,
    RoomActivity.hotSeat,
  ].contains(mode);

  bool get _quickReady {
    if (!widget.studio || _customize) return false;
    if (mode == RoomActivity.quiz) {
      return _activePack != null && _quizPreview.isNotEmpty;
    }
    final requiredCount = switch (mode) {
      RoomActivity.poll || RoomActivity.truths => 3,
      RoomActivity.word => 2,
      _ => 1,
    };
    return fields
            .take(requiredCount)
            .every((field) => field.text.trim().isNotEmpty) &&
        (mode != RoomActivity.truths || answer != null);
  }

  (String, String)? get _preferenceKey {
    if (!widget.smartDefaults ||
        !ref.read(sessionProvider.exists) ||
        !ref.read(accountPreferencesProvider.exists)) {
      return null;
    }
    final account = ref.read(sessionProvider).asData?.value;
    final enabled =
        ref
            .read(accountPreferencesProvider)
            .asData
            ?.value
            .engagement
            ?.personalizationEnabled ==
        true;
    return account == null || !enabled
        ? null
        : (account, ReadyGamePack.languageCode(widget.roomLanguage));
  }

  List<String> get _suggestedTopics => [
    if (widget.smartDefaults) ?roomActivityCategory(widget.roomTopic),
    ...ref.read(preferredActivityTopicsProvider),
  ];
  late final _quizPacks = ReadyQuizPack.forLanguage(widget.roomLanguage);
  List<ReadyQuizPack> get _orderedQuizPacks => prioritizeActivityTopics(
    _quizPacks,
    _suggestedTopics,
    (pack) => pack.preferenceCategory,
  );
  late ReadyQuizPack? _selectedPack = _orderedQuizPacks.firstOrNull;
  bool _customQuiz = false;
  int _quizLength = 5;
  bool _quizShuffled = false;
  QuizPackDifficulty _quizDifficulty = QuizPackDifficulty.all;
  late List<String> _quizPreview = _selectedPack?.questionIds ?? [];

  QuizRotation _rotation = const QuizRotation();
  String? _rotationKey;
  int _rotationGeneration = 0;
  bool _rotationLoading = false;

  @override
  void initState() {
    super.initState();
    _roomId = widget.voice.roomId;
    final key = _preferenceKey;
    final remembered = key == null
        ? null
        : ref.read(_rememberedQuizSetups)[key];
    if (remembered != null && widget.modes.contains(RoomActivity.quiz)) {
      final category = roomActivityCategory(widget.roomTopic);
      final matching =
          category != null &&
          _quizPacks.any((pack) => pack.preferenceCategory == category);
      _selectedPack =
          _quizPacks
              .where(
                (pack) =>
                    pack.id == remembered.packId &&
                    (!matching || pack.preferenceCategory == category),
              )
              .firstOrNull ??
          _selectedPack;
      _quizLength = remembered.count;
      _quizDifficulty = remembered.difficulty;
      _refreshQuizPreview();
    }
    if (widget.modes.contains(RoomActivity.quiz)) unawaited(_loadRotation());
    if (widget.smartDefaults) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(_prefillSuggestedMode(mode));
      });
    }
  }

  Future<void> _loadRotation() async {
    final pack = _selectedPack;
    // The authenticated router owns this provider. An isolated preview or
    // widget fixture must not create an authentication request.
    final account = ref.read(sessionProvider.exists)
        ? ref.read(sessionProvider).asData?.value
        : null;
    final generation = ++_rotationGeneration;
    _rotation = const QuizRotation();
    _rotationKey = null;
    if (pack == null || account == null) {
      _rotationLoading = false;
      return;
    }
    _rotationLoading = true;
    final key = QuizRotation.key(account, pack.id);
    final state = await QuizRotation.read(key, pack);
    if (!mounted || generation != _rotationGeneration) return;
    // Ignore a completed local read from an old authenticated account.
    if (ref.read(sessionProvider).asData?.value != account) {
      setState(() => _rotationLoading = false);
      return;
    }
    setState(() {
      _rotation = state;
      _rotationKey = key;
      _rotationLoading = false;
      _refreshQuizPreview();
    });
  }

  void _refreshQuizPreview({bool shuffle = false}) {
    _quizShuffled = shuffle;
    final pack = _selectedPack;
    _quizPreview = pack == null
        ? []
        : _rotation.preview(
            pack,
            _quizLength,
            _quizDifficulty,
            excluded: shuffle ? _quizPreview : const [],
          );
  }

  Future<void> _prefillSuggestedMode(RoomActivity expected) async {
    if (!widget.smartDefaults ||
        expected == RoomActivity.quiz ||
        !_suggestionAttempted.add(expected) ||
        mode != expected ||
        fields.any((field) => field.text.isNotEmpty) ||
        _edited.contains(expected)) {
      return;
    }
    final question = widget.roomTitle.trim();
    if (expected == RoomActivity.hotSeat &&
        (question.endsWith('?') || question.endsWith('؟')) &&
        question.characters.length <= 200) {
      setState(() => fields.first.text = question);
      return;
    }
    if (!ReadyGamePack.supportedLanguages.contains(
      ReadyGamePack.languageCode(widget.roomLanguage),
    )) {
      return;
    }
    try {
      final bundle = DefaultAssetBundle.of(context);
      final topics = _suggestedTopics;
      final key = _preferenceKey;
      final remembered = key == null
          ? null
          : ref.read(_rememberedGamePacks)[(key.$1, key.$2, expected)];
      final packs = prioritizeActivityTopics(
        await ReadyGamePack.load(
          bundle,
          mode: expected.code,
          language: widget.roomLanguage,
        ),
        topics,
        (pack) => pack.categoryId,
      );
      if (!mounted ||
          mode != expected ||
          busy ||
          !_eligible ||
          fields.any((field) => field.text.isNotEmpty) ||
          _edited.contains(expected)) {
        return;
      }
      final category = roomActivityCategory(widget.roomTopic);
      final matching =
          category != null &&
          packs.any(
            (pack) => pack.categoryId == category && pack.items.isNotEmpty,
          );
      final pack =
          packs
              .where(
                (pack) =>
                    pack.id == remembered?.$1 &&
                    pack.items.isNotEmpty &&
                    (!matching || pack.categoryId == category),
              )
              .firstOrNull ??
          packs.where((pack) => pack.items.isNotEmpty).firstOrNull;
      if (pack == null) return;
      final item =
          pack.items.where((item) => item.id != remembered?.$2).firstOrNull ??
          pack.items.first;
      setState(() {
        _gameSelection = (pack: pack, items: [item]);
        for (
          var index = 0;
          index < fields.length && index < item.fields.length;
          index++
        ) {
          fields[index].text = item.fields[index];
        }
        answer = item.oddIndex;
        _draftRevision++;
      });
    } catch (_) {
      // The editable form remains available if a local pack cannot load.
    }
  }

  Future<void> _browseQuizPacks() async {
    final pack = _selectedPack;
    if (busy || _rotationLoading || pack == null) return;
    final selected = await showRoomSessionSheet<ReadyQuizPack>(
      context: context,
      voice: widget.voice,
      isScrollControlled: true,
      adaptiveSheet: true,
      showDragHandle: true,
      builder: (_) => QuizPackPicker(packs: _orderedQuizPacks, selected: pack),
    );
    if (!mounted || selected == null || selected == pack) return;
    setState(() {
      _selectedPack = selected;
      _rotation = const QuizRotation();
      _refreshQuizPreview();
      unawaited(_loadRotation());
    });
  }

  ReadyQuizPack? get _activePack =>
      mode == RoomActivity.quiz && !_customQuiz ? _selectedPack : null;
  final _gameSelections = <RoomActivity, GamePackSelection>{};
  GamePackSelection? get _gameSelection => _gameSelections[mode];
  set _gameSelection(GamePackSelection? selection) {
    if (selection == null) {
      _gameSelections.remove(mode);
    } else {
      _gameSelections[mode] = selection;
    }
  }

  int _draftRevision = 0;

  bool get _hasGamePacks =>
      mode != RoomActivity.quiz &&
      ReadyGamePack.supportedLanguages.contains(
        ReadyGamePack.languageCode(widget.roomLanguage),
      );

  Future<void> _browseGamePacks() async {
    if (busy) return;
    final activeMode = mode;
    _edited.add(activeMode);
    final topics = _suggestedTopics;
    final packs =
        ReadyGamePack.load(
          DefaultAssetBundle.of(context),
          mode: activeMode.code,
          language: widget.roomLanguage,
        ).then(
          (items) => prioritizeActivityTopics(
            items,
            topics,
            (pack) => pack.categoryId,
          ),
        );
    final selected = await showRoomSessionSheet<GamePackSelection>(
      context: context,
      voice: widget.voice,
      isScrollControlled: true,
      adaptiveSheet: true,
      showDragHandle: true,
      builder: (_) => ReadyGamePicker(
        packs: packs,
        wordClues: activeMode == RoomActivity.word,
      ),
    );
    if (!mounted || selected == null || busy || activeMode != mode) return;
    final hasDraft =
        fields.any((field) => field.text.trim().isNotEmpty) ||
        (mode == RoomActivity.word &&
            queuedWordClues.any(
              (clue) =>
                  clue.prompt.text.trim().isNotEmpty ||
                  clue.answer.text.trim().isNotEmpty,
            ));
    if (hasDraft) {
      final replace = await confirmRoomSessionAction(
        context,
        widget.voice,
        selected.pack.title,
        description: context.l.replaceActivityDraft,
        action: context.l.useActivityPack,
      );
      if (!mounted || !replace || busy || activeMode != mode) return;
    }
    final first = selected.items.first;
    final oldClues = queuedWordClues.toList();
    setState(() {
      error = null;
      _gameSelection = selected;
      _draftRevision++;
      for (var index = 0; index < fields.length; index++) {
        fields[index].text = index < first.fields.length
            ? first.fields[index]
            : '';
      }
      answer = first.oddIndex;
      if (mode == RoomActivity.word) {
        wordChainEnabled = selected.items.length > 1;
        queuedWordClues
          ..clear()
          ..addAll([
            for (final item in selected.items.skip(1))
              _WordClueDraft()
                ..prompt.text = item.fields[0]
                ..answer.text = item.fields[1],
          ]);
      }
    });
    if (mode == RoomActivity.word) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        for (final clue in oldClues) {
          clue.dispose();
        }
      });
    }
  }

  Map<String, Object> _curatedFields(List<String> values) {
    final selection = _gameSelection;
    if (selection == null) return const {};
    final item = selection.items.first;
    if (item.fields.indexed.any((value) => values[value.$1] != value.$2)) {
      return const {};
    }
    return switch (mode) {
      RoomActivity.hotSeat => {
        'categoryLabel': selection.pack.category,
        'difficulty': item.difficulty.name,
        'packLabel': selection.pack.title,
        if (item.followUps.isNotEmpty) 'followUps': item.followUps,
        'vocabHint': ?item.vocabHint,
      },
      RoomActivity.truths => {
        if (answer == item.oddIndex && item.explanation != null)
          'oddExplanation': item.explanation!,
      },
      _ => const {},
    };
  }

  final _fields = <RoomActivity, List<TextEditingController>>{};
  List<TextEditingController> get fields => _fields.putIfAbsent(
    mode,
    () => List.generate(4, (_) => TextEditingController()),
  );
  final queuedWordClues = <_WordClueDraft>[];
  static const _quizQuestionLimit = 20;
  final _quizQuestions = [_QuizQuestionDraft()];
  final form = GlobalKey<FormState>();
  final _answers = <RoomActivity, int?>{};
  int? get answer => _answers[mode];
  set answer(int? value) => _answers[mode] = value;
  late final String? _roomId;

  bool get _eligible {
    final voice = widget.voice;
    final room = voice.joined;
    return _roomId != null &&
        voice.roomId == _roomId &&
        room?.room.id == _roomId &&
        room != null &&
        (mode == RoomActivity.poll ? room.canOpenPoll : room.canStartGame);
  }

  bool get _canStart =>
      _eligible &&
      widget.voice.connected &&
      widget.voice.fresh &&
      !widget.voice.busy &&
      !busy &&
      !(_activePack != null && _rotationLoading);

  Object? error;
  bool busy = false, wordChainEnabled = false;
  @override
  void dispose() {
    for (final group in _fields.values) {
      for (final field in group) {
        field.dispose();
      }
    }
    for (final clue in queuedWordClues) {
      clue.dispose();
    }
    for (final question in _quizQuestions) {
      question.dispose();
    }
    super.dispose();
  }

  Future<void> start() async {
    if (!_canStart) return;
    final invalid = form.currentState!.validateGranularly();
    if (invalid.isNotEmpty) {
      if (_quickReady) setState(() => _customize = true);
      // The fixed action can be pressed while an invalid field is off screen.
      final field = invalid.first;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (field.mounted) {
          Scrollable.ensureVisible(field.context, alignment: .15);
        }
      });
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    final actions = ref.read(liveActivityActionsProvider(widget.voice));
    final values = [for (final f in fields) f.text.trim()];
    final pack = _activePack;
    final rotationKey = _rotationKey;
    final rotation = _rotation;
    final difficulty = _quizDifficulty;
    final quizIds = List<String>.of(_quizPreview);
    final preferenceKey = _preferenceKey;
    final selectedMode = mode;
    final selectedGame = _gameSelection;
    final duration = _duration;
    final success = pack != null
        ? await actions.start({
            ...pack.selectionFields(quizIds),
            'durationSeconds': ?duration,
          })
        : mode == RoomActivity.poll
        ? await actions.openPoll(
            values[0],
            values[1],
            values[2],
            durationSeconds: duration,
            hideResultsUntilClose: _hidePollResults ? true : null,
            anonymous: _anonymousPoll ? null : false,
          )
        : await actions.start({
            'type': mode.code,
            'durationSeconds': ?duration,
            ..._curatedFields(values),
            ...switch (mode) {
              RoomActivity.truths => {
                'statements': values.take(3).toList(),
                'oddIndex': answer!,
              },
              RoomActivity.quiz => {
                ..._quizQuestions.first.toFields(),
                if (_quizQuestions.length > 1)
                  'quizChain': {
                    'categoryLabel': context.l.quiz,
                    'items': [
                      for (final question in _quizQuestions.skip(1))
                        question.toFields(),
                    ],
                  },
              },
              RoomActivity.word => {
                'prompt': values[0],
                'answerText': values[1],
                if (wordChainEnabled)
                  'wordChain': {
                    'categoryLabel':
                        _gameSelection?.pack.title ?? context.l.wordChain,
                    'items': [
                      for (final clue in queuedWordClues)
                        {
                          'prompt': clue.prompt.text.trim(),
                          'answerText': clue.answer.text.trim(),
                        },
                    ],
                  },
              },
              RoomActivity.story => {'stem': values[0]},
              _ => {'prompt': values[0]},
            },
          });
    if (success && pack != null && rotationKey != null) {
      await rotation.confirmed(pack, difficulty, quizIds).save(rotationKey);
    }
    if (!mounted) return;
    if (success) {
      if (preferenceKey != null && _preferenceKey == preferenceKey) {
        if (pack != null) {
          ref.read(_rememberedQuizSetups)[preferenceKey] = (
            packId: pack.id,
            difficulty: difficulty,
            count: _quizLength,
          );
        } else if (selectedGame != null) {
          ref.read(_rememberedGamePacks)[(
            preferenceKey.$1,
            preferenceKey.$2,
            selectedMode,
          )] = (
            selectedGame.pack.id,
            selectedGame.items.first.id,
          );
        }
      }
      Navigator.pop(context);
      return;
    }
    setState(() {
      error = widget.voice.error ?? StateError('Room changed');
      busy = false;
    });
  }

  String? _quickPrompt() {
    final authoredTitle = widget.roomTitle.trim();
    final topic =
        widget.smartDefaults &&
            (authoredTitle.endsWith('?') || authoredTitle.endsWith('؟'))
        ? authoredTitle
        : widget.roomTopic.trim();
    if (widget.smartDefaults && !topic.endsWith('?') && !topic.endsWith('؟')) {
      return null;
    }
    return widget.modes.contains(RoomActivity.hotSeat) &&
            topic.isNotEmpty &&
            topic.characters.length <= 200
        ? topic
        : null;
  }

  Future<void> _selectMode(RoomActivity next, {String? prompt}) async {
    if (busy) return;
    if (prompt != null) {
      final previous = _fields[next]?.first.text.trim();
      if (previous != null && previous.isNotEmpty && previous != prompt) {
        final replace = await confirmRoomSessionAction(
          context,
          widget.voice,
          context.l.activityUseRoomTopic,
          description: context.l.replaceActivityDraft,
          action: context.l.activityUseRoomTopic,
        );
        if (!replace || !mounted || busy) return;
      }
    }
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      mode = next;
      _customize = true;
      error = null;
      if (prompt != null) {
        _gameSelection = null;
        fields.first.text = prompt;
      }
    });
    if (prompt == null) unawaited(_prefillSuggestedMode(next));
  }

  @override
  Widget build(BuildContext c) {
    final quickPrompt = _quickPrompt();
    const orderedModes = [
      RoomActivity.hotSeat,
      RoomActivity.quiz,
      RoomActivity.word,
      RoomActivity.truths,
      RoomActivity.story,
      RoomActivity.poll,
    ];
    final choices = mode == RoomActivity.poll;
    final truths = mode == RoomActivity.truths;
    final readyQuiz = _activePack != null;
    final quickView = _quickReady;
    final labels = truths
        ? [for (var n = 1; n <= 3; n++) c.l.statementNumber(n)]
        : [
            switch (mode) {
              RoomActivity.story => c.l.storyOpening,
              RoomActivity.word => c.l.activityClue,
              RoomActivity.hotSeat || RoomActivity.poll => c.l.activityQuestion,
              _ => c.l.activityPrompt,
            },
            if (choices) ...[c.l.optionNumber(1), c.l.optionNumber(2)],
            if (mode == RoomActivity.word) c.l.secretWord,
          ];
    final content = <Widget>[
      Text(
        widget.studio ? c.l.activityStudio : c.l.activities,
        style: c.text.roomSheetTitle,
      ),
      const SizedBox(height: Space.md),
      if (quickView) ...[
        ActivityHeading(
          code: mode.code,
          title: mode.label(c),
          subtitle: c.l.activityRecommended,
        ),
        ActivityPromptCard(
          code: mode.code,
          prompt: readyQuiz ? _activePack!.title : fields.first.text,
        ),
        if (mode == RoomActivity.poll || mode == RoomActivity.truths)
          for (final field in fields.take(3).skip(1))
            Text(field.text, style: c.text.bodyMedium),
        if (readyQuiz)
          Text(
            c.l.quizPackQuestionCount(_quizPreview.length),
            style: c.text.bodySmall,
          ),
        TextButton.icon(
          onPressed: busy ? null : () => setState(() => _customize = true),
          icon: const Icon(Icons.tune),
          label: Text(c.l.activityCustomize),
        ),
      ],
      if (!quickView && quickPrompt != null && widget.modes.length > 1)
        ListTile(
          titleTextStyle: c.text.bodyMedium,
          subtitleTextStyle: c.text.bodySmall,
          contentPadding: EdgeInsets.zero,
          enabled: !busy,
          onTap: busy
              ? null
              : () => _selectMode(RoomActivity.hotSeat, prompt: quickPrompt),
          leading: const Icon(Icons.bolt_outlined),
          title: Text(c.l.activityUseRoomTopic),
          subtitle: Text(
            quickPrompt,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      if (widget.modes.length > 1) ...[
        Wrap(
          spacing: Space.sm,
          runSpacing: Space.xs,
          children: [
            for (final option in orderedModes.where(widget.modes.contains))
              ChoiceChip(
                avatar: mode == option
                    ? null
                    : Icon(activityIcon(option.code), size: 18),
                label: Text(option.label(c)),
                selected: mode == option,
                materialTapTargetSize: MaterialTapTargetSize.padded,
                visualDensity: VisualDensity.standard,
                onSelected: busy
                    ? null
                    : (selected) {
                        if (selected) _selectMode(option);
                      },
              ),
          ],
        ),
      ] else ...[
        Text(mode.label(c), style: c.text.roomSectionTitle),
        if (quickPrompt != null)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton(
              onPressed: busy
                  ? null
                  : () => _selectMode(mode, prompt: quickPrompt),
              child: Text(c.l.activityUseRoomTopic),
            ),
          ),
      ],
      const SizedBox(height: Space.sm),
      ExcludeFocus(
        excluding: quickView,
        child: Offstage(
          offstage: quickView,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(activityRule(c, mode.code), style: c.text.bodySmall),
              const SizedBox(height: Space.sm),
              if (_hasGamePacks)
                ListTile(
                  titleTextStyle: c.text.bodyMedium,
                  subtitleTextStyle: c.text.bodySmall,
                  contentPadding: EdgeInsets.zero,
                  leading: SadaAccentIcon(
                    icon: Icons.style_outlined,
                    accent: activityAccent(mode.code),
                    extent: Space.xxxl,
                  ),
                  title: Text(c.l.browseActivityPacks),
                  subtitle: _gameSelection == null
                      ? null
                      : Text(_gameSelection!.pack.title),
                  trailing: const Icon(Icons.keyboard_arrow_down),
                  onTap: busy ? null : _browseGamePacks,
                ),
              if (mode == RoomActivity.quiz && _quizPacks.isNotEmpty) ...[
                Wrap(
                  spacing: Space.sm,
                  children: [
                    ChoiceChip(
                      label: Text(c.l.readyQuizPacks),
                      materialTapTargetSize: MaterialTapTargetSize.padded,
                      visualDensity: VisualDensity.standard,
                      selected: !_customQuiz,
                      onSelected: busy
                          ? null
                          : (_) => setState(() => _customQuiz = false),
                    ),
                    ChoiceChip(
                      label: Text(c.l.writeQuiz),
                      materialTapTargetSize: MaterialTapTargetSize.padded,
                      visualDensity: VisualDensity.standard,
                      selected: _customQuiz,
                      onSelected: busy
                          ? null
                          : (_) => setState(() => _customQuiz = true),
                    ),
                  ],
                ),
                const SizedBox(height: Space.sm),
              ],
              if (readyQuiz)
                ReadyQuizSetup(
                  pack: _activePack!,
                  count: _quizLength,
                  difficulty: _quizDifficulty,
                  shuffled: _quizShuffled,
                  onBrowse: _browseQuizPacks,
                  onCount: (count) => setState(() {
                    if (count == _quizLength) return;
                    _quizLength = count;
                    _refreshQuizPreview();
                  }),
                  onDifficulty: (difficulty) => setState(() {
                    if (difficulty == _quizDifficulty) return;
                    _quizDifficulty = difficulty;
                    _refreshQuizPreview();
                  }),
                  onShuffle: () =>
                      setState(() => _refreshQuizPreview(shuffle: true)),
                  busy: busy || _rotationLoading,
                ),
              if (readyQuiz && _rotationLoading)
                const LinearProgressIndicator(),
              if (mode == RoomActivity.quiz && !readyQuiz) ...[
                for (var i = 0; i < _quizQuestions.length; i++)
                  _quizQuestionFields(c, _quizQuestions[i], i),
                if (_quizQuestions.length < _quizQuestionLimit)
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: TextButton.icon(
                      onPressed: busy
                          ? null
                          : () {
                              if (_quizQuestions.length < _quizQuestionLimit) {
                                setState(
                                  () =>
                                      _quizQuestions.add(_QuizQuestionDraft()),
                                );
                              }
                            },
                      icon: const Icon(Icons.add),
                      label: Text(c.l.quizAddQuestion),
                    ),
                  ),
              ],
              for (
                var i = 0;
                mode != RoomActivity.quiz && i < labels.length;
                i++
              )
                TextFormField(
                  key: ValueKey((mode, i)),
                  style: c.text.bodyMedium,
                  controller: fields[i],
                  onChanged: (_) => _edited.add(mode),
                  minLines: 1,
                  maxLines: mode == RoomActivity.word && i == 1 ? 2 : 3,
                  enabled: !busy,
                  maxLength: truths
                      ? 140
                      : mode == RoomActivity.poll
                      ? (i == 0 ? 140 : 60)
                      : mode == RoomActivity.story
                      ? 160
                      : i == 0
                      ? 200
                      : mode == RoomActivity.word
                      ? 120
                      : 160,
                  decoration: InputDecoration(labelText: labels[i]),
                  validator: (v) =>
                      (v ?? '').trim().isEmpty ? c.l.requiredField : null,
                ),
              if (mode == RoomActivity.word) ...[
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  value: wordChainEnabled,
                  onChanged: busy
                      ? null
                      : (enabled) => setState(() {
                          _edited.add(mode);
                          wordChainEnabled = enabled;
                          if (enabled && queuedWordClues.isEmpty) {
                            queuedWordClues.add(_WordClueDraft());
                          }
                        }),
                  title: Text(c.l.addMoreWordClues),
                ),
                if (wordChainEnabled) ...[
                  for (var i = 0; i < queuedWordClues.length; i++)
                    _queuedClueFields(c, queuedWordClues[i], i),
                  if (queuedWordClues.length < 9)
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: TextButton.icon(
                        onPressed: busy
                            ? null
                            : () => setState(
                                () => queuedWordClues.add(_WordClueDraft()),
                              ),
                        icon: const Icon(Icons.add),
                        label: Text(c.l.addAnotherClue),
                      ),
                    ),
                ],
              ],
              if (widget.studio && mode == RoomActivity.poll) ...[
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  title: Text(c.l.activityAnonymousVoting),
                  subtitle: !_anonymousPoll
                      ? Text(c.l.activityNamedVoteNotice)
                      : null,
                  value: _anonymousPoll,
                  onChanged: busy
                      ? null
                      : (value) => setState(() => _anonymousPoll = value),
                ),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  value: _hidePollResults,
                  title: Text(c.l.activityHideResults),
                  onChanged: busy
                      ? null
                      : (value) => setState(() => _hidePollResults = value),
                ),
              ],
              if (widget.studio && _timedMode)
                DropdownButtonFormField<int>(
                  key: ValueKey(('duration', mode)),
                  initialValue: _duration ?? 0,
                  decoration: InputDecoration(labelText: c.l.activityTimer),
                  items: [
                    DropdownMenuItem(
                      value: 0,
                      child: Text(
                        mode == RoomActivity.poll ||
                                mode == RoomActivity.hotSeat
                            ? c.l.activityNoTimer
                            : c.l.activityDefaultTimer,
                      ),
                    ),
                    for (final seconds in [15, 30, 60, 120, 180, 300])
                      DropdownMenuItem(
                        value: seconds,
                        child: Text(c.l.activityDurationSeconds(seconds)),
                      ),
                  ],
                  onChanged: busy
                      ? null
                      : (value) => setState(
                          () => _durations[mode] = value == 0 ? null : value,
                        ),
                ),
              if (truths)
                _answerField(
                  c,
                  key: ValueKey((mode, _draftRevision)),
                  selected: answer,
                  label: c.l.oddStatement,
                  choices: [
                    for (var i = 1; i <= 3; i++) c.l.statementNumber(i),
                  ],
                  onChanged: (value) => answer = value,
                ),
            ],
          ),
        ),
      ),
    ];
    final footer = ListenableBuilder(
      listenable: widget.voice,
      builder: (context, _) {
        final voice = widget.voice;
        final status = busy
            ? null
            : !_eligible
            ? c.l.activityStartUnavailable
            : !voice.connected || !voice.fresh
            ? c.l.reconnecting
            : null;
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: Space.xs,
          children: [
            if (status != null)
              Semantics(
                liveRegion: true,
                child: Text(status, style: c.text.bodySmall),
              ),
            if (error != null) Text(requestMessage(c, error!)),
            SadaPrimaryAction(
              label: quickView ? c.l.activityQuickStart : c.l.startActivity,
              busy: busy,
              onPressed: _canStart ? start : null,
            ),
          ],
        );
      },
    );
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(c).bottom),
      child: SafeArea(
        top: false,
        child: Form(
          key: form,
          child: LayoutBuilder(
            builder: (context, bounds) {
              // Extremely short keyboard/landscape windows keep every control
              // in a single scroll instead of squeezing the form out.
              final docked =
                  bounds.maxHeight.isFinite &&
                  bounds.maxHeight >=
                      200 + MediaQuery.textScalerOf(context).scale(24);
              final scroll = SingleChildScrollView(
                controller: roomSheetScrollController(context),
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.all(Space.lg),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ...content,
                    if (!docked) ...[const SizedBox(height: Space.sm), footer],
                  ],
                ),
              );
              if (!docked) return scroll;
              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Flexible(child: scroll),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      Space.lg,
                      0,
                      Space.lg,
                      Space.sm,
                    ),
                    child: footer,
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _quizQuestionFields(
    BuildContext c,
    _QuizQuestionDraft question,
    int index,
  ) => Padding(
    key: ObjectKey(question),
    padding: const EdgeInsets.only(bottom: Space.sm),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_quizQuestions.length > 1)
          Row(
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    c.l.quizQuestionNumber(index + 1),
                    style: c.text.roomSectionTitle,
                  ),
                ),
              ),
              IconButton(
                tooltip: c.l.quizRemoveQuestion(index + 1),
                onPressed: busy
                    ? null
                    : () {
                        if (_quizQuestions.length <= 1 ||
                            !_quizQuestions.contains(question)) {
                          return;
                        }
                        setState(() => _quizQuestions.remove(question));
                        WidgetsBinding.instance.addPostFrameCallback(
                          (_) => question.dispose(),
                        );
                      },
                icon: const Icon(Icons.close),
              ),
            ],
          ),
        TextFormField(
          style: c.text.bodyMedium,
          controller: question.prompt,
          enabled: !busy,
          maxLength: 200,
          decoration: InputDecoration(labelText: c.l.activityPrompt),
          validator: (value) =>
              (value ?? '').trim().isEmpty ? c.l.requiredField : null,
        ),
        for (var i = 0; i < question.options.length; i++)
          TextFormField(
            style: c.text.bodyMedium,
            controller: question.options[i],
            enabled: !busy,
            maxLength: 160,
            decoration: InputDecoration(labelText: c.l.optionNumber(i + 1)),
            validator: (value) {
              final option = (value ?? '').trim().toLowerCase();
              if (option.isEmpty) return c.l.requiredField;
              if (i > 0 &&
                  option == question.options.first.text.trim().toLowerCase()) {
                return c.l.quizDifferentOptions;
              }
              return null;
            },
          ),
        _answerField(
          c,
          selected: question.answer,
          label: c.l.correctAnswer,
          choices: [
            for (var i = 1; i <= question.options.length; i++)
              c.l.optionNumber(i),
          ],
          onChanged: (value) => question.answer = value,
        ),
      ],
    ),
  );

  Widget _answerField(
    BuildContext c, {
    Key? key,
    required int? selected,
    required String label,
    required List<String> choices,
    required ValueChanged<int?> onChanged,
  }) => DropdownButtonFormField<int>(
    key: key,
    initialValue: selected,
    isExpanded: true,
    decoration: InputDecoration(labelText: label),
    items: [
      for (var i = 0; i < choices.length; i++)
        DropdownMenuItem(value: i, child: Text(choices[i])),
    ],
    onChanged: busy ? null : onChanged,
    validator: (value) => value == null ? c.l.chooseOption : null,
  );

  Widget _queuedClueFields(BuildContext c, _WordClueDraft clue, int index) =>
      KeyedSubtree(
        key: ObjectKey(clue),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    c.l.wordChainClue(index + 2),
                    style: c.text.roomSectionTitle,
                  ),
                ),
                if (queuedWordClues.length > 1)
                  IconButton(
                    tooltip: c.l.remove,
                    onPressed: busy
                        ? null
                        : () => setState(() {
                            queuedWordClues.removeAt(index).dispose();
                          }),
                    icon: const Icon(Icons.close),
                  ),
              ],
            ),
            TextFormField(
              style: c.text.bodyMedium,
              controller: clue.prompt,
              enabled: !busy,
              maxLength: 200,
              decoration: InputDecoration(labelText: c.l.wordChainPrompt),
              validator: (value) =>
                  (value ?? '').trim().isEmpty ? c.l.requiredField : null,
            ),
            TextFormField(
              style: c.text.bodyMedium,
              controller: clue.answer,
              enabled: !busy,
              maxLength: 120,
              decoration: InputDecoration(
                labelText: c.l.wordChainAnswer(index + 2),
              ),
              validator: (value) =>
                  (value ?? '').trim().isEmpty ? c.l.requiredField : null,
            ),
          ],
        ),
      );
}

class _WordClueDraft {
  final prompt = TextEditingController();
  final answer = TextEditingController();

  void dispose() {
    prompt.dispose();
    answer.dispose();
  }
}

class _QuizQuestionDraft {
  final prompt = TextEditingController();
  final options = List.generate(2, (_) => TextEditingController());
  int? answer;

  Map<String, Object> toFields() => {
    'prompt': prompt.text.trim(),
    'options': [for (final option in options) option.text.trim()],
    'answerIndex': answer!,
  };

  void dispose() {
    prompt.dispose();
    for (final option in options) {
      option.dispose();
    }
  }
}
