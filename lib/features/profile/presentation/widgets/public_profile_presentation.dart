import 'package:flutter/foundation.dart' show defaultTargetPlatform, kIsWeb;
import 'package:cupertino_ui/cupertino_ui.dart'
    show
        CupertinoActionSheet,
        CupertinoActionSheetAction,
        showCupertinoModalPopup;
import 'package:sadafm_mobile/design_system/context_menu.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/l10n/language_labels.dart';

/// Design and navigation chrome shared by signed-in and offline public profiles.
class PublicProfileFrame extends StatelessWidget {
  const PublicProfileFrame({
    required this.children,
    this.share,
    this.onBlock,
    this.busy = false,
    super.key,
  });
  final List<Widget> children;
  final Widget? share;
  final VoidCallback? onBlock;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final largeText = SadaLayout.stacksForLargeText(context);

    return Scaffold(
      appBar: AppBar(
        actionsPadding: const EdgeInsetsDirectional.only(end: Space.xs),
        titleSpacing: largeText ? Space.xs : null,
        title: Text(
          context.l.profile,
          style: largeText ? context.text.titleMedium : null,
        ),
        actions: [
          ?share,
          if (share != null && onBlock != null)
            const SizedBox(width: Space.xxs),
          if (onBlock != null)
            SadaContextMenu(
              enabled: !busy,
              items: [
                SadaMenuAction(
                  icon: Icons.block,
                  label: context.l.block,
                  onPressed: onBlock,
                  destructive: true,
                ),
              ],
            ),
        ],
      ),
      body: SafeArea(
        child: PageBody(topPadding: Space.sm, children: children),
      ),
    );
  }
}

class PublicProfileActions extends StatefulWidget {
  const PublicProfileActions({
    required this.primary,
    required this.following,
    required this.followsMe,
    required this.onToggleFollow,
    required this.onLiveAlerts,
    this.busy = false,
    super.key,
  });
  final Widget Function(ButtonStyle style) primary;
  final bool following, followsMe, busy;
  final VoidCallback onToggleFollow, onLiveAlerts;
  @override
  State<PublicProfileActions> createState() => _PublicProfileActionsState();
}

class _PublicProfileActionsState extends State<PublicProfileActions> {
  final _followingFocus = FocusNode(debugLabel: 'Public profile following');
  @override
  void dispose() {
    _followingFocus.dispose();
    super.dispose();
  }

