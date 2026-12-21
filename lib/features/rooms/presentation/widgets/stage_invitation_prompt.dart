import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoButton;
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_cupertino_dock_button.dart';

/// A regular stage invite belongs to the room, not to the composer layout.
class StageInvitationPrompt extends StatefulWidget {
  const StageInvitationPrompt({
    required this.active,
    required this.offerAutomatically,
    required this.hasSeat,
    required this.onJoin,
    required this.onDecline,
    required this.builder,
    this.editorFocus,
    this.inviter,
    this.imageOrigin,
    super.key,
  });

  final bool active, offerAutomatically, hasSeat;
  final VoidCallback? onJoin, onDecline;
  final FocusNode? editorFocus;
  final ({String name, String? avatar})? inviter;
  final Uri? imageOrigin;
  final Widget Function(VoidCallback showInvitation) builder;

  @override
  State<StageInvitationPrompt> createState() => _StageInvitationPromptState();
}

class _StageInvitationPromptState extends State<StageInvitationPrompt> {
  late final _updates = ValueNotifier(widget);
  DialogRoute<bool>? _route;
  bool _offered = false;
  bool _scheduled = false;

  @override
  void initState() {
    super.initState();
    widget.editorFocus?.addListener(_syncAfterLayout);
  }

  @override
  void didUpdateWidget(StageInvitationPrompt oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.editorFocus == widget.editorFocus) return;
    oldWidget.editorFocus?.removeListener(_syncAfterLayout);
    widget.editorFocus?.addListener(_syncAfterLayout);
  }

  void _syncAfterLayout() {
    if (_scheduled) return;
    _scheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scheduled = false;
      if (!mounted) return;
      if (!widget.active) {
        _offered = false;
        _remove(_route);
        return;
      }
      _updates.value = widget;
      if (!_offered &&
          widget.offerAutomatically &&
          widget.editorFocus?.hasFocus != true) {
        _show();
      }
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  static void _remove(DialogRoute<bool>? route) {
    if (route != null && route.isActive) route.navigator?.removeRoute(route);
  }

  Future<void> _show() async {
    if (!mounted ||
        !widget.active ||
        _route != null ||
        ModalRoute.of(context)?.isCurrent != true) {
      return;
    }
    _offered = true;
    _updates.value = widget;
    final navigator = Navigator.of(context);
    final reduceMotion = SadaMotion.shouldReduceMotion(context);
    final route = DialogRoute<bool>(
      context: context,
      themes: InheritedTheme.capture(from: context, to: navigator.context),
      barrierColor: context.colors.scrim.withValues(alpha: .42),
      animationStyle: reduceMotion
          ? AnimationStyle.noAnimation
          : const AnimationStyle(
              duration: SadaMotion.standard,
              curve: SadaMotion.spatialCurve,
            ),
      builder: (context) {
        final content = ValueListenableBuilder(
          valueListenable: _updates,
          builder: (context, invite, _) => _StageInvitationDialog(
            hasSeat: invite.hasSeat,
            inviter: invite.inviter,
            imageOrigin: invite.imageOrigin,
            onJoin: invite.onJoin == null
                ? null
                : () => Navigator.pop(context, true),
            onDecline: invite.onDecline == null
                ? null
                : () => Navigator.pop(context, false),
          ),
        );
        if (reduceMotion) return content;
        return ScaleTransition(
          scale: ModalRoute.of(context)!.animation!.drive(
            Tween<double>(
              begin: .96,
              end: 1,
            ).chain(CurveTween(curve: SadaMotion.spatialCurve)),
          ),
          child: content,
        );
      },
    );
    _route = route;
    final accepted = await navigator.push(route);
    if (!mounted || !identical(_route, route)) return;
    _route = null;
    // Back or a tap outside closes the dialog without responding.
    if (!widget.active || accepted == null) return;
    if (accepted) {
      if (widget.hasSeat) widget.onJoin?.call();
    } else {
      widget.onDecline?.call();
    }
  }

  @override
  void dispose() {
    final route = _route;
    widget.editorFocus?.removeListener(_syncAfterLayout);
    _updates.dispose();
    WidgetsBinding.instance.addPostFrameCallback((_) => _remove(route));
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Listen for the room becoming topmost again after another room sheet.
    final isCurrent = ModalRoute.isCurrentOf(context);
    if (_route != null || (widget.active && isCurrent == true)) {
      _syncAfterLayout();
    } else if (!widget.active) {
      _offered = false;
    }
    return widget.builder(_show);
  }
}

