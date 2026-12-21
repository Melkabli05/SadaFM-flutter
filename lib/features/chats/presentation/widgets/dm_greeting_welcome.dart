import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';

/// The first-message welcome offers editable text, never a send action.
class DmGreetingWelcome extends StatelessWidget {
  const DmGreetingWelcome({
    required this.name,
    required this.generalStarter,
    this.languageStarter,
    required this.onUseStarter,
    super.key,
  });

  final String name, generalStarter;
  final String? languageStarter;
  final ValueChanged<String> onUseStarter;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final heading = SadaAccent.ocean.colors(colors);
    final wave = SadaAccent.coral.colors(colors);
    final starters = [
      if (languageStarter case final text?)
        (text: text, icon: Icons.translate, accent: SadaAccent.lavender),
      (
        text: generalStarter,
        icon: Icons.chat_bubble_outline,
        accent: SadaAccent.ocean,
      ),
    ];
    final welcome = ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 440),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: Space.sm,
        children: [
          Material(
            color: heading.container,
            shape: SadaShapes.expressiveSurface,
            child: Padding(
              padding: const EdgeInsets.all(Space.md),
              child: Row(
                spacing: Space.md,
                children: [
                  ExcludeSemantics(
                    child: DecoratedBox(
                      decoration: ShapeDecoration(
                        color: wave.container,
                        shape: SadaShapes.expressiveSurface,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(Space.sm),
                        child: Icon(
                          Icons.waving_hand_outlined,
                          color: wave.onContainer,
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: Space.xxs,
                      children: [
                        Semantics(
                          header: true,
                          child: Text(
                            context.l.peopleQuickHiTo(name),
                            style: context.text.titleLarge?.copyWith(
                              color: heading.onContainer,
                            ),
                          ),
                        ),
                        Text(
                          context.l.dmGreetingHint,
                          style: context.text.bodyMedium?.copyWith(
                            color: heading.onContainer,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          for (final (index, option) in starters.indexed)
            FilledButton.tonal(
              key: ValueKey('dm-starter-$index'),
              style:
                  FilledButton.styleFrom(
                    backgroundColor: option.accent.colors(colors).container,
                    foregroundColor: option.accent.colors(colors).onContainer,
                    alignment: AlignmentDirectional.centerStart,
                    padding: const EdgeInsets.symmetric(
                      horizontal: Space.md,
                      vertical: Space.sm,
                    ),
                  ).copyWith(
                    animationDuration: SadaMotion.duration(
                      context,
                      SadaMotion.fast,
                    ),
                    shape: WidgetStateProperty.resolveWith(
                      (states) => states.contains(WidgetState.pressed)
                          ? SadaShapes.small
                          : SadaShapes.large,
                    ),
                  ),
              onPressed: () => onUseStarter(option.text),
              child: Row(
                spacing: Space.sm,
                children: [
                  ExcludeSemantics(child: Icon(option.icon, size: 20)),
                  Expanded(child: Text(option.text)),
                  if (!SadaLayout.stacksForLargeText(context, at: 14))
                    const ExcludeSemantics(
                      child: Icon(Icons.edit_outlined, size: 18),
                    ),
                ],
              ),
            ),
        ],
      ),
    );

    return Align(
      alignment: Alignment.bottomCenter,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(Space.md),
        child: SadaMotion.shouldReduceMotion(context)
            ? welcome
            : TweenAnimationBuilder<double>(
                key: const ValueKey('dm-greeting-entry-motion'),
                tween: Tween(begin: 0, end: 1),
                duration: SadaMotion.standard,
                curve: SadaMotion.spatialCurve,
                child: welcome,
                builder: (context, value, child) => Transform.translate(
                  offset: Offset(0, Space.sm * (1 - value)),
                  child: Opacity(opacity: value, child: child),
                ),
              ),
      ),
    );
  }
}

/// A pending request looks different once a server-acknowledged message exists.
class DmOutgoingRequestStatus extends StatelessWidget {
  const DmOutgoingRequestStatus({
    required this.sent,
    this.demo = false,
    super.key,
  });

  final bool sent, demo;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final positive = SadaAccent.positive.colors(colors);
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        Space.md,
        Space.xs,
        Space.md,
        Space.sm,
      ),
      child: Semantics(
        liveRegion: true,
        child: Material(
          color: sent ? positive.container : colors.surfaceContainer,
          shape: SadaShapes.large,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: Space.sm,
              vertical: Space.xs,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: Space.xs,
              children: [
                ExcludeSemantics(
                  child: Icon(
                    sent ? Icons.check_circle_outline : Icons.mail_outline,
                    color: sent
                        ? positive.onContainer
                        : colors.onSurfaceVariant,
                    size: 18,
                  ),
                ),
                Flexible(
                  child: Text(
                    demo
                        ? (sent
                              ? context.l.demoRequestSaved
                              : context.l.demoFirstRequest)
                        : sent
                        ? context.l.dmGreetingRequestSent
                        : context.l.dmGreetingFirstRequest,
                    style: context.text.bodySmall?.copyWith(
                      color: sent
                          ? positive.onContainer
                          : colors.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
