import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/primary_action.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/engagements/models/activity_story.dart';
import 'package:sadafm_mobile/features/engagements/presentation/providers/live_activity_actions.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/live_voice_provider.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_session_sheet.dart';

/// A finished story stays in the room. Export is opt-in per contributor, and
/// always computed from the latest confirmed snapshot, never a cached draft.
class ActivityStoryCompletion extends ConsumerStatefulWidget {
  const ActivityStoryCompletion({
    required this.voice,
    required this.story,
    required this.me,
    super.key,
  });
  final LiveVoice voice;
  final ActivityStory story;
  final String me;
  @override
  ConsumerState<ActivityStoryCompletion> createState() => _CompletionState();
}

class _CompletionState extends ConsumerState<ActivityStoryCompletion> {
  bool _copying = false;

  Future<void> _copy(String expectedId) async {
    if (_copying) return;
    setState(() => _copying = true);
    try {
      final voice = widget.voice;
      await voice.refresh();
      final actual = voice.joined?.activity;
      if (!mounted ||
          !voice.connected ||
          !voice.fresh ||
          voice.busy ||
          actual?['id'] != expectedId ||
          actual?['type'] != 'FINISH_SENTENCE') {
        return;
      }
      final text = ActivityStory(actual!).sharedText();
      if (text.isEmpty) return;
      await Clipboard.setData(ClipboardData(text: text));
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(context.l.activityStoryCopied)));
    } on PlatformException {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l.activityStoryCopyFailed)),
        );
      }
    } finally {
      if (mounted) setState(() => _copying = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final story = widget.story, voice = widget.voice;
    final id = story.activity['id'] as String;
    final actions = ref.read(liveActivityActionsProvider(voice));
    final ready = voice.connected && voice.fresh && !voice.busy && !_copying;
    if (!story.completed) {
      if (voice.joined?.isHost != true || story.lineCount < 1) {
        return const SizedBox.shrink();
      }
      return SadaPrimaryAction(
        label: context.l.activityFinishStory,
        compact: true,
        onPressed: ready
            ? () async {
                final confirmed = await confirmRoomSessionAction(
                  context,
                  voice,
                  context.l.activityFinishStory,
                  description: context.l.activityFinishStoryPrompt,
                  action: context.l.activityFinishStory,
                );
                if (confirmed && context.mounted) {
                  await actions.completeStory(id);
                }
              }
            : null,
      );
    }
    return StoryShareCard(
      story: story,
      me: widget.me,
      enabled: ready,
      copying: _copying,
      onConsent: (choice) => actions.storyConsent(id, widget.me, choice),
      onCopy: () => _copy(id),
    );
  }
}

/// Shared presentation; the production controller and offline preview each
/// provide their own confirmed consent state and authorized copy operation.
class StoryShareCard extends StatelessWidget {
  const StoryShareCard({
    required this.story,
    required this.me,
    required this.enabled,
    required this.onConsent,
    required this.onCopy,
    this.copying = false,
    super.key,
  });
  final ActivityStory story;
  final String me;
  final bool enabled, copying;
  final ValueChanged<StoryConsent> onConsent;
  final VoidCallback onCopy;

  String _label(BuildContext c, StoryConsent consent) => switch (consent) {
    StoryConsent.named => c.l.activityStoryNamed,
    StoryConsent.anonymous => c.l.activityStoryAnonymous,
    StoryConsent.private => c.l.activityStoryPrivate,
  };

  @override
  Widget build(BuildContext context) {
    final consent = story.consentOf(me);

    final shareable = story.sharedText().isNotEmpty;
    final tone = SadaAccent.periwinkle.colors(context.colors);
    return Card.filled(
      margin: EdgeInsets.zero,
      color: tone.container,
      shape: SadaShapes.medium,
      child: Padding(
        padding: const EdgeInsets.all(Space.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: Space.sm,
          children: [
            Row(
              spacing: Space.sm,
              children: [
                Icon(Icons.auto_stories_outlined, color: tone.onContainer),
                Expanded(
                  child: Text(
                    context.l.activityStoryFinished,
                    style: context.text.roomSectionTitle?.copyWith(
                      color: tone.onContainer,
                    ),
                  ),
                ),
              ],
            ),
            if (story.isContributor(me)) ...[
              Text(
                context.l.activityStoryConsentPrompt,
                style: context.text.bodyMedium?.copyWith(
                  color: tone.onContainer,
                ),
              ),
              if (consent == null)
                Text(
                  context.l.activityStoryConsentDefault,
                  style: context.text.bodySmall?.copyWith(
                    color: tone.onContainer,
                  ),
                ),
              RadioGroup<StoryConsent>(
                groupValue: consent,
                onChanged: (choice) {
                  if (enabled && choice != null) {
                    onConsent(choice);
                  }
                },
                child: Column(
                  children: [
                    for (final choice in StoryConsent.values)
                      RadioListTile<StoryConsent>.adaptive(
                        key: ValueKey('story-consent-${choice.name}'),
                        value: choice,
                        title: Text(
                          _label(context, choice),
                          style: context.text.bodyMedium?.copyWith(
                            color: tone.onContainer,
                            fontWeight: consent == choice
                                ? FontWeight.w700
                                : null,
                          ),
                        ),
                        activeColor: context.colors.primary,
                        contentPadding: EdgeInsets.zero,
                        minTileHeight: 48,
                        enabled: enabled,
                        selected: consent == choice,
                      ),
                  ],
                ),
              ),
            ],
            Text(
              shareable
                  ? context.l.activityStoryCopyExplanation
                  : context.l.activityStoryNothingToCopy,
              style: context.text.bodySmall?.copyWith(color: tone.onContainer),
            ),
            SadaPrimaryAction(
              label: context.l.activityCopyStory,
              compact: true,
              busy: copying,
              onPressed: enabled && shareable ? onCopy : null,
            ),
          ],
        ),
      ),
    );
  }
}
