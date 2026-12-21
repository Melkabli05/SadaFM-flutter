import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoButton;
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_cupertino_dock_button.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_participation_button.dart';

/// Regular stage invitation. Inline and nonmodal: it never takes text focus,
/// requests microphone permission, or makes a seat look available by itself.
class StageInvitationCard extends StatelessWidget {
  const StageInvitationCard({
    required this.hasSeat,
    required this.onJoin,
    required this.onDecline,
    super.key,
  });

  final bool hasSeat;
  final VoidCallback? onJoin, onDecline;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final coral = SadaAccent.coral.colors(colors);
    final l = context.l;
    final caption = Row(
      spacing: Space.sm,
      children: [
        ExcludeSemantics(
          child: DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: colors.surface.withValues(alpha: .72),
            ),
            child: SizedBox.square(
              dimension: 36,
              child: Icon(
                roomJoinStageIcon,
                color: coral.onContainer,
                size: 22,
              ),
            ),
          ),
        ),
        Expanded(
          child: Semantics(
            liveRegion: true,
            child: Text(
              hasSeat ? l.roomStageInviteTitle : l.stageAtCapacity,
              style: context.text.titleSmall?.copyWith(
                color: coral.onContainer,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ],
    );
    Widget button({
      required String id,
      required String label,
      required VoidCallback? onPressed,
      required bool primary,
    }) {
      final key = ValueKey(id);
      final foreground = primary ? colors.onPrimary : coral.onContainer;
      final child = Text(label, textAlign: TextAlign.center);
      if (usesCupertinoRoomControls(context)) {
        return CupertinoButton(
          key: key,
          minimumSize: const Size.square(48),
          padding: const EdgeInsets.symmetric(
            horizontal: Space.md,
            vertical: Space.xs,
          ),
          color: primary ? colors.primary : null,
          foregroundColor: foreground,
          borderRadius: BorderRadius.circular(SadaRadii.extraLarge),
          onPressed: onPressed,
          child: child,
        );
      }
      final style = ButtonStyle(
        minimumSize: const WidgetStatePropertyAll(Size.square(48)),
        padding: const WidgetStatePropertyAll(
          EdgeInsets.symmetric(horizontal: Space.md, vertical: Space.xs),
        ),
        backgroundColor: WidgetStateProperty.resolveWith(
          (states) => primary && !states.contains(WidgetState.disabled)
              ? colors.primary
              : null,
        ),
        foregroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.disabled) ? null : foreground,
        ),
        shape: SadaShapes.press(context, rest: SadaShapes.pill),
        animationDuration: SadaMotion.duration(context, SadaMotion.fast),
      );
      return primary
          ? FilledButton(
              key: key,
              style: style,
              onPressed: onPressed,
              child: child,
            )
          : TextButton(
              key: key,
              style: style,
              onPressed: onPressed,
              child: child,
            );
    }

    final actions = Wrap(
      alignment: WrapAlignment.end,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: Space.xxs,
      children: [
        button(
          id: 'room-stage-invite-decline',
          label: l.decline,
          onPressed: onDecline,
          primary: false,
        ),
        button(
          id: 'room-stage-invite-join',
          label: l.joinStage,
          onPressed: hasSeat ? onJoin : null,
          primary: true,
        ),
      ],
    );
    return Material(
      key: const ValueKey('room-stage-invitation'),
      color: coral.container,
      borderRadius: BorderRadius.circular(SadaRadii.extraLarge),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: Space.sm,
          vertical: Space.xxs,
        ),
        child: LayoutBuilder(
          builder: (context, bounds) {
            // Keep the caption readable in other locales and at large text
            // sizes rather than forcing the translated actions into a row.
            if (bounds.maxWidth >= 500 &&
                !SadaLayout.stacksForLargeText(context)) {
              return Row(
                spacing: Space.sm,
                children: [
                  Expanded(child: caption),
                  actions,
                ],
              );
            }
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: Space.xxs),
                  child: caption,
                ),
                actions,
              ],
            );
          },
        ),
      ),
    );
  }
}
