import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/engagements/models/activity.dart';

/// Visual identity only; eligibility, answers and scores remain server-owned.
SadaAccent activityAccent(String? code) => switch (code) {
  'HOT_SEAT' => SadaAccent.coral,
  'QUIZ_ROUND' => SadaAccent.lavender,
  'WORD_CHALLENGE' => SadaAccent.ocean,
  'TWO_TRUTHS' => SadaAccent.rose,
  'FINISH_SENTENCE' => SadaAccent.periwinkle,
  'POLL' => SadaAccent.amber,
  _ => SadaAccent.lavender,
};

IconData activityIcon(String? code) => switch (code) {
  'HOT_SEAT' => Icons.local_fire_department_outlined,
  'QUIZ_ROUND' => Icons.bolt_outlined,
  'WORD_CHALLENGE' => Icons.translate,
  'TWO_TRUTHS' => Icons.theater_comedy_outlined,
  'FINISH_SENTENCE' => Icons.auto_stories_outlined,
  'POLL' => Icons.poll_outlined,
  _ => Icons.interests_outlined,
};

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
}

/// Compact web-parity preview: show the current task, not an entire game.
class RoomActivityPeek extends StatelessWidget {
  const RoomActivityPeek({
    required this.code,
    required this.title,
    required this.onOpen,
    this.detail,
    this.status,
    super.key,
  });

  final String? code, detail, status;
  final String title;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final tone = activityAccent(code).colors(Theme.of(context).colorScheme);
    return Card.filled(
      margin: EdgeInsets.zero,
      color: tone.container,
      shape: SadaShapes.large,
      child: ListTile(
        minTileHeight: Space.xxxxl,
        contentPadding: const EdgeInsetsDirectional.symmetric(
          horizontal: Space.md,
        ),
        leading: Icon(activityIcon(code), color: tone.onContainer),
        textColor: tone.onContainer,
        titleTextStyle: Theme.of(context).textTheme.roomSectionTitle,
        subtitleTextStyle: Theme.of(context).textTheme.bodySmall,
        title: Row(
          spacing: Space.xs,
          children: [
            Expanded(
              child: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
            if (status case final label?)
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: tone.onContainer,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
          ],
        ),
        subtitle: detail == null || detail!.isEmpty
            ? null
            : Text(detail!, maxLines: 1, overflow: TextOverflow.ellipsis),
        trailing: Icon(Icons.open_in_full, color: tone.onContainer, size: 20),
        onTap: onOpen,
      ),
    );
  }
}
