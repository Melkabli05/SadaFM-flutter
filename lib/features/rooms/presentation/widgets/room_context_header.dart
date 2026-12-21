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
  actionsPadding: const EdgeInsetsDirectional.only(end: Space.xs),
  actions: [
    for (var index = 0; index < actions.length; index++) ...[
      if (index > 0) const SizedBox(width: Space.xxs),
      actions[index],
    ],
  ],
);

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
    final ocean = SadaAccent.ocean.colors(colors);
    final coral = SadaAccent.coral.colors(colors);
    final (label, icon, surface, ink, shape) = switch (kind) {
      RoomHeaderAction.minimize => (
        context.l.minimize,
        Icons.keyboard_arrow_down_rounded,
        colors.surfaceContainer,
        ocean.ink,
        SadaShapes.pill,
      ),
      RoomHeaderAction.invite => (
        context.l.inviteSomeone,
        Icons.person_add_alt_1_outlined,
        coral.container,
        coral.onContainer,
        SadaShapes.large,
      ),
      RoomHeaderAction.standings => (
        context.l.roomStandings,
        Icons.leaderboard_outlined,
        colors.surfaceContainer,
        colors.onSurfaceVariant,
        SadaShapes.pill,
      ),
      RoomHeaderAction.leave => (
        context.l.leave,
        Icons.call_end_outlined,
        colors.surfaceContainerHigh,
        colors.onSurfaceVariant,
        SadaShapes.large,
      ),
    };
    return Center(
      child: IconButton.filledTonal(
        tooltip: label,
        onPressed: onPressed,
        icon: Icon(icon, size: 22),
        style: IconButton.styleFrom(
          backgroundColor: surface,
          foregroundColor: ink,
          minimumSize: const Size.square(Space.xxxxl),
          animationDuration: SadaMotion.duration(context, SadaMotion.fast),
        ).copyWith(shape: SadaShapes.press(context, rest: shape)),
      ),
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
    super.key,
  });

  final String title;
  final String language;
  final int count;
  final Widget? status;
  final String? connectionAnnouncement;
  final bool demo;

  static double toolbarHeight(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(context);
    return (scaler.scale(24) * 1.12 + scaler.scale(12) * 1.4 + Space.md)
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
          style: context.text.headlineSmall?.copyWith(
            color: context.colors.onSurface,
            fontWeight: FontWeight.w700,
            height: 1.12,
          ),
        ),
      ),
      status ??
          Text.rich(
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
