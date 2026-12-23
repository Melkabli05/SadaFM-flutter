import 'package:flutter/services.dart';
import 'package:sadafm_mobile/design_system/primary_action.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/engagements/models/activity.dart';
import 'package:sadafm_mobile/features/engagements/models/demo_word_clue.dart';
import 'package:sadafm_mobile/features/engagements/models/activity_story.dart';
import 'package:sadafm_mobile/features/engagements/presentation/widgets/activity_story_completion.dart';
import 'package:sadafm_mobile/features/engagements/presentation/widgets/activity_appearance.dart';
import 'package:sadafm_mobile/features/engagements/presentation/widgets/activity_answer_option.dart';
import 'package:sadafm_mobile/features/engagements/presentation/widgets/activity_result_summary.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/room_session_provider.dart';
import 'package:sadafm_mobile/features/rooms/models/room_session.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_session_sheet.dart';

extension DemoActivityPrompt on DemoActivity {
  String prompt(BuildContext context, {int wordIndex = 0}) => switch (this) {
    DemoActivity.quiz => context.l.demoQuizPrompt,
    DemoActivity.wordClue => switch (wordIndex) {
      1 => context.l.demoWordPromptLibrary,
      2 => context.l.demoWordPromptUmbrella,
      _ => context.l.demoWordPrompt,
    },
    DemoActivity.hotSeat => context.l.demoHotSeatPrompt,
    DemoActivity.twoTruths => context.l.oddStatement,
    DemoActivity.storyChain => context.l.demoStoryPrompt,
    DemoActivity.poll => context.l.demoPollPrompt,
  };

  List<String> options(BuildContext context) => switch (this) {
    DemoActivity.quiz => const [
      'Break the ice',
      'Hit the road',
      'Under the weather',
    ],
    DemoActivity.twoTruths => [
      context.l.demoTruthOne,
      context.l.demoTruthTwo,
      context.l.demoTruthThree,
    ],
    DemoActivity.poll => [context.l.demoPollTravel, context.l.demoPollIdioms],
    _ => const [],
  };

  int? get correctChoice => switch (this) {
    DemoActivity.quiz => 0,
    DemoActivity.twoTruths => 2,
    _ => null,
  };
}

/// Fully local activity workspace. Selections/drafts live in RoomSession and
/// survive closing and reopening the native sheet without any API request.
Future<void> showDemoActivityWorkspace(
  BuildContext context,
  String roomId,
  DemoActivity activity,
) {
  final session = ProviderScope.containerOf(
    context,
    listen: false,
  ).read(roomSessionProvider);
  final shortActivity = session.activities.every(
    (activity) => activity.options(context).isNotEmpty,
  );
  // Use the native shorter sheet for compact games on tall phones.
  // Text entry still scrolls above keyboard insets; long stories, short
  // screens and enlarged system text retain the full-height native sheet.
  final height = MediaQuery.sizeOf(context).height;
  final normalText = !SadaLayout.stacksForLargeText(context);
  final shortEditor = session.activities.every(
    (value) => value != DemoActivity.storyChain,
  );
  final iosTopGap = normalText && shortActivity && height >= 760
      ? .35
      : normalText && shortEditor && height >= 840
      ? .25
      : null;
  return showPreviewRoomContentSheet<void>(
    context: context,
    roomId: roomId,
    available: (session) => session.activities.isNotEmpty,
    wideDialog: true,
    iosTopGap: iosTopGap,
    builder: (_) => DemoActivityWorkspace(roomId: roomId, activity: activity),
  );
}

class DemoActivityWorkspace extends ConsumerStatefulWidget {
  const DemoActivityWorkspace({
    required this.roomId,
    required this.activity,
    this.embedded = false,
    this.onCompose,
    this.onCollapse,
    this.onSelectionChanged,
    this.composing = false,
    super.key,
  });
  final String roomId;
  final DemoActivity activity;
  final bool embedded, composing;
  final ValueChanged<DemoActivity>? onCompose, onSelectionChanged;
  final VoidCallback? onCollapse;

  @override
  ConsumerState<DemoActivityWorkspace> createState() =>
      _DemoActivityWorkspaceState();
}

