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
import 'package:sadafm_mobile/features/rooms/presentation/widgets/stage_layout.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_stage_overflow.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_stage_speaker_tile.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_game_stage_rail.dart';

class ParticipantStage extends StatefulWidget {
  const ParticipantStage({
    required this.room,
    required this.session,
    this.compact = false,
    this.summaryOnly = false,
    this.allowExpansion = true,
    this.allSpeakers = false,
    this.gameMode = false,
    super.key,
  });

  final DemoRoom room;
  final RoomSession session;
  final bool compact, summaryOnly, allowExpansion, allSpeakers, gameMode;

  @override
  State<ParticipantStage> createState() => _ParticipantStageState();
}

class _ParticipantStageState extends State<ParticipantStage> {
  bool showAll = false;

  @override
  void didUpdateWidget(covariant ParticipantStage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.room.id != widget.room.id) showAll = false;
  }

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
    if (widget.gameMode) {
      return RoomGameStageRail(
        preview: true,
        people: [
          for (final name in speakers)
            RoomGameStagePerson(
              id: name,
              name: name,
              host: name == room.host,
              moderator: name == room.viewer && room.canManage && !room.owned,
              speaking: name == active,
              muted: name == room.viewer ? session.muted : null,
              imageUrl: demoAvatarFor(name),
              seconds: name == room.viewer ? session.microMicTurnSeconds : null,
            ),
        ],
        capacity: room.maxStageSeats,
        audienceCount: listenerCount,
        onStage: () => showPreviewRoomRoster(context, room.id, stage: true),
        onAudience: () => showPreviewRoomRoster(context, room.id),
      );
    }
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
            final metrics = stageTileMetrics(
              bounds.maxWidth,
              speakers.length,
              largeText,
              compact: widget.compact,
            );
            const spacing = Space.xs;
            final previewLimit = metrics.previewLimit;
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
                        width: metrics.width,
                        child: RoomStageSpeakerTile(
                          key: ValueKey('preview-stage-speaker-$name'),
                          name: name,
                          radius: metrics.radius,
                          host: name == room.host,
                          speaking: name == active,
                          muted: name == room.viewer ? session.muted : null,
                          imageUrl: demoAvatarFor(name),
                          seconds: name == room.viewer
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
}) => showPreviewRoomContentSheet<void>(
  context: context,
  roomId: roomId,
  builder: (context) => Consumer(
    builder: (context, ref, _) {
      final session = ref.watch(roomSessionProvider);
      final room = session.room;
      if (room == null || room.id != roomId) return const SizedBox.shrink();
      if (!stage) return _PreviewAudienceList(room: room, session: session);
      return FractionallySizedBox(
        heightFactor: roomSheetScrollController(context) == null ? .82 : 1,
        child: SafeArea(
          top: false,
          child: ListView(
            controller: roomSheetScrollController(context),
            padding: const EdgeInsets.symmetric(horizontal: Space.md),
            children: [
              ParticipantStage(
                room: room,
                session: session,
                allSpeakers: true,
                allowExpansion: false,
              ),
            ],
          ),
        ),
      );
    },
  ),
);

/// Complete local roster; same searchable, keyboard-aware list pattern as
/// the authenticated audience. No network calls or simulated moderation.
class _PreviewAudienceList extends StatefulWidget {
  const _PreviewAudienceList({required this.room, required this.session});

  final DemoRoom room;
  final RoomSession session;

  @override
  State<_PreviewAudienceList> createState() => _PreviewAudienceListState();
}

class _PreviewAudienceListState extends State<_PreviewAudienceList> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final room = widget.room;
    final listeners = widget.session.listeners;
    final query = _search.text.trim().toLowerCase();
    final visible = listeners
        .where((name) => name.toLowerCase().contains(query))
        .toList();
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final availableHeight =
        MediaQuery.sizeOf(context).height - bottomInset - 24;
    return SafeArea(
      top: false,
      child: LayoutBuilder(
        builder: (context, bounds) => Padding(
          padding: EdgeInsets.only(
            bottom: bounds.maxHeight <= availableHeight + 24 ? 0 : bottomInset,
          ),
          child: Center(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: SizedBox(
                height: (availableHeight * .86).clamp(0.0, 720.0).toDouble(),
                child: ListView.builder(
                  controller: roomSheetScrollController(context),
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.symmetric(horizontal: Space.md),
                  itemCount: 2 + (visible.isEmpty ? 1 : visible.length),
                  itemBuilder: (context, index) {
                    if (index == 0) {
                      return Semantics(
                        header: true,
                        child: Padding(
                          padding: const EdgeInsets.all(Space.sm),
                          child: Text(
                            context.l.listeners,
                            style: context.text.roomSheetTitle,
                          ),
                        ),
                      );
                    }
                    if (index == 1) {
                      return TextFormField(
                        key: const ValueKey('preview-audience-search'),
                        controller: _search,
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(
                          labelText: context.l.roomSearchListeners,
                          prefixIcon: const Icon(Icons.search),
                          suffixIcon: query.isEmpty
                              ? null
                              : IconButton(
                                  tooltip: context.l.clearSearch,
                                  onPressed: () => setState(_search.clear),
                                  icon: const Icon(Icons.close),
                                ),
                        ),
                      );
                    }
                    if (visible.isEmpty) {
                      return EmptyContent(
                        icon: Icons.groups_outlined,
                        text: query.isEmpty
                            ? context.l.noListeners
                            : context.l.roomMentionNoMatches,
                      );
                    }
                    final name = visible[index - 2];
                    return ListTile(
                      key: ValueKey('preview-audience-member-$name'),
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
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