  Future<void> _showFollowingActions(BuildContext context) async {
    final apple = !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;
    final choice = apple
        ? await showCupertinoModalPopup<_FollowingAction>(
            context: context,
            semanticsDismissible: true,
            builder: (sheetContext) => CupertinoActionSheet(
              title: Text(sheetContext.l.following),
              actions: [
                CupertinoActionSheetAction(
                  onPressed: () =>
                      Navigator.pop(sheetContext, _FollowingAction.alerts),
                  child: Text(sheetContext.l.liveNotifications),
                ),
                CupertinoActionSheetAction(
                  onPressed: () =>
                      Navigator.pop(sheetContext, _FollowingAction.unfollow),
                  child: Text(sheetContext.l.unfollow),
                ),
              ],
              cancelButton: CupertinoActionSheetAction(
                onPressed: () => Navigator.pop(sheetContext),
                child: Text(sheetContext.l.cancel),
              ),
            ),
          )
        : await showModalBottomSheet<_FollowingAction>(
            context: context,
            useRootNavigator: true,
            useSafeArea: true,
            isScrollControlled: true,
            showDragHandle: true,
            sheetAnimationStyle: SadaMotion.controlSheet(context),
            constraints: const BoxConstraints(
              maxWidth: SadaBreakpoints.modalMaxWidth,
            ),
            builder: (sheetContext) {
              return SafeArea(
                top: false,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(
                    Space.page,
                    0,
                    Space.page,
                    Space.md,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Semantics(
                        header: true,
                        child: Text(
                          sheetContext.l.following,
                          style: sheetContext.text.dialogTitle,
                        ),
                      ),
                      const SizedBox(height: Space.md),
                      _FollowingSheetAction(
                        label: sheetContext.l.liveNotifications,
                        icon: Icons.notifications_outlined,
                        accent: SadaAccent.lavender,
                        onPressed: () => Navigator.pop(
                          sheetContext,
                          _FollowingAction.alerts,
                        ),
                      ),
                      const SizedBox(height: Space.xxs),
                      _FollowingSheetAction(
                        label: sheetContext.l.unfollow,
                        icon: Icons.person_remove_outlined,
                        accent: SadaAccent.ocean,
                        onPressed: () => Navigator.pop(
                          sheetContext,
                          _FollowingAction.unfollow,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
    if (!mounted || !widget.following || widget.busy) return;
    switch (choice) {
      case _FollowingAction.alerts:
        widget.onLiveAlerts();
      case _FollowingAction.unfollow:
        widget.onToggleFollow();
      case null:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final mobile = MediaQuery.sizeOf(context).width < SadaBreakpoints.medium;
    return LayoutBuilder(
      builder: (context, bounds) {
        final stack =
            bounds.maxWidth < 300 ||
            SadaLayout.stacksForLargeText(context, at: 14);
        ButtonStyle pressStyle(OutlinedBorder resting) => ButtonStyle(
          animationDuration: SadaMotion.duration(context, SadaMotion.fast),
          shape: SadaShapes.press(context, rest: resting),
          padding: const WidgetStatePropertyAll(
            EdgeInsets.symmetric(horizontal: Space.sm, vertical: Space.xs),
          ),
        );
        final primary = widget.primary(
          pressStyle(stack ? SadaShapes.pill : SadaShapes.actionGroupStart),
        );
        final followStyle = pressStyle(
          stack ? SadaShapes.pill : SadaShapes.actionGroupEnd,
        );

        Widget followingButton(VoidCallback? open, {FocusNode? focus}) =>
            OutlinedButton.icon(
              key: const ValueKey('public-profile-following'),
              focusNode: focus ?? _followingFocus,
              style: followStyle.copyWith(
                side: WidgetStateProperty.resolveWith(
                  (states) => states.contains(WidgetState.focused)
                      ? BorderSide(color: context.colors.primary, width: 2)
                      : null,
                ),
              ),
              onPressed: widget.busy ? null : open,
              icon: const Icon(Icons.expand_more),
              iconAlignment: IconAlignment.end,
              label: Text(context.l.following, textAlign: TextAlign.center),
            );

        final relationship = !widget.following
            ? FilledButton.tonal(
                style: followStyle,
                onPressed: widget.busy ? null : widget.onToggleFollow,
                child: Text(
                  widget.followsMe
                      ? context.l.alertFollowBack
                      : context.l.follow,
                  textAlign: TextAlign.center,
                ),
              )
            : mobile
            ? followingButton(() => _showFollowingActions(context))
            : SadaContextMenu(
                tooltip: context.l.following,
                enabled: !widget.busy,
                items: [
                  SadaMenuAction(
                    icon: Icons.notifications_outlined,
                    label: context.l.liveNotifications,
                    onPressed: widget.onLiveAlerts,
                  ),
                  SadaMenuAction(
                    icon: Icons.person_remove_outlined,
                    label: context.l.unfollow,
                    onPressed: widget.onToggleFollow,
                  ),
                ],
                triggerBuilder: (_, focus, open) =>
                    followingButton(open, focus: focus),
              );

        if (stack) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: Space.xs,
            children: [primary, relationship],
          );
        }
        return Row(
          spacing: Space.xxs,
          children: [
            Expanded(flex: 5, child: primary),
            Expanded(flex: 4, child: relationship),
          ],
        );
      },
    );
  }
}

enum _FollowingAction { alerts, unfollow }

class _FollowingSheetAction extends StatelessWidget {
  const _FollowingSheetAction({
    required this.label,
    required this.icon,
    required this.accent,
    required this.onPressed,
  });

  final String label;
  final IconData icon;
  final SadaAccent accent;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final tone = accent.colors(context.colors);
    return Card.filled(
      color: context.colors.surfaceContainerLowest,
      shape: SadaShapes.surface,
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        minTileHeight: 56,
        leading: ExcludeSemantics(child: Icon(icon, color: tone.ink)),
        title: Text(label),
        onTap: onPressed,
      ),
    );
  }
}

class PublicProfileRoomCard extends StatelessWidget {
  const PublicProfileRoomCard({
    required this.current,
    required this.onOpen,
    this.title,
    this.language,
    this.count,
    super.key,
  });
  final String? title, language;
  final int? count;
  final bool current;
  final VoidCallback onOpen;
  @override
  Widget build(BuildContext context) {
    final tone = SadaAccent.coral.colors(context.colors);
    final reduce = SadaMotion.shouldReduceMotion(context);
    return Padding(
      padding: const EdgeInsets.only(top: Space.md),
      child: Card.filled(
        color: tone.container,
        shape: SadaShapes.large,
        child: Padding(
          padding: const EdgeInsets.all(Space.md),
          child: Column(
            spacing: Space.xs,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SadaStatusCue(
                icon: Icons.graphic_eq,
                label: context.l.live,
                color: tone.onContainer,
              ),
              if (title != null) ...[
                Text(
                  title!,
                  style: context.text.titleMedium?.copyWith(
                    color: tone.onContainer,
                  ),
                ),
                DefaultTextStyle(
                  style: context.text.bodyMedium!.copyWith(
                    color: tone.onContainer,
                  ),
                  child: Wrap(
                    spacing: Space.sm,
                    runSpacing: Space.xxs,
                    children: [
                      if (language case final code? when code.isNotEmpty)
                        Text(languageLabel(context, code)),
                      if (count case final value?)
                        Text(context.l.roomAttendance(value)),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: Space.xs),
              SizedBox(
                width: SadaLayout.stacksForLargeText(context, at: 14)
                    ? double.infinity
                    : null,
                child: current
                    ? FilledButton.icon(
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(48, 56),
                          sizeVariant: ButtonSizeVariant.medium,
                          shapeVariant: ButtonShapeVariant.round,
                          animationDuration: reduce ? Duration.zero : null,
                          shape: reduce ? SadaShapes.pill : null,
                        ),
                        onPressed: onOpen,
                        icon: const Icon(Icons.headphones),
                        label: Text(context.l.returnRoom),
                      )
                    : OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(48, 48),
                          foregroundColor: tone.onContainer,
                          side: BorderSide(color: tone.onContainer),
                          sizeVariant: ButtonSizeVariant.small,
                          shapeVariant: ButtonShapeVariant.round,
                          animationDuration: reduce ? Duration.zero : null,
                          shape: reduce ? SadaShapes.pill : null,
                        ),
                        onPressed: onOpen,
                        icon: const Icon(Icons.headphones),
                        label: Text(context.l.joinLiveRoom),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
