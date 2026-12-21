import 'package:material_ui/material_ui.dart';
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
  required VoidCallback onMinimize,
  required List<Widget> actions,
}) => AppBar(
  toolbarHeight: RoomHeaderTitle.toolbarHeight(context),
  leadingWidth: 56,
  titleSpacing: Space.xs,
  centerTitle: false,
  title: title,
  leading: Padding(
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

bool roomHeaderShowsStandings(BuildContext context) =>
    MediaQuery.sizeOf(context).width >= 420 &&
    !SadaLayout.stacksForLargeText(context);

enum RoomHeaderAction { minimize, invite, standings, leave }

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
        Icons.vertical_align_bottom_rounded,
      ),
      RoomHeaderAction.invite => (l.inviteSomeone, Icons.group_add_outlined),
      RoomHeaderAction.standings => (
        l.roomStandings,
        Icons.leaderboard_outlined,
      ),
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
        RoomHeaderAction.standings => colors.onSurfaceVariant,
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

/// Room management stays above the stage, separate from the mic and composer.
class RoomHostMenu extends StatelessWidget {
  const RoomHostMenu({
    required this.onSettings,
    required this.onLeave,
    required this.onEnd,
    this.enabled = true,
    super.key,
  });

  final VoidCallback? onSettings, onEnd;
  final VoidCallback onLeave;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    PopupMenuItem<VoidCallback> item(
      String label,
      IconData icon,
      VoidCallback? callback, {
      Color? color,
    }) => PopupMenuItem(
      value: callback,
      enabled: callback != null,
      child: Row(
        spacing: Space.sm,
        children: [
          Icon(icon, size: 20, color: color),
          Flexible(
            child: Text(label, style: TextStyle(color: color)),
          ),
        ],
      ),
    );
    return PopupMenuButton<VoidCallback>(
      tooltip: l.moreActions,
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
      enabled: enabled,
      onSelected: (action) => action(),
      itemBuilder: (context) => [
        item(l.roomSettings, Icons.tune, onSettings),
        item(l.roomLeave, Icons.logout_rounded, onLeave),
        const PopupMenuDivider(),
        item(
          l.endRoomForEveryone,
          Icons.power_settings_new,
          onEnd,
          color: onEnd == null ? null : context.colors.error,
        ),
      ],
    );
  }
}

/// The room identity shares one compact title stack with its session metadata.
class RoomHeaderTitle extends StatelessWidget {
  const RoomHeaderTitle({
    required this.title,
    required this.language,
    required this.count,
    this.status,
    this.connectionAnnouncement,
    this.demo = false,
    this.connected = false,
    super.key,
  });

  final String title;
  final String language;
  final int count;
  final Widget? status;
  final String? connectionAnnouncement;
  final bool demo, connected;

  static double toolbarHeight(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(context);
    return (scaler.scale(20) * 1.12 + scaler.scale(12) * 1.4 + Space.sm)
        .clamp(56.0, double.infinity)
        .toDouble();
  }

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: Space.xxs,
    children: [
      Semantics(
        header: true,
        container: true,
        label: connectionAnnouncement ?? title,
        liveRegion: connectionAnnouncement != null,
        excludeSemantics: true,
        child: Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: context.text.titleLarge?.copyWith(
            fontSize: 20,
            color: context.colors.onSurface,
            fontWeight: FontWeight.w700,
            height: 1.12,
          ),
        ),
      ),
      status ??
          Row(
            children: [
              if (connected) ...[
                Icon(Icons.sensors, size: 14, color: context.colors.primary),
                const SizedBox(width: Space.xs),
              ],
              Flexible(
                child: Text.rich(
                  TextSpan(
                    children: [
                      if (demo)
                        TextSpan(
                          text: '${context.l.demoPreview} · ',
                          semanticsLabel: '${context.l.demo}. ',
                        ),
                      TextSpan(
                        text: languageLabel(context, language),
                        style: TextStyle(
                          color: context.colors.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const TextSpan(text: ' · '),
                      TextSpan(text: context.l.roomAttendance(count)),
                    ],
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.text.bodySmall?.copyWith(
                    color: context.colors.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
    ],
  );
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

String? distinctRoomTopic(String? value) {
  final topic = value?.trim();
  return topic == null ||
          topic.isEmpty ||
          topic.toLowerCase() == defaultRoomTopic.toLowerCase()
      ? null
      : topic;
}

// Keep a meaningful topic separate from language and attendance.
class RoomTopicCue extends StatelessWidget {
  const RoomTopicCue(this.topic, {super.key});

  final String topic;

  @override
  Widget build(BuildContext context) => Align(
    alignment: AlignmentDirectional.centerStart,
    child: DecoratedBox(
      decoration: ShapeDecoration(
        color: context.colors.surfaceContainer,
        shape: SadaShapes.large,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: Space.md,
          vertical: Space.xs,
        ),
        child: Text(
          topic,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: context.text.labelLarge?.copyWith(
            color: context.colors.onSurfaceVariant,
          ),
        ),
      ),
    ),
  );
}
