import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/room_session_provider.dart';
import 'package:sadafm_mobile/features/rooms/data/demo_avatars.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/engagements/presentation/widgets/activity_appearance.dart';
import 'package:sadafm_mobile/features/engagements/presentation/widgets/activity_editor.dart';
import 'package:sadafm_mobile/features/rooms/models/joined_room.dart';
import 'package:sadafm_mobile/features/rooms/models/room_standings.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/live_voice_provider.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_session_sheet.dart';

/// Displays standings from the existing room snapshot, without reconnecting.
/// The completed-quiz entry can hand off to the existing game picker.
Future<void> showRoomStandings(
  BuildContext context,
  LiveVoice voice,
  String currentUserId, {
  bool quizResults = false,
  RoomStandingMode? mode,
}) async {
  final joined = voice.joined;
  if (joined == null || joined.standings.isEmpty) return;
  final wide = SadaLayout.windowMode(context) != SadaWindowMode.compact;
  final chooseNext = await showRoomSessionSheet<bool>(
    context: context,
    voice: voice,
    asDialog: wide,
    adaptiveSheet: !wide,
    isScrollControlled: true,
    showDragHandle: !wide,
    builder: (context) {
      final content = SizedBox(
        width: SadaBreakpoints.modalMaxWidth,
        height: MediaQuery.sizeOf(context).height * .78,
        child: _RoomStandings(
          voice: voice,
          roomId: joined.room.id,
          currentUserId: currentUserId,
          quizResults: quizResults,
          initialMode:
              mode ??
              (quizResults ? RoomStandingMode.quiz : RoomStandingMode.overall),
        ),
      );
      return wide
          ? Dialog(child: content)
          : SafeArea(top: false, child: content);
    },
  );
  final current = voice.joined;
  if (chooseNext == true &&
      context.mounted &&
      current != null &&
      _canChooseNextGame(voice, joined.room.id, current)) {
    await showRoomActivityPicker(context, voice, current);
  }
}

bool _canChooseNextGame(LiveVoice voice, String roomId, JoinedRoom room) =>
    voice.roomId == roomId &&
    room.room.id == roomId &&
    voice.connected &&
    voice.fresh &&
    !voice.busy &&
    room.isHost &&
    room.activity == null;

String _modeLabel(BuildContext context, RoomStandingMode mode) =>
    switch (mode) {
      RoomStandingMode.overall => context.l.all,
      RoomStandingMode.quiz => context.l.quiz,
      RoomStandingMode.word => context.l.wordClue,
      RoomStandingMode.truths => context.l.twoTruths,
      RoomStandingMode.story => context.l.storyChain,
    };

IconData _modeIcon(RoomStandingMode mode) => switch (mode) {
  RoomStandingMode.overall => Icons.emoji_events_outlined,
  RoomStandingMode.quiz => activityIcon('QUIZ_ROUND'),
  RoomStandingMode.word => activityIcon('WORD_CHALLENGE'),
  RoomStandingMode.truths => activityIcon('TWO_TRUTHS'),
  RoomStandingMode.story => activityIcon('FINISH_SENTENCE'),
};

class _RoomStandings extends StatelessWidget {
  const _RoomStandings({
    required this.voice,
    required this.roomId,
    required this.currentUserId,
    required this.quizResults,
    required this.initialMode,
  });

  final LiveVoice voice;
  final String roomId, currentUserId;
  final bool quizResults;
  final RoomStandingMode initialMode;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: voice,
    builder: (context, _) {
      final room = voice.joined;
      if (room == null || voice.roomId != roomId || room.room.id != roomId) {
        return const SizedBox.shrink();
      }
      return RoomStandingsView(
        initialMode: initialMode,
        standings: room.standings,
        people: {
          for (final person in [...room.speakers, ...room.audience])
            person.id: person,
        },
        currentUserId: currentUserId,
        stale: !voice.fresh,
        quizResults: quizResults,
        onNext: quizResults && _canChooseNextGame(voice, roomId, room)
            ? () {
                final current = voice.joined;
                if (current != null &&
                    _canChooseNextGame(voice, roomId, current)) {
                  Navigator.of(context).pop(true);
                }
              }
            : null,
      );
    },
  );
}

