import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/room_session_provider.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/rooms/data/demo_avatars.dart';
import 'package:sadafm_mobile/features/rooms/models/room.dart';
import 'package:sadafm_mobile/features/rooms/models/room_session.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_audience_rail.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_speaking_ring.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_session_sheet.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_host_name.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/stage_layout.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_stage_overflow.dart';

class ParticipantStage extends StatefulWidget {
  const ParticipantStage({
    required this.room,
    required this.session,
    this.compact = false,
    this.summaryOnly = false,
    this.allowExpansion = true,
    this.allSpeakers = false,
    super.key,
  });

  final DemoRoom room;
  final RoomSession session;
  final bool compact, summaryOnly, allowExpansion, allSpeakers;

  @override
  State<ParticipantStage> createState() => _ParticipantStageState();
}

class _ParticipantStageState extends State<ParticipantStage> {
  bool showAll = false;

  @override
  Widget build(BuildContext context) {
    final room = widget.room;
    final session = widget.session;
    final speakers = session.speakers;
    final audience = session.listeners;
    final listenerCount = audience.length;
    String decimal(int value) =>
        MaterialLocalizations.of(context).formatDecimal(value);
    final occupancy =
        '${context.l.stage} · ${decimal(speakers.length)}/${decimal(room.maxStageSeats)}';
    final active = session.activePreviewSpeaker;
    if (widget.summaryOnly) {
      final featured = active ?? speakers.firstOrNull;
      return Row(
        key: const ValueKey('preview-room-stage-summary'),
        children: [
          Expanded(
            child: TextButton(
              key: const ValueKey('preview-room-open-stage'),
              onPressed: () =>
                  showPreviewRoomRoster(context, room.id, stage: true),
              style: TextButton.styleFrom(
                padding: const EdgeInsets.all(Space.xs),
                minimumSize: const Size(48, 48),
              ),
              child: Row(
                children: [
                  if (featured != null) ...[
                    ExcludeSemantics(
                      child: RoomSpeakingRing(
                        speaking: featured == active,
                        child: PersonAvatar(
                          featured,
                          radius: 20,
                          imageUrl: demoAvatarFor(featured),
                        ),
                      ),
                    ),
                    const SizedBox(width: Space.sm),
                  ],
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (featured != null)
                          Text(
                            featured == active
                                ? '$featured · ${context.l.speaking}'
                                : featured,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: context.text.roomPersonName,
                          ),
                        Text(
                          '$occupancy · ${context.l.demoPreview}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.text.labelMedium,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (listenerCount > 0)
            TextButton(
              key: const ValueKey('room-listener-count'),
              onPressed: () => showPreviewRoomRoster(context, room.id),
              style: TextButton.styleFrom(
                minimumSize: const Size(48, 48),
                padding: const EdgeInsets.symmetric(horizontal: Space.sm),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.headphones_outlined),
                  const SizedBox(width: Space.xs),
                  Text(
                    decimal(listenerCount),
                    semanticsLabel: '${context.l.listeners}: $listenerCount',
                  ),
                ],
              ),
            ),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: Space.sm,
          runSpacing: Space.xs,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Semantics(
              header: true,
              child: Text(occupancy, style: context.text.roomSectionTitle),
            ),
            if (!widget.allSpeakers)
              DecoratedBox(
                decoration: ShapeDecoration(
                  color: context.colors.surfaceContainerHigh,
                  shape: SadaShapes.pill,
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: Space.sm,
                    vertical: Space.xxs,
                  ),
                  child: Text(
                    context.l.demoPreview,
                    style: context.text.labelSmall?.copyWith(
                      color: context.colors.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: Space.xs),
        LayoutBuilder(
          builder: (context, bounds) {
            final largeText = SadaLayout.stacksForLargeText(context);
            final columns = stageColumnCount(
              bounds.maxWidth,
              speakers.length,
              largeText,
            );
            const spacing = Space.xs;
            final width = (bounds.maxWidth - spacing * (columns - 1)) / columns;
            final previewLimit = widget.compact ? columns : columns * 2;
            final radius = stageAvatarRadius(
              bounds.maxWidth,
              width,
              speakers.length,
            );
            return Column(
              children: [
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: spacing,
                  runSpacing: Space.xs,
                  children: [
                    for (final name in speakers.take(
                      widget.allSpeakers || (showAll && widget.allowExpansion)
                          ? speakers.length
                          : previewLimit,
                    ))
                      SizedBox(
                        width: width,
                        child: _SpeakerTile(
                          key: ValueKey('preview-stage-speaker-$name'),
                          name: name,
                          radius: radius,
                          host: name == room.host,
                          speaking: name == active,
                          muted: name == room.viewer ? session.muted : null,
                          microMicSeconds: name == room.viewer
                              ? session.microMicTurnSeconds
                              : null,
                          moderator:
                              name == room.viewer &&
                              room.canManage &&
                              !room.owned,
                        ),
                      ),
                  ],
                ),
                if (!widget.allSpeakers && speakers.length > previewLimit)
                  RoomStageOverflow(
                    key: const ValueKey('preview-toggle-speakers'),
                    hiddenCount: speakers.length - previewLimit,
                    expanded: showAll,
                    activeName: speakers.skip(previewLimit).contains(active)
                        ? active
                        : null,
                    onPressed: () {
                      if (widget.allowExpansion) {
                        setState(() => showAll = !showAll);
                      } else {
                        showPreviewRoomRoster(context, room.id, stage: true);
                      }
                    },
                  ),
              ],
            );
          },
        ),
        if (!widget.allSpeakers && listenerCount > 0)
          RoomAudienceRail(
            count: listenerCount,
            avatarCount: audience.length,
            onViewAll: () => showPreviewRoomRoster(context, room.id),
            avatarBuilder: (context, index) => RoomAudienceAvatar(
              name: audience[index],
              imageUrl: demoAvatarFor(audience[index]),
            ),
          ),
      ],
    );
  }
}

/// Local fixture roster; never calls the authenticated room API.
Future<void> showPreviewRoomRoster(
  BuildContext context,
  String roomId, {
  bool stage = false,
}) => showRoomContentSheet<void>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  shape: SadaShapes.sheet,
  builder: (context) => Consumer(
    builder: (context, ref, _) {
      final session = ref.watch(roomSessionProvider);
      final room = session.room;
      ref.listen(roomSessionProvider.select((value) => value.room?.id), (
        _,
        next,
      ) {
        if (next == roomId) return;
        final route = ModalRoute.of(context);
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (route != null && route.isActive) {
            route.navigator?.removeRoute(route);
          }
        });
      });
      if (room == null || room.id != roomId) return const SizedBox.shrink();
      return FractionallySizedBox(
        heightFactor: roomSheetScrollController(context) == null ? .82 : 1,
        child: SafeArea(
          top: false,
          child: ListView(
            controller: roomSheetScrollController(context),
            padding: const EdgeInsets.symmetric(horizontal: Space.md),
            children: [
              if (stage)
                ParticipantStage(
                  room: room,
                  session: session,
                  allSpeakers: true,
                  allowExpansion: false,
                )
              else ...[
                Semantics(
                  header: true,
                  child: Padding(
                    padding: const EdgeInsets.all(Space.sm),
                    child: Text(
                      context.l.listeners,
                      style: context.text.roomSheetTitle,
                    ),
                  ),
                ),
                for (final name in session.listeners)
                  ListTile(
                    leading: ExcludeSemantics(
                      child: PersonAvatar(
                        name,
                        radius: 18,
                        imageUrl: demoAvatarFor(name),
                      ),
                    ),
                    title: Text(name),
                    titleTextStyle: context.text.bodyMedium,
                    subtitleTextStyle: context.text.bodySmall,
                    subtitle: name == room.host
                        ? Text(context.l.host)
                        : name == room.viewer && room.canManage
                        ? Text(context.l.moderatorRole)
                        : null,
                  ),
              ],
            ],
          ),
        ),
      );
    },
  ),
);

class _SpeakerTile extends StatelessWidget {
  const _SpeakerTile({
    required this.name,
    required this.radius,
    required this.host,
    required this.moderator,
    required this.muted,
    required this.speaking,
    this.microMicSeconds,
    super.key,
  });

  final String name;
  final double radius;
  final bool host, moderator, speaking;
  final bool? muted;
  final int? microMicSeconds;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    label: [
      name,
      if (host) context.l.host else if (moderator) context.l.moderatorRole,
      if (muted == true)
        context.l.micOff
      else if (speaking)
        context.l.speaking
      else if (muted == false)
        context.l.micOn,
      if (microMicSeconds case final seconds?)
        context.l.microMicSecondsLeft(seconds),
    ].join(', '),
    child: ExcludeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: Space.xs),
        child: Column(
          children: [
            RoomSpeakerAvatar(
              speaking: speaking,
              muted: muted,
              seconds: microMicSeconds,
              avatar: PersonAvatar(
                name,
                radius: radius,
                imageUrl: demoAvatarFor(name),
              ),
            ),
            const SizedBox(height: Space.xs),
            if (host)
              RoomHostName(name)
            else
              Text(
                name,
                style: context.text.roomPersonName,
                textAlign: TextAlign.center,
                maxLines: SadaLayout.stacksForLargeText(context) ? 2 : 1,
                overflow: TextOverflow.ellipsis,
              ),
            if (moderator && !host)
              Text(
                context.l.moderatorRole,
                style: context.text.labelSmall?.copyWith(
                  color: context.colors.primary,
                ),
                textAlign: TextAlign.center,
              ),
          ],
        ),
      ),
    ),
  );
}
