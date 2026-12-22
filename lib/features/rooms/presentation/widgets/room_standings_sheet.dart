import 'package:material_ui/material_ui.dart';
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
}) async {
  final joined = voice.joined;
  if (joined == null || joined.standings.isEmpty) return;
  final wide = SadaLayout.windowMode(context) != SadaWindowMode.compact;
  final chooseNext = await showRoomSessionSheet<bool>(
    context: context,
    voice: voice,
    asDialog: wide,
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
  });

  final LiveVoice voice;
  final String roomId, currentUserId;
  final bool quizResults;

  @override
  Widget build(BuildContext context) => DefaultTabController(
    length: RoomStandingMode.values.length,
    initialIndex: quizResults
        ? RoomStandingMode.quiz.index
        : RoomStandingMode.overall.index,
    child: ListenableBuilder(
      listenable: voice,
      builder: (context, _) {
        final room = voice.joined;
        if (room == null || voice.roomId != roomId || room.room.id != roomId) {
          return const SizedBox.shrink();
        }
        final standings = room.standings;
        final names = {
          for (final person in [...room.speakers, ...room.audience])
            person.id: person.name ?? person.username,
        };
        return Column(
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
                    icon: _modeIcon(
                      quizResults
                          ? RoomStandingMode.quiz
                          : RoomStandingMode.overall,
                    ),
                    accent: quizResults
                        ? SadaAccent.lavender
                        : SadaAccent.ocean,
                  ),
                  const SizedBox(width: Space.sm),
                  Expanded(
                    child: Text(
                      quizResults
                          ? context.l.roomQuizStandings
                          : context.l.roomStandings,
                      style: context.text.roomSheetTitle,
                    ),
                  ),
                  IconButton(
                    tooltip: context.l.close,
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            TabBar(
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: Space.sm,
              ),
              labelPadding: const EdgeInsetsDirectional.symmetric(
                horizontal: Space.md,
              ),
              indicatorSize: TabBarIndicatorSize.tab,
              indicatorPadding: const EdgeInsets.all(Space.xs),
              indicator: ShapeDecoration(
                shape: SadaShapes.large,
                color: context.colors.primaryContainer,
              ),
              labelColor: context.colors.onPrimaryContainer,
              unselectedLabelColor: context.colors.onSurfaceVariant,
              dividerColor: context.colors.outlineVariant,
              tabs: [
                for (final mode in RoomStandingMode.values)
                  Tab(
                    icon: Icon(_modeIcon(mode), size: 18),
                    text: _modeLabel(context, mode),
                    iconMargin: const EdgeInsets.only(bottom: Space.xs),
                  ),
              ],
            ),
            Expanded(
              child: TabBarView(
                children: [
                  for (final mode in RoomStandingMode.values)
                    _StandingRows(
                      key: PageStorageKey(mode),
                      standings: standings.forMode(mode),
                      names: names,
                      currentUserId: currentUserId,
                      stale: !voice.fresh,
                    ),
                ],
              ),
            ),
            if (quizResults && _canChooseNextGame(voice, roomId, room)) ...[
              const Divider(height: 1),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: Space.lg,
                  vertical: Space.sm,
                ),
                child: FilledButton.icon(
                  key: const ValueKey('room-next-game'),
                  onPressed: () {
                    final current = voice.joined;
                    if (current != null &&
                        _canChooseNextGame(voice, roomId, current)) {
                      Navigator.of(context).pop(true);
                    }
                  },
                  icon: const Icon(Icons.sports_esports_outlined),
                  label: Text(context.l.roomChooseNextGame),
                ),
              ),
            ],
          ],
        );
      },
    ),
  );
}

class _StandingRows extends StatelessWidget {
  const _StandingRows({
    super.key,
    required this.standings,
    required this.names,
    required this.currentUserId,
    required this.stale,
  });

  final List<RoomStanding> standings;
  final Map<String, String?> names;
  final String currentUserId;
  final bool stale;

  @override
  Widget build(BuildContext context) => ListView.builder(
    padding: const EdgeInsets.all(Space.lg),
    itemCount: (stale ? 1 : 0) + (standings.isEmpty ? 1 : standings.length),
    itemBuilder: (context, index) {
      if (stale && index == 0) {
        return Padding(
          padding: const EdgeInsets.only(bottom: Space.md),
          child: Text(context.l.roomStandingsStale),
        );
      }
      if (standings.isEmpty) {
        return EmptyContent(
          icon: Icons.emoji_events_outlined,
          text: context.l.roomStandingsEmpty,
        );
      }
      final entry = standings[index - (stale ? 1 : 0)];
      final isMe = entry.userId == currentUserId;
      final ink = isMe
          ? context.colors.onPrimaryContainer
          : context.colors.onSurface;
      return Padding(
        key: ValueKey(entry.userId),
        padding: const EdgeInsets.only(bottom: Space.xs),
        child: Material(
          color: isMe
              ? context.colors.primaryContainer
              : context.colors.surfaceContainer,
          shape: SadaShapes.large,
          child: ListTile(
            textColor: ink,
            title: Text(
              isMe
                  ? context.l.you
                  : names[entry.userId] ?? context.l.participant,
            ),
            subtitle: Text(context.l.roomStandingPoints(entry.points)),
            leading: Text(
              context.l.roomStandingRank(entry.rank),
              style: context.text.roomSectionTitle?.copyWith(color: ink),
            ),
          ),
        ),
      );
    },
  );
}
