import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart' show Bidi;
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/discovery/models/daily_conversation_prompt.dart';
import 'package:sadafm_mobile/features/profile/models/daily_discovery.dart';
import 'package:sadafm_mobile/l10n/language_labels.dart';

/// The shared Rooms banner. Browsing an idea never starts a voice session.
class DailyConversationCard extends StatelessWidget {
  const DailyConversationCard({
    required this.prompt,
    required this.onStartRoom,
    required this.onRotatePrompt,
    super.key,
  });

  final DailyConversationPrompt prompt;
  final VoidCallback onStartRoom;
  final VoidCallback onRotatePrompt;

  @override
  Widget build(BuildContext context) {
    final kind = prompt.discoveryCard?.kind;
    final colors = context.colors;
    const accent = SadaAccent.dailyBlue;
    final tone = accent.colors(colors);
    final ink = colors.onSurface;
    final title = switch (kind) {
      DailyDiscoveryCardKind.expression => context.l.discoveryExpressionOfDay,
      DailyDiscoveryCardKind.activity => context.l.activityPractise,
      _ => context.l.todayConversationForLanguage(
        languageLabel(context, prompt.practiceLanguage),
      ),
    };
    return Card.filled(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: tone.container,
      shape: SadaShapes.surface,
      clipBehavior: Clip.antiAlias,
      child: DecoratedBox(
        decoration: BoxDecoration(gradient: accent.wash(context)),
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(
            Space.lg,
            Space.md,
            Space.lg,
            Space.md,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  ExcludeSemantics(
                    child: Container(
                      width: Space.xxl,
                      height: Space.xxl,
                      decoration: ShapeDecoration(
                        color: tone.container,
                        shape: SadaShapes.small,
                      ),
                      child: Icon(
                        switch (kind) {
                          DailyDiscoveryCardKind.activity =>
                            Icons.extension_outlined,
                          DailyDiscoveryCardKind.expression => Icons.translate,
                          _ => Icons.chat_bubble_outline,
                        },
                        size: Space.page,
                        color: tone.onContainer,
                      ),
                    ),
                  ),
                  const SizedBox(width: Space.xs),
                  Expanded(
                    child: Text(
                      title,
                      style: context.text.titleSmall?.copyWith(color: ink),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: Space.xs),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 264),
                  child: AnimatedSwitcher(
                    duration: SadaMotion.duration(context, SadaMotion.standard),
                    switchInCurve: SadaMotion.effectsCurve,
                    layoutBuilder: (current, _) =>
                        current ?? const SizedBox.shrink(),
                    child: Semantics(
                      key: ValueKey(prompt.topic),
                      header: true,
                      liveRegion: true,
                      child: Text(
                        prompt.topic,
                        textDirection:
                            Bidi.detectRtlDirectionality(prompt.topic)
                            ? TextDirection.rtl
                            : TextDirection.ltr,
                        style: context.text.titleLarge?.copyWith(
                          color: ink,
                          fontWeight: FontWeight.w600,
                          height: 1.23,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              if (prompt.discoveryCard?.description
                  case final description?) ...[
                const SizedBox(height: Space.xs),
                Text(
                  description,
                  textDirection: Bidi.detectRtlDirectionality(description)
                      ? TextDirection.rtl
                      : TextDirection.ltr,
                  style: context.text.bodyMedium?.copyWith(color: ink),
                ),
              ],
              const SizedBox(height: Space.sm),
              Wrap(
                spacing: Space.sm,
                runSpacing: Space.xs,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  FilledButton(
                    onPressed: onStartRoom,
                    child: Text(context.l.startARoom),
                  ),
                  TextButton.icon(
                    key: const ValueKey('rooms-banner-another-idea'),
                    onPressed: onRotatePrompt,
                    icon: const Icon(Icons.refresh),
                    label: Text(context.l.anotherConversationIdea),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