Future<void> showPreviewStandings(
  BuildContext context,
  String roomId,
  RoomStandingMode mode,
) async {
  final wide = SadaLayout.windowMode(context) != SadaWindowMode.compact;
  await showPreviewRoomContentSheet<void>(
    context: context,
    roomId: roomId,
    wideDialog: wide,
    builder: (context) => Consumer(
      builder: (context, ref, _) {
        final session = ref.watch(roomSessionProvider);
        final room = session.room;
        if (room == null || room.id != roomId) return const SizedBox.shrink();
        return SizedBox(
          width: SadaBreakpoints.modalMaxWidth,
          height: MediaQuery.sizeOf(context).height * .78,
          child: RoomStandingsView(
            initialMode: mode,
            standings: session.previewStandings,
            people: {
              for (final name in {...session.speakers, ...session.listeners})
                name: RoomSpeaker(name, name, demoAvatarFor(name)),
            },
            currentUserId: room.viewer,
            stale: false,
            demo: true,
          ),
        );
      },
    ),
  );
}

/// A single ranking surface for the actual live snapshot and offline preview.
class RoomStandingsView extends StatelessWidget {
  const RoomStandingsView({
    super.key,
    required this.initialMode,
    required this.standings,
    required this.people,
    required this.currentUserId,
    required this.stale,
    this.quizResults = false,
    this.demo = false,
    this.onNext,
  });

  final RoomStandingMode initialMode;
  final RoomStandings standings;
  final Map<String, RoomSpeaker> people;
  final String currentUserId;
  final bool stale, quizResults, demo;
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context) => DefaultTabController(
    length: RoomStandingMode.values.length,
    initialIndex: initialMode.index,
    animationDuration: SadaMotion.duration(context, SadaMotion.standard),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(
            Space.lg,
            Space.sm,
            Space.sm,
            Space.sm,
          ),
          child: Row(
            children: [
              SadaAccentIcon(
                icon: _modeIcon(initialMode),
                accent: _modeAccent(initialMode),
              ),
              const SizedBox(width: Space.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      quizResults
                          ? context.l.roomQuizStandings
                          : context.l.roomStandings,
                      style: context.text.roomSheetTitle,
                    ),
                    if (demo)
                      Text(
                        context.l.activityDemo,
                        style: context.text.labelSmall,
                      ),
                  ],
                ),
              ),
              if (Theme.of(context).platform != TargetPlatform.iOS ||
                  SadaLayout.windowMode(context) != SadaWindowMode.compact)
                IconButton(
                  tooltip: context.l.close,
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.of(context).pop(),
                ),
            ],
          ),
        ),
        TabBar.secondary(
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          padding: const EdgeInsetsDirectional.symmetric(horizontal: Space.sm),
          labelPadding: const EdgeInsetsDirectional.symmetric(
            horizontal: Space.md,
          ),
          tabs: [
            for (final mode in RoomStandingMode.values)
              Tab(text: _modeLabel(context, mode)),
          ],
        ),
        Expanded(
          child: TabBarView(
            children: [
              for (final mode in RoomStandingMode.values)
                _StandingRows(
                  key: PageStorageKey(mode),
                  mode: mode,
                  standings: standings.forMode(mode),
                  people: people,
                  currentUserId: currentUserId,
                  stale: stale,
                ),
            ],
          ),
        ),
        if (onNext != null) ...[
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: Space.lg,
              vertical: Space.sm,
            ),
            child: FilledButton.icon(
              key: const ValueKey('room-next-game'),
              onPressed: onNext,
              icon: const Icon(Icons.sports_esports_outlined),
              label: Text(context.l.roomChooseNextGame),
            ),
          ),
        ],
      ],
    ),
  );
}

SadaAccent _modeAccent(RoomStandingMode mode) => switch (mode) {
  RoomStandingMode.overall => SadaAccent.ocean,
  RoomStandingMode.quiz => activityAccent('QUIZ_ROUND'),
  RoomStandingMode.word => activityAccent('WORD_CHALLENGE'),
  RoomStandingMode.truths => activityAccent('TWO_TRUTHS'),
  RoomStandingMode.story => activityAccent('FINISH_SENTENCE'),
};

