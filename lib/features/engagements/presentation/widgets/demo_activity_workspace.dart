import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/engagements/models/activity.dart';
import 'package:sadafm_mobile/features/engagements/presentation/widgets/activity_appearance.dart';
import 'package:sadafm_mobile/features/engagements/presentation/widgets/activity_answer_option.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/room_session_provider.dart';

extension DemoActivityPresentation on DemoActivity {
  String get code => switch (this) {
    DemoActivity.quiz => 'QUIZ_ROUND',
    DemoActivity.wordClue => 'WORD_CHALLENGE',
    DemoActivity.hotSeat => 'HOT_SEAT',
    DemoActivity.twoTruths => 'TWO_TRUTHS',
    DemoActivity.storyChain => 'FINISH_SENTENCE',
    DemoActivity.poll => 'POLL',
  };

  String label(BuildContext context) => switch (this) {
    DemoActivity.quiz => context.l.quiz,
    DemoActivity.wordClue => context.l.wordClue,
    DemoActivity.hotSeat => context.l.hotSeat,
    DemoActivity.twoTruths => context.l.twoTruths,
    DemoActivity.storyChain => context.l.storyChain,
    DemoActivity.poll => context.l.poll,
  };

  String prompt(BuildContext context) => switch (this) {
    DemoActivity.quiz => context.l.demoQuizPrompt,
    DemoActivity.wordClue => context.l.demoWordPrompt,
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
) => showModalBottomSheet<void>(
  context: context,
  useSafeArea: true,
  showDragHandle: true,
  isScrollControlled: true,
  shape: SadaShapes.sheet,
  sheetAnimationStyle: SadaMotion.controlSheet(context),
  builder: (_) => DemoActivityWorkspace(roomId: roomId, activity: activity),
);

class DemoActivityWorkspace extends ConsumerStatefulWidget {
  const DemoActivityWorkspace({
    required this.roomId,
    required this.activity,
    super.key,
  });
  final String roomId;
  final DemoActivity activity;

  @override
  ConsumerState<DemoActivityWorkspace> createState() =>
      _DemoActivityWorkspaceState();
}

class _DemoActivityWorkspaceState extends ConsumerState<DemoActivityWorkspace> {
  late DemoActivity _selection = widget.activity;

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
    final tone = activityAccent(activity.code).colors(context.colors);
    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(Space.md, 0, Space.md, Space.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            spacing: Space.sm,
            children: [
              Row(
                spacing: Space.sm,
                children: [
                  SadaAccentIcon(
                    icon: activityIcon(activity.code),
                    accent: activityAccent(activity.code),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          activity.label(context),
                          style: context.text.roomSectionTitle,
                        ),
                        Text(
                          context.l.activityDemo,
                          style: context.text.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  if (alternate != null)
                    IconButton.filledTonal(
                      key: const ValueKey('demo-room-switch-activity'),
                      tooltip: alternate.label(context),
                      icon: Icon(activityIcon(alternate.code)),
                      style: IconButton.styleFrom(
                        minimumSize: const Size.square(48),
                      ),
                      onPressed: () {
                        FocusManager.instance.primaryFocus?.unfocus();
                        setState(() => _selection = alternate);
                      },
                    ),
                ],
              ),
              Material(
                color: tone.container,
                shape: SadaShapes.expressiveSurface,
                child: Padding(
                  padding: const EdgeInsets.all(Space.md),
                  child: Text(
                    activity.prompt(context),
                    style: context.text.roomActivityPrompt?.copyWith(
                      color: tone.onContainer,
                    ),
                  ),
                ),
              ),
              if (isPoll)
                // Two choices and explicit local fixture counts, just like live poll controls.
                for (final (index, option) in options.indexed)
                  Semantics(
                    selected: choice == index,
                    child: OutlinedButton(
                      key: ValueKey('demo-poll-option-$index'),
                      onPressed: () =>
                          controller.chooseActivityAnswer(activity, index),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(48, 48),
                        backgroundColor: choice == index
                            ? context.colors.primaryContainer
                            : context.colors.surfaceContainerLowest,
                        foregroundColor: choice == index
                            ? context.colors.onPrimaryContainer
                            : context.colors.onSurface,
                        padding: const EdgeInsets.all(Space.md),
                      ).copyWith(shape: SadaShapes.press(context)),
                      child: Row(
                        spacing: Space.sm,
                        children: [
                          Icon(
                            choice == index
                                ? Icons.check_circle
                                : Icons.radio_button_unchecked,
                            size: 20,
                          ),
                          Expanded(child: Text(option)),
                          Text(
                            MaterialLocalizations.of(context).formatDecimal(
                              (index == 0 ? 6 : 4) + (choice == index ? 1 : 0),
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
              else if (options.isNotEmpty)
                for (final (index, option) in options.indexed)
                  if (choice == null)
                    ActivityAnswerOption(
                      index: index,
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
              else if (response.answer.isEmpty) ...[
                TextFormField(
                  style: context.text.bodyMedium,
                  key: ValueKey('demo-activity-draft-${activity.name}'),
                  initialValue: response.draft,
                  maxLength: 200,
                  minLines: 1,
                  maxLines: 3,
                  decoration: InputDecoration(
                    labelText: activity == DemoActivity.wordClue
                        ? context.l.yourGuess
                        : activity == DemoActivity.storyChain
                        ? context.l.storyLine
                        : context.l.activityPrompt,
                  ),
                  onChanged: (value) =>
                      controller.saveActivityDraft(activity, value),
                ),
                FilledButton(
                  onPressed: response.draft.trim().isEmpty
                      ? null
                      : () {
                          controller.submitActivityAnswer(activity);
                          FocusManager.instance.primaryFocus?.unfocus();
                        },
                  child: Text(context.l.send),
                ),
              ] else ...[
                ActivityRevealedAnswer(
                  text: response.answer,
                  correct:
                      activity == DemoActivity.wordClue &&
                      response.answer.toLowerCase() == 'banana',
                  chosenWrong:
                      activity == DemoActivity.wordClue &&
                      response.answer.toLowerCase() != 'banana',
                ),
                if (activity == DemoActivity.wordClue)
                  Text(
                    'banana',
                    style: context.text.bodyMedium,
                    semanticsLabel: '${context.l.correctAnswer}: banana',
                  ),
                Text(
                  context.l.activityAnswerSubmitted,
                  style: context.text.labelLarge,
                ),
              ],
              if (session.room!.owned)
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: TextButton.icon(
                    onPressed: () {
                      Navigator.pop(context);
                      controller.endPreview(activity);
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
