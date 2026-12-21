import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/context_menu.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/discovery/models/listed_room.dart';
import 'package:sadafm_mobile/features/rooms/data/room_topic_options.dart';
import 'package:sadafm_mobile/l10n/language_labels.dart';

class RoomContextHeader extends StatelessWidget {
  const RoomContextHeader({required this.room, super.key});

  final ListedRoom room;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Wrap(
        spacing: Space.lg,
        runSpacing: Space.xs,
        children: [
          _RoomContextItem(
            icon: Icons.translate,
            label: languageLabel(context, room.language),
          ),
          _RoomContextItem(
            icon: Icons.headphones_outlined,
            label: context.l.roomAttendance(room.count),
          ),
        ],
      ),
      if (room.topic.isNotEmpty) ...[
        const SizedBox(height: Space.sm),
        Text(room.topic, style: context.text.bodyMedium),
      ],
    ],
  );
}

/// One compact header layout for live rooms and the offline demo.
AppBar roomHeaderBar(
  BuildContext context, {
  required Widget title,
  required VoidCallback? onMinimize,
  required List<Widget> actions,
  bool compact = false,
}) => AppBar(
  toolbarHeight: RoomHeaderTitle.toolbarHeight(context, compact: compact),
  automaticallyImplyLeading: false,
  leadingWidth: onMinimize == null ? 0 : 56,
  titleSpacing: compact ? Space.md : Space.xs,
  centerTitle: false,
  title: title,
  leading: onMinimize == null
      ? null
      : Padding(
          padding: const EdgeInsetsDirectional.only(start: Space.xs),
          child: RoomHeaderButton(
            key: const ValueKey('room-header-minimize'),
            kind: RoomHeaderAction.minimize,
            onPressed: onMinimize,
          ),
        ),
  actionsPadding: const EdgeInsetsDirectional.only(end: Space.sm),
  actions: [
    for (var index = 0; index < actions.length; index++) ...[
      if (index > 0) const SizedBox(width: Space.xs),
      actions[index],
    ],
  ],
);

/// Give a short keyboard viewport to the composer and at least a comment row.
bool roomHeaderFitsWithKeyboard(BuildContext context) {
  final inset = MediaQuery.viewInsetsOf(context).bottom;
  return inset == 0 ||
      MediaQuery.sizeOf(context).height - inset >=
          RoomHeaderTitle.toolbarHeight(context) +
              (SadaLayout.stacksForLargeText(context) ? 260 : 184);
}

/// One responsive policy for the live room and its offline preview.
bool roomUsesSplitLayout(BuildContext context) {
  final size = MediaQuery.sizeOf(context);
  return size.width >= SadaBreakpoints.expanded ||
      (size.width >= SadaBreakpoints.medium &&
          size.height <= 500 &&
          !SadaLayout.stacksForLargeText(context));
}

bool roomHeaderShowsInvite(BuildContext context) =>
    MediaQuery.sizeOf(context).width >= 400 &&
    !SadaLayout.stacksForLargeText(context);

/// Keep a title above the conversation unless the keyboard leaves only room
/// for the composer. Role actions move to the dock for either compact case.
bool roomHeaderFitsCompactCue(BuildContext context) =>
    MediaQuery.sizeOf(context).height -
        MediaQuery.viewInsetsOf(context).bottom -
        MediaQuery.viewPaddingOf(context).top >=
    RoomHeaderTitle.toolbarHeight(context, compact: true) +
        MediaQuery.textScalerOf(context).scale(16) * 2 +
        136;

enum RoomHeaderAction { minimize, invite, leave }

class RoomHeaderButton extends StatelessWidget {
  const RoomHeaderButton({
    required this.kind,
    required this.onPressed,
    super.key,
  });

