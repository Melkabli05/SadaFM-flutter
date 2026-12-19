import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/request_feedback.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadafm_mobile/features/rooms/models/joined_room.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_session_sheet.dart';
import 'package:sadafm_mobile/features/engagements/presentation/providers/live_activity_actions.dart';
import 'package:sadafm_mobile/features/engagements/models/ready_quiz_pack.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/live_voice_provider.dart';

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
  if (room.activity == null && room.canManage)
    ...RoomActivity.values.where((value) => value != RoomActivity.poll)
  else if (room.activity == null && room.role == 'SPEAKER')
    RoomActivity.truths,
  if (room.canManage && room.poll?['status'] != 'OPEN') RoomActivity.poll,
];

Future<void> showRoomActivityPicker(
  BuildContext context,
  LiveVoice voice,
  JoinedRoom room,
) async {
  final modes = availableRoomActivities(room);
  if (modes.isEmpty || !voice.fresh || voice.busy) return;
  await showRoomSessionSheet<void>(
    context: context,
    voice: voice,
    isScrollControlled: true,
    builder: (_) => ActivityEditor(
      voice,
      modes,
      roomTopic: room.room.topic,
      roomLanguage: room.room.language,
    ),
  );
}

class ActivityEditor extends ConsumerStatefulWidget {
  const ActivityEditor(
    this.voice,
    this.modes, {
    this.roomTopic = '',
    this.roomLanguage = '',
    super.key,
  });
  final LiveVoice voice;
  final List<RoomActivity> modes;
  final String roomTopic, roomLanguage;
  @override
  ConsumerState<ActivityEditor> createState() => _EditState();
}