class _DemoActivityWorkspaceState extends ConsumerState<DemoActivityWorkspace> {
  late DemoActivity _selection = widget.activity;
  @override
  void didUpdateWidget(DemoActivityWorkspace oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.activity != widget.activity) _selection = widget.activity;
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(roomSessionProvider);
    if (session.room?.id != widget.roomId || session.activities.isEmpty) {
      return const SizedBox.shrink();
    }
    final activity = session.activities.contains(_selection)
        ? _selection
        : session.activities.first;
    final alternate = session.activities
        .where((candidate) => candidate != activity)
        .firstOrNull;
    final response = session.responseFor(activity);
    final controller = ref.read(roomSessionProvider.notifier);
    final options = activity.options(context);
    final choice = response.choice;
    final correct = activity.correctChoice;
    final isPoll = activity == DemoActivity.poll;
    ActivityStory previewStory(RoomSession state) => ActivityStory({
      'status': state.previewStoryCompleted ? 'COMPLETED' : 'ACTIVE',
      'authorId': 'demo-starter',
      'prompt': DemoActivity.storyChain.prompt(context),
      'storyLines': [
        if (state.responseFor(DemoActivity.storyChain).answer.isNotEmpty)
          {
            'userId': 'demo-viewer',
            'author': state.room!.viewer,
            'text': state.responseFor(DemoActivity.storyChain).answer,
          },
      ],
      'storyConsents': {
        if (state.previewStoryConsent case final consent?)
          'demo-viewer': consent.code,
      },
    });
    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.only(
          bottom: widget.embedded ? 0 : MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SingleChildScrollView(
          controller: widget.embedded
              ? null
              : roomSheetScrollController(context),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: widget.embedded
              ? const EdgeInsets.symmetric(vertical: Space.xs)
              : const EdgeInsets.fromLTRB(Space.md, 0, Space.md, Space.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            spacing: Space.sm,
            children: [
              if (widget.embedded)
                Row(
                  children: [
                    Expanded(
                      child: TextButton.icon(
                        key: const ValueKey('preview-return-to-conversation'),
                        onPressed: widget.onCollapse,
                        style: TextButton.styleFrom(
                          alignment: AlignmentDirectional.centerStart,
                        ),
                        icon: const Icon(Icons.close_fullscreen),
                        label: Text(context.l.roomFocusConversation),
                      ),
                    ),
                    if (alternate != null)
                      RoomActivitySwitch(
                        key: const ValueKey('demo-room-switch-activity'),
                        code: alternate.code,
                        label: alternate.label(context),
                        onPressed: () {
                          FocusManager.instance.primaryFocus?.unfocus();
                          setState(() => _selection = alternate);
                          widget.onSelectionChanged?.call(alternate);
                        },
                      ),
                  ],
                )
              else
                ActivityHeading(
                  code: activity.code,
                  title: activity.label(context),
                  subtitle: context.l.activityDemo,
                  trailing: alternate == null
                      ? null
                      : RoomActivitySwitch(
                          key: const ValueKey('demo-room-switch-activity'),
                          code: alternate.code,
                          label: alternate.label(context),
                          onPressed: () {
                            FocusManager.instance.primaryFocus?.unfocus();
                            setState(() => _selection = alternate);
                          },
                        ),
                ),
              ActivityPromptCard(
                code: activity.code,
                prompt: activity.prompt(
                  context,
                  wordIndex: session.previewWordIndex,
                ),
              ),
              if (activity == DemoActivity.wordClue) ...[
                ActivityRoundProgress(
                  current: session.previewWordIndex + 1,
                  total: DemoWordClue.words.length,
                  label: context.l.wordChainProgress(
                    session.previewWordIndex + 1,
                    DemoWordClue.words.length,
                    DemoWordClue.words.length - session.previewWordIndex - 1,
                  ),
                  code: activity.code,
                ),
                if (response.answer.isEmpty)
                  WordClueBoard(
                    mask: DemoWordClue.mask(
                      session.previewWordIndex,
                      session.previewWordHints,
                    ),
                    language: 'en',
                  ),
                if (session.previewWordMiss || session.previewWordSolved)
                  WordClueFeedback(solved: session.previewWordSolved),
                if (session.room?.owned == true)
                  WordClueHostActions(
                    showHint:
                        response.answer.isEmpty &&
                        session.previewWordHints <
                            DemoWordClue
                                    .words[session.previewWordIndex]
                                    .length -
                                1,
                    showReveal: response.answer.isEmpty,
                    showNext:
                        response.answer.isNotEmpty &&
                        session.previewWordIndex <
                            DemoWordClue.words.length - 1,
                    onHint: controller.previewWordHint,
                    onReveal: controller.revealPreviewWord,
                    onNext: controller.nextPreviewWord,
                  ),
              ],
              if (!isPoll && choice != null && correct != null)
                ActivityResultSummary(correct: choice == correct),
              if (isPoll)
                // Two choices and explicit local fixture counts, just like live poll controls.
                for (final (index, option) in options.indexed)
                  ActivityAnswerOption.poll(
                    optionKey: ValueKey('demo-poll-option-$index'),
                    groupShape: InlineRoomChoices.shapeFor(
                      index,
                      options.length,
                    ),
                    text: option,
                    selected: choice == index,
                    count: (index == 0 ? 6 : 4) + (choice == index ? 1 : 0),
                    total: 10 + (choice == null ? 0 : 1),
                    onPressed: choice == index
                        ? null
                        : () =>
                              controller.chooseActivityAnswer(activity, index),
                  )
              else if (options.isNotEmpty)
                for (final (index, option) in options.indexed)
                  if (choice == null)
                    ActivityAnswerOption(
                      index: index,
                      groupShape: InlineRoomChoices.shapeFor(
                        index,
                        options.length,
                      ),
                      text: option,
                      selected: false,
                      onPressed: () =>
                          controller.chooseActivityAnswer(activity, index),
                    )
                  else
                    ActivityRevealedAnswer(
                      text: option,
                      correct: correct == index,
                      chosenWrong: choice == index && correct != index,
                    )
              else if (response.answer.isEmpty && widget.onCompose != null) ...[
                if (!widget.composing)
                  SadaPrimaryAction(
                    label: activity == DemoActivity.wordClue
                        ? context.l.activitySubmitGuess
                        : activity == DemoActivity.storyChain
                        ? context.l.activitySubmitLine
                        : context.l.activityYourResponse,
                    compact: true,
                    onPressed: () => widget.onCompose!(activity),
                  )
                else
                  SadaStatusCue(
                    icon: Icons.edit_outlined,
                    label: context.l.activityComposerActive,
                    color: context.colors.primary,
                  ),
              ] else if (response.answer.isEmpty) ...[
                TextFormField(
                  style: context.text.bodyMedium,
                  key: ValueKey('demo-activity-draft-${activity.name}'),
                  initialValue: response.draft,
                  maxLength: activity == DemoActivity.wordClue
                      ? 120
                      : activity == DemoActivity.storyChain
                      ? 300
                      : 200,
                  minLines: 1,
                  maxLines: 3,
                  decoration: InputDecoration(
                    labelText: activity == DemoActivity.wordClue
                        ? context.l.yourGuess
                        : activity == DemoActivity.storyChain
                        ? context.l.storyLine
                        : context.l.activityYourResponse,
                  ),
                  onChanged: (value) =>
                      controller.saveActivityDraft(activity, value),
                ),
                SadaPrimaryAction(
                  label: context.l.send,
                  onPressed: response.draft.trim().isEmpty
                      ? null
                      : () {
                          controller.submitActivityAnswer(activity);
                          FocusManager.instance.primaryFocus?.unfocus();
                        },
                ),
              ] else ...[
                ActivityRevealedAnswer(
                  text: response.answer,
                  correct: activity == DemoActivity.wordClue,
                  chosenWrong: false,
                ),
                if (activity != DemoActivity.wordClue &&
                    !(activity == DemoActivity.storyChain &&
                        session.previewStoryCompleted))
                  Text(
                    context.l.activityAnswerSubmitted,
                    style: context.text.labelLarge,
                  ),
              ],
              if (activity == DemoActivity.storyChain &&
                  response.answer.isNotEmpty)
                if (session.previewStoryCompleted)
                  StoryShareCard(
                    story: previewStory(session),
                    me: 'demo-viewer',
                    enabled: true,
                    onConsent: controller.setPreviewStoryConsent,
                    onCopy: () async {
                      final current = ref.read(roomSessionProvider);
                      if (current.room?.id != widget.roomId ||
                          !current.activities.contains(
                            DemoActivity.storyChain,
                          ) ||
                          !current.previewStoryCompleted) {
                        return;
                      }
                      final content = previewStory(current).sharedText();
                      if (content.isEmpty) return;
                      await Clipboard.setData(ClipboardData(text: content));
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(context.l.activityStoryCopied),
                          ),
                        );
                      }
                    },
                  )
                else if (session.room!.owned)
                  SadaPrimaryAction(
                    label: context.l.activityFinishStory,
                    compact: true,
                    onPressed: controller.finishPreviewStory,
                  ),
              if (activity == DemoActivity.quiz && choice != null)
                Text(
                  context.l.demoQuizExplanation,
                  style: context.text.bodySmall,
                ),
              if (session.room!.owned)
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: TextButton.icon(
                    onPressed: () {
                      if (!widget.embedded) Navigator.pop(context);
                      controller.endPreview(activity);
                      widget.onCollapse?.call();
                    },
                    icon: const Icon(Icons.stop_circle_outlined),
                    label: Text(context.l.endPreview),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