  final RoomHeaderAction kind;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final coral = SadaAccent.coral.colors(colors);
    final l = context.l;
    final (label, icon) = switch (kind) {
      RoomHeaderAction.minimize => (
        l.roomMinimize,
        Icons.keyboard_arrow_down_rounded,
      ),
      RoomHeaderAction.invite => (l.inviteSomeone, Icons.group_add_outlined),
      RoomHeaderAction.leave => (l.roomLeave, Icons.logout_rounded),
    };
    final pressShape = SadaShapes.press(context, rest: SadaShapes.pill);
    final duration = SadaMotion.duration(context, SadaMotion.fast);
    if (kind == RoomHeaderAction.invite &&
        MediaQuery.sizeOf(context).width >= 480 &&
        !SadaLayout.stacksForLargeText(context)) {
      return Center(
        child: Tooltip(
          message: label,
          excludeFromSemantics: true,
          child: FilledButton.tonalIcon(
            onPressed: onPressed,
            icon: Icon(icon, size: 20),
            label: Text(l.roomInviteAction, semanticsLabel: label),
            style: FilledButton.styleFrom(
              minimumSize: const Size(48, 48),
              padding: const EdgeInsets.symmetric(horizontal: Space.md),
              backgroundColor: coral.container,
              foregroundColor: coral.onContainer,
              animationDuration: duration,
            ).copyWith(shape: pressShape),
          ),
        ),
      );
    }
    final style = IconButton.styleFrom(
      backgroundColor: kind == RoomHeaderAction.invite ? coral.container : null,
      foregroundColor: switch (kind) {
        RoomHeaderAction.minimize => colors.primary,
        RoomHeaderAction.invite => coral.onContainer,
        RoomHeaderAction.leave => colors.onSurface,
      },
      minimumSize: const Size.square(Space.xxxxl),
      animationDuration: duration,
    ).copyWith(shape: pressShape);
    return Center(
      child: switch (kind) {
        RoomHeaderAction.invite => IconButton.filledTonal(
          tooltip: label,
          icon: Icon(icon, size: 21),
          onPressed: onPressed,
          style: style,
        ),
        RoomHeaderAction.leave => IconButton.outlined(
          tooltip: label,
          icon: Icon(icon, size: 21),
          onPressed: onPressed,
          style: style.copyWith(
            side: WidgetStatePropertyAll(
              BorderSide(color: colors.outlineVariant),
            ),
          ),
        ),
        _ => IconButton(
          tooltip: label,
          icon: Icon(icon, size: 23),
          onPressed: onPressed,
          style: style,
        ),
      },
    );
  }
}

/// One anchored overflow for room actions, independent of voice controls.
class RoomHeaderMenu extends StatelessWidget {
  const RoomHeaderMenu({required this.actions, super.key});

  final List<SadaMenuAction> actions;

  @override
  Widget build(BuildContext context) {
    final regular = actions.where((action) => !action.destructive);
    final destructive = actions.where((action) => action.destructive);
    PopupMenuItem<VoidCallback> item(SadaMenuAction action) {
      final color = action.destructive && action.onPressed != null
          ? context.colors.error
          : null;
      return PopupMenuItem(
        value: action.onPressed,
        enabled: action.onPressed != null,
        child: Row(
          spacing: Space.sm,
          children: [
            Icon(action.icon, size: 20, color: color),
            Flexible(
              child: Text(action.label, style: TextStyle(color: color)),
            ),
          ],
        ),
      );
    }

    return PopupMenuButton<VoidCallback>(
      tooltip: context.l.roomHeaderActions,
      icon: const Icon(Icons.more_vert),
      style: IconButton.styleFrom(minimumSize: const Size.square(Space.xxxxl))
          .copyWith(shape: SadaShapes.press(context, rest: SadaShapes.pill)),
      position: PopupMenuPosition.under,
      popUpAnimationStyle: AnimationStyle.noAnimation,
      elevation: 0,
      shape: SadaShapes.large.copyWith(
        side: BorderSide(color: context.colors.outlineVariant),
      ),
      color: context.colors.surfaceContainerLowest,
      onSelected: (action) => action(),
      itemBuilder: (context) => [
        ...regular.map(item),
        if (regular.isNotEmpty && destructive.isNotEmpty)
          const PopupMenuDivider(),
        ...destructive.map(item),
      ],
    );
  }
}

/// The room identity shares one compact title stack with its session metadata.
class RoomHeaderTitle extends StatelessWidget {
  const RoomHeaderTitle({
    required this.title,
    required this.language,
    this.count,
    this.status,
    this.connectionAnnouncement,
    this.demo = false,
    this.connected = false,
    this.compact = false,
    super.key,
  });

