import 'package:sadafm_mobile/design_system/loading_indicator.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_session_sheet.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_mention_controller.dart';

import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/rooms/models/joined_room.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/live_voice_provider.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_member_actions.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_member_details.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_participant_tile.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_participant_quick_sheet.dart';

class RoomAudienceSheet extends StatefulWidget {
  const RoomAudienceSheet({
    required this.voice,
    required this.room,
    required this.currentUserId,
    required this.imageOrigin,
    this.pickingMention = false,
    this.initialQuery = '',
    super.key,
  });

  final LiveVoice voice;
  final JoinedRoom room;
  final String currentUserId;
  final Uri? imageOrigin;
  final bool pickingMention;
  final String initialQuery;

  @override
  State<RoomAudienceSheet> createState() => _RoomAudienceSheetState();
}

class _RoomAudienceSheetState extends State<RoomAudienceSheet> {
  late final List<RoomSpeaker> _audienceMembers;
  late bool _hasMoreMembers;
  String? _nextCursor;
  String? _failedCursor;
  Object? _loadError;
  bool _isLoading = false;
  late String _query = widget.initialQuery;

  @override
  void initState() {
    super.initState();
    _audienceMembers = [...widget.room.audience];
    _hasMoreMembers = widget.room.hasMoreAudience;
    _nextCursor = widget.room.nextAudienceCursor;
    if (_audienceMembers.isEmpty && widget.room.audienceCount > 0) {
      unawaited(_loadPage(null));
    }
  }

  Future<void> _loadPage(String? cursor) async {
    if (_isLoading) return;
    setState(() {
      _isLoading = true;
      _loadError = null;
      _failedCursor = cursor;
    });

    try {
      final response = await widget.voice.api.audience(
        widget.room.room.id,
        cursor: cursor,
      );
      final page = RoomAudiencePage.fromJson(
        response.data as Map<String, dynamic>,
      );
      if (!mounted) return;

      setState(() {
        final knownMemberIds = _audienceMembers
            .map((member) => member.id)
            .toSet();
        _audienceMembers.addAll(
          page.audiencePreview.where((member) => knownMemberIds.add(member.id)),
        );
        _hasMoreMembers = page.hasMoreAudience && page.nextCursor != null;
        _nextCursor = page.nextCursor;
        _failedCursor = null;
      });
    } catch (error) {
      if (mounted) setState(() => _loadError = error);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final availableHeight =
        MediaQuery.sizeOf(context).height -
        MediaQuery.viewInsetsOf(context).bottom -
        24;
    final sheetHeight = (availableHeight * .86).clamp(240.0, 720.0).toDouble();

    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.only(
          bottom: widget.pickingMention
              ? MediaQuery.viewInsetsOf(context).bottom
              : 0,
        ),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: SizedBox(
              height: sheetHeight,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 20, 24, 12),
                    child: Text(
                      widget.pickingMention
                          ? context.l.roomMentionParticipant
                          : context.l.listeners,
                      style: context.text.roomSheetTitle,
                    ),
                  ),
                  if (widget.pickingMention)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
                      child: TextFormField(
                        initialValue: _query,
                        onChanged: (value) => setState(() => _query = value),
                        decoration: InputDecoration(
                          labelText: context.l.roomMentionSearchListeners,
                        ),
                      ),
                    ),
                  Expanded(child: _buildAudienceList(context)),
                  if (_loadError != null) _buildLoadError(context),
                  if (_loadError != null || _hasMoreMembers)
                    _buildPaginationControl(context),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAudienceList(BuildContext context) {
    final query = _query.trim().toLowerCase();
    final visible = !widget.pickingMention
        ? _audienceMembers
        : _audienceMembers
              .where(
                (member) =>
                    member.id != widget.currentUserId &&
                    roomMentionName(member).isNotEmpty &&
                    (roomMentionName(member).toLowerCase().contains(query) ||
                        (member.name?.toLowerCase().contains(query) ?? false)),
              )
              .toList();
    if (visible.isEmpty && _isLoading) {
      return const Center(child: SadaLoadingIndicator(showLabel: true));
    }
    if (visible.isEmpty && _loadError == null) {
      return EmptyContent(
        icon: Icons.groups_outlined,
        text: widget.pickingMention
            ? context.l.roomMentionNoMatches
            : context.l.noListeners,
      );
    }

    return ListView.builder(
      controller: roomSheetScrollController(context),
      itemCount: visible.length,
      itemBuilder: (context, index) {
        final member = visible[index];
        return RoomParticipantTile(
          key: ValueKey('room-audience-member-${member.id}'),
          participant: member,
          imageOrigin: widget.imageOrigin,
          subtitle: roomMemberNativeLanguageSubtitle(context, member),
          onTap: widget.pickingMention
              ? () => Navigator.of(context).pop(member)
              : () => showRoomParticipantQuickSheet(
                  context,
                  voice: widget.voice,
                  room: widget.room,
                  participant: member,
                  currentUserId: widget.currentUserId,
                  imageOrigin: widget.imageOrigin,
                  onStage: false,
                ),
          trailing: widget.pickingMention
              ? null
              : RoomMemberActions(
                  voice: widget.voice,
                  room: widget.room,
                  currentUserId: widget.currentUserId,
                  member: member,
                  onStage: false,
                  onKicked: _removeMember,
                ),
        );
      },
    );
  }

  Widget _buildLoadError(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
    child: Semantics(
      liveRegion: true,
      child: Text(context.l.audienceLoadFailed),
    ),
  );

  Widget _buildPaginationControl(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
    child: Center(
      child: TextButton.icon(
        onPressed: _isLoading
            ? null
            : () => _loadPage(_loadError == null ? _nextCursor : _failedCursor),
        icon: _isLoading
            ? const SizedBox.square(
                dimension: 18,
                child: SadaLoadingIndicator(strokeWidth: 2),
              )
            : Icon(_loadError == null ? Icons.expand_more : Icons.refresh),
        label: Text(
          _loadError == null ? context.l.loadMoreListeners : context.l.tryAgain,
        ),
      ),
    ),
  );

  void _removeMember(String userId) {
    setState(
      () => _audienceMembers.removeWhere((member) => member.id == userId),
    );
  }
}
