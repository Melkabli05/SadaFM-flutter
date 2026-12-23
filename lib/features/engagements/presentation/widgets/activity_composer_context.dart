import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/engagements/models/activity_input_mode.dart';
import 'package:sadafm_mobile/features/engagements/presentation/widgets/activity_appearance.dart';
import 'package:sadafm_mobile/features/engagements/presentation/widgets/activity_result_summary.dart';

extension ActivityInputPresentation on ActivityInputMode {
  String title(BuildContext context) => switch (this) {
    ActivityInputMode.word => context.l.wordClue,
    ActivityInputMode.story => context.l.storyChain,
    ActivityInputMode.hotSeat => context.l.hotSeat,
  };
  String hint(BuildContext context) => switch (this) {
    ActivityInputMode.word => context.l.yourGuess,
    ActivityInputMode.story => context.l.storyLine,
    ActivityInputMode.hotSeat => context.l.activityYourResponse,
  };
  String sendLabel(BuildContext context) => switch (this) {
    ActivityInputMode.word => context.l.activitySubmitGuess,
    ActivityInputMode.story => context.l.activitySubmitLine,
    ActivityInputMode.hotSeat => context.l.send,
  };
  String get code => switch (this) {
    ActivityInputMode.word => 'WORD_CHALLENGE',
    ActivityInputMode.story => 'FINISH_SENTENCE',
    ActivityInputMode.hotSeat => 'HOT_SEAT',
  };
}

/// One short contextual cue above the existing dock input, not another sheet.
class ActivityComposerContext extends StatelessWidget {
  const ActivityComposerContext({
    required this.mode,
    required this.onClose,
    this.prompt,
    this.wordMask,
    this.wordLanguage = 'en',
    this.wordMiss = false,
    this.countdown,
    super.key,
  });
  final ActivityInputMode mode;
  final String? prompt, wordMask;
  final String wordLanguage;
  final bool wordMiss;
  final Widget? countdown;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final tone = activityAccent(mode.code).colors(context.colors);
    final showBoard =
        wordMask?.isNotEmpty == true &&
        MediaQuery.sizeOf(context).height -
                MediaQuery.viewInsetsOf(context).bottom >=
            235;
    final showPrompt =
        MediaQuery.viewInsetsOf(context).bottom > 0 ||
        MediaQuery.sizeOf(context).height < 700;
    return Material(
      color: tone.container,
      shape: SadaShapes.connectedTop,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const SizedBox(width: Space.sm),
              ActivityGlyph(code: mode.code, extent: 32),
              const SizedBox(width: Space.sm),
              Expanded(
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: mode.title(context),
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      if (showPrompt && prompt?.trim().isNotEmpty == true)
                        TextSpan(text: ' · $prompt'),
                      if (!showBoard && wordMask?.isNotEmpty == true)
                        TextSpan(text: ' · $wordMask'),
                    ],
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: context.text.labelLarge?.copyWith(
                    color: tone.onContainer,
                  ),
                ),
              ),
              if (showPrompt) ?countdown,
              IconButton(
                key: const ValueKey('room-return-to-chat-composer'),
                tooltip: context.l.activityBackToChat,
                icon: const Icon(Icons.close, size: 20),
                onPressed: onClose,
              ),
            ],
          ),
          if (showBoard)
            WordClueBoard(
              mask: wordMask!,
              language: wordLanguage,
              compact: true,
              embedded: true,
            ),
          if (wordMiss) const WordClueFeedback(solved: false),
        ],
      ),
    );
  }
}