class _EditState extends ConsumerState<ActivityEditor> {
  late RoomActivity mode = widget.modes.first;
  late final _quizPacks = ReadyQuizPack.forLanguage(widget.roomLanguage);
  late ReadyQuizPack? _selectedPack = _quizPacks.firstOrNull;
  bool _customQuiz = false;
  ReadyQuizPack? get _activePack =>
      mode == RoomActivity.quiz && !_customQuiz ? _selectedPack : null;
  final fields = List.generate(4, (_) => TextEditingController());
  final queuedWordClues = <_WordClueDraft>[];
  static const _quizQuestionLimit = 20;
  final _quizQuestions = [_QuizQuestionDraft()];
  final form = GlobalKey<FormState>();
  int? answer;
  Object? error;
  bool busy = false, wordChainEnabled = false;
  @override
  void dispose() {
    for (final f in fields) {
      f.dispose();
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
    if (busy || !form.currentState!.validate()) return;
    setState(() {
      busy = true;
      error = null;
    });
    final actions = ref.read(liveActivityActionsProvider(widget.voice));
    final values = [for (final f in fields) f.text.trim()];
    final pack = _activePack;
    final success = pack != null
        ? await actions.start(pack.startFields)
        : mode == RoomActivity.poll
        ? await actions.openPoll(values[0], values[1], values[2])
        : await actions.start({
            'type': mode.code,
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
                    'categoryLabel': context.l.wordChain,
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
    if (!mounted) return;
    if (success) {
      Navigator.pop(context);
      return;
    }
    setState(() {
      error = widget.voice.error ?? StateError('Room changed');
      busy = false;
    });
  }

  String? _quickPrompt() {
    final topic = widget.roomTopic.trim();
    return widget.modes.contains(RoomActivity.hotSeat) &&
            topic.isNotEmpty &&
            topic.characters.length <= 200
        ? topic
        : null;
  }

  void _selectMode(RoomActivity next, {String? prompt}) {
    setState(() {
      if (next != mode) {
        mode = next;
        answer = null;
        error = null;
        for (final field in fields) {
          field.clear();
        }
      }
      if (prompt != null) fields.first.text = prompt;
    });
  }

  @override
  Widget build(BuildContext c) {
    final quickPrompt = _quickPrompt();
    final groups = [
      (c.l.activityConnect, [RoomActivity.hotSeat, RoomActivity.truths]),
      (c.l.activityPractise, [RoomActivity.quiz, RoomActivity.word]),
      (c.l.activityCreate, [RoomActivity.story]),
      (c.l.activityDecide, [RoomActivity.poll]),
    ];
    final choices = mode == RoomActivity.poll;
    final truths = mode == RoomActivity.truths;
    final readyQuiz = _activePack != null;
    final labels = truths
        ? [for (var n = 1; n <= 3; n++) c.l.statementNumber(n)]
        : [
            mode == RoomActivity.story ? c.l.storyOpening : c.l.activityPrompt,
            if (choices) ...[c.l.optionNumber(1), c.l.optionNumber(2)],
            if (mode == RoomActivity.word) c.l.secretWord,
          ];
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(c).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(c.l.activities, style: c.text.headlineSmall),
              const SizedBox(height: 12),
              if (quickPrompt != null && widget.modes.length > 1)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  enabled: !busy,
                  onTap: busy
                      ? null
                      : () => _selectMode(
                          RoomActivity.hotSeat,
                          prompt: quickPrompt,
                        ),
                  leading: const Icon(Icons.bolt_outlined),
                  title: Text(c.l.activityUseRoomTopic),
                  subtitle: Text(
                    quickPrompt,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              if (widget.modes.length > 1) ...[
                for (final (label, options) in groups)
                  if (options.any(widget.modes.contains)) ...[
                    Text(label, style: c.text.labelMedium),
                    Wrap(
                      spacing: Space.sm,
                      runSpacing: Space.xs,
                      children: [
                        for (final option in options.where(
                          widget.modes.contains,
                        ))
                          ChoiceChip(
                            label: Text(option.label(c)),
                            selected: mode == option,
                            materialTapTargetSize: MaterialTapTargetSize.padded,
                            onSelected: busy
                                ? null
                                : (selected) {
                                    if (selected) _selectMode(option);
                                  },
                          ),
                      ],
                    ),
                    const SizedBox(height: Space.sm),
                  ],
              ] else ...[
                Text(mode.label(c), style: c.text.titleMedium),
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
              if (mode == RoomActivity.quiz && _quizPacks.isNotEmpty) ...[
                Wrap(
                  spacing: Space.sm,
                  children: [
                    ChoiceChip(
                      label: Text(c.l.readyQuizPacks),
                      selected: !_customQuiz,
                      onSelected: busy
                          ? null
                          : (_) => setState(() => _customQuiz = false),
                    ),
                    ChoiceChip(
                      label: Text(c.l.writeQuiz),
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
                DropdownButtonFormField<ReadyQuizPack>(
                  initialValue: _selectedPack,
                  isExpanded: true,
                  decoration: InputDecoration(labelText: c.l.quizPack),
                  items: [
                    for (final pack in _quizPacks)
                      DropdownMenuItem(
                        value: pack,
                        child: Text(
                          pack.title,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: busy
                      ? null
                      : (pack) => setState(() => _selectedPack = pack),
                ),
              if (readyQuiz) ...[
                const SizedBox(height: Space.sm),
                Text(
                  c.l.quizPackQuestionCount(_activePack!.questionIds.length),
                ),
              ],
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
                  controller: fields[i],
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
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: wordChainEnabled,
                  onChanged: busy
                      ? null
                      : (enabled) => setState(() {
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
              if (truths)
                _answerField(
                  c,
                  key: ValueKey(mode),
                  selected: answer,
                  label: c.l.oddStatement,
                  choices: [
                    for (var i = 1; i <= 3; i++) c.l.statementNumber(i),
                  ],
                  onChanged: (value) => answer = value,
                ),
              if (error != null) Text(requestMessage(c, error!)),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: busy ? null : start,
                child: Text(c.l.startActivity),
              ),
            ],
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
                    style: c.text.titleMedium,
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
          controller: question.prompt,
          enabled: !busy,
          maxLength: 200,
          decoration: InputDecoration(labelText: c.l.activityPrompt),
          validator: (value) =>
              (value ?? '').trim().isEmpty ? c.l.requiredField : null,
        ),
        for (var i = 0; i < question.options.length; i++)
          TextFormField(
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
                    style: c.text.titleMedium,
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
              controller: clue.prompt,
              enabled: !busy,
              maxLength: 200,
              decoration: InputDecoration(labelText: c.l.wordChainPrompt),
              validator: (value) =>
                  (value ?? '').trim().isEmpty ? c.l.requiredField : null,
            ),
            TextFormField(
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