  final String title, language;
  final int? count;
  final String? status, connectionAnnouncement;
  final bool demo, connected, compact;

  static double toolbarHeight(BuildContext context, {bool compact = false}) {
    final scaler = MediaQuery.textScalerOf(context);
    if (compact) {
      return (scaler.scale(16) * 1.2 + Space.sm).clamp(32.0, double.infinity);
    }
    final titleLines = SadaLayout.stacksForLargeText(context) ? 2 : 1;
    return (scaler.scale(20) * 1.12 * titleLines +
            scaler.scale(12) * 1.4 +
            Space.sm)
        .clamp(56.0, double.infinity);
  }

  @override
  Widget build(BuildContext context) {
    final visibleTitle = compact
        ? [if (demo) context.l.demoPreview else ?status, title].join(' · ')
        : title;
    final inlineCount =
        status == null &&
            MediaQuery.sizeOf(context).width < SadaBreakpoints.extraCompact
        ? count
        : null;
    final metadata = [
      if (demo) context.l.demoPreview,
      languageLabel(context, language),
      if (status case final label?)
        label
      else if (count case final total? when inlineCount == null)
        context.l.roomAttendance(total),
    ].join(' · ');
    final colors = context.colors;
    return Semantics(
      container: true,
      explicitChildNodes: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: Space.xxs,
        children: [
          Semantics(
            header: true,
            label: visibleTitle,
            excludeSemantics: true,
            child: Text(
              visibleTitle,
              maxLines: !compact && SadaLayout.stacksForLargeText(context)
                  ? 2
                  : 1,
              overflow: TextOverflow.ellipsis,
              style: context.text.titleLarge?.copyWith(
                fontSize: compact ? 16 : 20,
                color: colors.onSurface,
                fontWeight: FontWeight.w700,
                height: compact ? 1.2 : 1.12,
              ),
            ),
          ),
          if (connectionAnnouncement != null)
            Semantics(
              key: const ValueKey('room-header-connection-announcement'),
              container: true,
              liveRegion: true,
              label: connectionAnnouncement,
              child: const SizedBox(width: 1, height: 1),
            ),
          if (!compact)
            Row(
              spacing: Space.xs,
              children: [
                if (connected && !demo)
                  Icon(Icons.sensors, size: 14, color: colors.primary),
                Flexible(
                  child: Text(
                    metadata,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.text.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ),
                if (inlineCount case final total?)
                  Semantics(
                    label: context.l.roomAttendance(total),
                    excludeSemantics: true,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      spacing: Space.xxs,
                      children: [
                        Icon(
                          Icons.people_outline,
                          size: 14,
                          color: colors.onSurfaceVariant,
                        ),
                        Text(
                          MaterialLocalizations.of(context)
                              .formatDecimal(total),
                          style: context.text.bodySmall?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

class _RoomContextItem extends StatelessWidget {
  const _RoomContextItem({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Semantics(
    label: label,
    child: ExcludeSemantics(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 18, color: context.colors.onSurfaceVariant),
          const SizedBox(width: Space.xs),
          Flexible(
            child: Text(
              label,
              softWrap: true,
              style: context.text.labelLarge?.copyWith(
                color: context.colors.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

String? distinctRoomTopic(String? value, {String? title}) {
  final topic = value?.trim();
  final normalized = topic?.toLowerCase();
  return topic == null ||
          topic.isEmpty ||
          normalized == defaultRoomTopic.toLowerCase() ||
          normalized == title?.trim().toLowerCase()
      ? null
      : topic;
}

/// A quiet caption, not a second status badge.
class RoomTopicCue extends StatelessWidget {
  const RoomTopicCue(this.topic, {super.key});

  final String topic;

  @override
  Widget build(BuildContext context) => Align(
    alignment: AlignmentDirectional.centerStart,
    child: Tooltip(
      message: topic,
      excludeFromSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: Space.xs),
        child: Text(
          topic,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: context.text.bodySmall?.copyWith(
            color: context.colors.onSurfaceVariant,
          ),
        ),
      ),
    ),
  );
}