class _StandingRows extends StatelessWidget {
  const _StandingRows({
    super.key,
    required this.mode,
    required this.standings,
    required this.people,
    required this.currentUserId,
    required this.stale,
  });
  final RoomStandingMode mode;
  final List<RoomStanding> standings;
  final Map<String, RoomSpeaker> people;
  final String currentUserId;
  final bool stale;

  String _name(BuildContext context, RoomStanding entry) =>
      entry.userId == currentUserId
      ? context.l.you
      : people[entry.userId]?.name ??
            people[entry.userId]?.username ??
            context.l.participant;

  @override
  Widget build(BuildContext context) {
    final top = standings.take(3).toList();
    final personal = standings
        .where((entry) => entry.userId == currentUserId)
        .firstOrNull;
    final showPersonal = personal != null && !top.contains(personal);
    final tone = _modeAccent(mode).colors(context.colors);
    final remaining = standings
        .skip(top.length)
        .where((entry) => !showPersonal || entry != personal)
        .toList();
    Widget tile(RoomStanding entry) {
      final me = entry.userId == currentUserId;
      final name = _name(context, entry);
      return Card.filled(
        key: ValueKey(entry.userId),
        margin: const EdgeInsets.only(bottom: Space.xs),
        color: me ? tone.container : context.colors.surfaceContainerLow,
        shape: SadaShapes.large,
        child: ListTile(
          textColor: me ? tone.onContainer : context.colors.onSurface,
          leading: PersonAvatar(
            name,
            radius: 20,
            imageUrl: people[entry.userId]?.avatarUrl,
          ),
          title: Text(name),
          subtitle: Text(context.l.roomStandingRank(entry.rank)),
          trailing: Text(
            context.l.roomStandingPoints(entry.points),
            style: context.text.labelLarge,
          ),
        ),
      );
    }

    Widget podium(RoomStanding entry) {
      final name = _name(context, entry);
      final isMe = entry.userId == currentUserId;
      return Card.filled(
        key: ValueKey(entry.userId),
        margin: EdgeInsets.zero,
        color: entry.rank == 1 || isMe
            ? tone.container
            : context.colors.surfaceContainer,
        shape: SadaShapes.expressiveSurface,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            vertical: Space.md,
            horizontal: Space.xs,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: Space.xs,
            children: [
              Icon(
                entry.rank == 1
                    ? Icons.emoji_events_rounded
                    : Icons.military_tech_outlined,
                size: 20,
                color: tone.onContainer,
              ),
              PersonAvatar(
                name,
                radius: entry.rank == 1 ? 25 : 20,
                imageUrl: people[entry.userId]?.avatarUrl,
              ),
              Text(
                name,
                style: context.text.labelLarge,
                overflow: TextOverflow.ellipsis,
                maxLines: 1,
              ),
              Text(
                context.l.roomStandingPoints(entry.points),
                style: context.text.titleSmall,
              ),
              Text(
                context.l.roomStandingRank(entry.rank),
                style: context.text.labelSmall,
              ),
            ],
          ),
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, bounds) {
        final grid =
            bounds.maxWidth >= 300 && !SadaLayout.stacksForLargeText(context);
        final slots = top.length == 3 ? [top[1], top[0], top[2]] : top;
        return ListView(
          padding: const EdgeInsets.all(Space.md),
          children: [
            if (stale)
              Padding(
                padding: const EdgeInsets.only(bottom: Space.md),
                child: Text(context.l.roomStandingsStale),
              ),
            if (standings.isEmpty)
              EmptyContent(
                icon: Icons.emoji_events_outlined,
                text: context.l.roomStandingsEmpty,
              )
            else ...[
              if (showPersonal) tile(personal),
              if (grid)
                Row(
                  key: const ValueKey('room-standings-podium'),
                  crossAxisAlignment: CrossAxisAlignment.end,
                  spacing: Space.xs,
                  children: [
                    for (final entry in slots) Expanded(child: podium(entry)),
                  ],
                )
              else
                for (final entry in top) tile(entry),
              const SizedBox(height: Space.sm),
              for (final entry in remaining) tile(entry),
            ],
          ],
        );
      },
    );
  }
}