class _StageInvitationDialog extends StatelessWidget {
  const _StageInvitationDialog({
    required this.hasSeat,
    required this.onJoin,
    required this.onDecline,
    required this.inviter,
    required this.imageOrigin,
  });

  final bool hasSeat;
  final ({String name, String? avatar})? inviter;
  final Uri? imageOrigin;
  final VoidCallback? onJoin, onDecline;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final coral = SadaAccent.coral.colors(colors);
    final l = context.l;
    final sender = inviter;
    Widget micBadge(double extent) => DecoratedBox(
      decoration: ShapeDecoration(
        shape: extent == 64 ? SadaShapes.extraLarge : SadaShapes.pill,
        color: coral.container,
      ),
      child: SizedBox.square(
        dimension: extent,
        child: Icon(
          Icons.mic_rounded,
          color: coral.onContainer,
          size: extent == 64 ? 30 : 16,
        ),
      ),
    );

    Widget button({
      required String id,
      required String label,
      required VoidCallback? onPressed,
      required bool primary,
    }) {
      final key = ValueKey(id);
      final foreground = primary ? colors.onPrimary : colors.onSurfaceVariant;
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

    return Dialog(
      key: const ValueKey('room-stage-invitation'),
      alignment: Alignment.center,
      constraints: const BoxConstraints(maxWidth: 352),
      insetPadding: const EdgeInsets.all(Space.lg),
      insetAnimationDuration: SadaMotion.duration(context, SadaMotion.standard),
      backgroundColor: colors.surfaceContainerHigh,
      shape: SadaShapes.extraExtraLarge,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(Space.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: ExcludeSemantics(
                child: sender == null
                    ? micBadge(64)
                    : Stack(
                        clipBehavior: Clip.none,
                        children: [
                          PersonAvatar(
                            sender.name,
                            radius: 34,
                            imageUrl: sender.avatar,
                            imageOrigin: imageOrigin,
                          ),
                          PositionedDirectional(
                            end: -4,
                            bottom: -3,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: colors.surfaceContainerHigh,
                                shape: BoxShape.circle,
                              ),
                              child: Padding(
                                padding: const EdgeInsets.all(2),
                                child: micBadge(28),
                              ),
                            ),
                          ),
                        ],
                      ),
              ),
            ),
            const SizedBox(height: Space.md),
            Semantics(
              header: true,
              child: Text(
                sender == null
                    ? l.roomStageInviteTitle
                    : l.roomStageInvitedBy(sender.name),
                textAlign: TextAlign.center,
                style: context.text.dialogTitle,
              ),
            ),
            const SizedBox(height: Space.xs),
            Semantics(
              liveRegion: !hasSeat,
              child: Text(
                hasSeat ? l.roomStageInviteMuted : l.stageAtCapacity,
                style: context.text.bodyMedium?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: Space.lg),
            button(
              id: 'room-stage-invite-join',
              label: l.roomStageInviteJoin,
              onPressed: hasSeat ? onJoin : null,
              primary: true,
            ),
            const SizedBox(height: Space.xxs),
            button(
              id: 'room-stage-invite-decline',
              label: l.decline,
              onPressed: onDecline,
              primary: false,
            ),
          ],
        ),
      ),
    );
  }
}
