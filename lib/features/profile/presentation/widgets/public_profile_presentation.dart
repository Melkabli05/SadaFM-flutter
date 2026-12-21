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

    final menuTheme = MenuThemeData(
      style: MenuStyle(
        backgroundColor: WidgetStatePropertyAll(
          context.colors.surfaceContainerHigh,
        ),
        shape: const WidgetStatePropertyAll(SadaShapes.large),
        side: WidgetStatePropertyAll(
          BorderSide(color: context.colors.outlineVariant),
        ),
        padding: const WidgetStatePropertyAll(
          EdgeInsets.symmetric(vertical: Space.xs),
        ),
      ),
    );
    final screen = Scaffold(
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
            PopupMenuButton<String>(
              tooltip: context.l.moreActions,
              style: IconButton.styleFrom(
                backgroundColor: context.colors.surfaceContainer,
                foregroundColor: context.colors.onSurfaceVariant,
                minimumSize: const Size.square(Space.xxxxl),
              ),
              popUpAnimationStyle: SadaMotion.shouldReduceMotion(context)
                  ? AnimationStyle.noAnimation
                  : null,
              onSelected: (_) => onBlock?.call(),
              itemBuilder: (_) => [
                PopupMenuItem(
                  value: 'block',
                  enabled: !busy,
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(Icons.block, color: context.colors.error),
                    title: Text(context.l.block),
                    textColor: context.colors.error,
                  ),
                ),
              ],
            ),
        ],
      ),
      body: SafeArea(
        child: PageBody(topPadding: Space.sm, children: children),
      ),
    );
    return MenuTheme(data: menuTheme, child: screen);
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

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, bounds) {
        final stack =
            bounds.maxWidth <
                SadaBreakpoints.extraCompact -
                    2 * SadaLayout.pageInset(SadaBreakpoints.extraCompact) ||
            SadaLayout.stacksForLargeText(context, at: 14);
        ButtonStyle pressStyle(OutlinedBorder resting) => ButtonStyle(
          animationDuration: SadaMotion.duration(context, SadaMotion.fast),
          shape: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.pressed)
                ? SadaShapes.medium
                : resting,
          ),
        );
        final followStyle = pressStyle(
          stack ? SadaShapes.pill : SadaShapes.actionGroupEnd,
        );
        final actions = <Widget>[
          widget.primary(
            pressStyle(stack ? SadaShapes.pill : SadaShapes.actionGroupStart),
          ),
          if (widget.following)
            MenuAnchor(
              childFocusNode: _followingFocus,
              animated: !SadaMotion.shouldReduceMotion(context),
              consumeOutsideTap: true,
              alignmentOffset: const Offset(0, Space.xs),
              reservedPadding: const EdgeInsets.all(Space.sm),
              menuChildren: [
                MenuItemButton(
                  leadingIcon: const Icon(Icons.notifications_outlined),
                  onPressed: widget.onLiveAlerts,
                  child: Text(context.l.liveNotifications),
                ),
                MenuItemButton(
                  leadingIcon: const Icon(Icons.person_remove_outlined),
                  onPressed: widget.busy ? null : widget.onToggleFollow,
                  child: Text(context.l.unfollow),
                ),
              ],
              builder: (context, controller, _) => OutlinedButton.icon(
                focusNode: _followingFocus,
                style: followStyle.copyWith(
                  backgroundColor: WidgetStateProperty.resolveWith(
                    (states) => states.contains(WidgetState.disabled)
                        ? null
                        : context.colors.surfaceContainer,
                  ),
                ),
                onPressed: widget.busy
                    ? null
                    : () => controller.isOpen
                          ? controller.close()
                          : controller.open(),
                icon: const Icon(Icons.expand_more),
                iconAlignment: IconAlignment.end,
                label: Text(context.l.following),
              ),
            )
          else
            OutlinedButton(
              style: followStyle,
              onPressed: widget.busy ? null : widget.onToggleFollow,
              child: Text(
                widget.followsMe ? context.l.alertFollowBack : context.l.follow,
              ),
            ),
        ];
        return Wrap(
          spacing: Space.xxs,
          runSpacing: Space.xs,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            for (final action in actions)
              SizedBox(width: stack ? bounds.maxWidth : null, child: action),
          ],
        );
      },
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
    final tone = SadaAccent.positive.colors(context.colors);
    return Padding(
      padding: const EdgeInsets.only(top: Space.md),
      child: Material(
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
              FilledButton.icon(
                onPressed: onOpen,
                icon: const Icon(Icons.headphones),
                label: Text(
                  current ? context.l.returnRoom : context.l.joinLiveRoom,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
