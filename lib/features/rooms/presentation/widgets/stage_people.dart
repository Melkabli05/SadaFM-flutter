import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/core/network/api_client.dart';
import 'package:sadafm_mobile/design_system/request_feedback.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/rooms/models/joined_room.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/live_voice_provider.dart';
import 'package:sadafm_mobile/l10n/language_labels.dart';

class StageSpeakers extends StatelessWidget {
  const StageSpeakers(
    this.voice,
    this.room,
    this.me, {
    this.imageOrigin,
    super.key,
  });
  final LiveVoice voice;
  final JoinedRoom room;
  final String me;
  final Uri? imageOrigin;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (final speaker in room.speakers)
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: PersonAvatar(
            speaker.name ?? context.l.participant,
            imageUrl: speaker.avatarUrl,
            imageOrigin: imageOrigin,
          ),
          title: Text(speaker.name ?? context.l.participant),
          subtitle: _speakerSubtitle(context, voice, room, speaker),
          trailing: _MemberActions(voice, room, me, speaker, onStage: true),
        ),
    ],
  );
}

Widget? _speakerSubtitle(
  BuildContext context,
  LiveVoice voice,
  JoinedRoom room,
  RoomSpeaker speaker,
) {
  final role = speaker.id == room.hostId
      ? context.l.host
      : room.moderators.contains(speaker.id)
      ? context.l.moderatorRole
      : null;
  final isMicroMic = voice.isMicroMicSeat(speaker.id);
  if (role == null && !isMicroMic && speaker.nativeLanguage == null) {
    return null;
  }
  final seconds = voice.microMicSecondsRemaining(speaker.id);
  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      if (role != null) Text(role),
      if (isMicroMic)
        Text(
          seconds == null
              ? context.l.microMicSpeaker
              : context.l.microMicSecondsLeft(seconds),
        ),
      ?_nativeLanguageSubtitle(context, speaker),
    ],
  );
}

Text? _nativeLanguageSubtitle(BuildContext context, RoomSpeaker member) {
  final language = member.nativeLanguage;
  if (language == null) return null;
  return Text(context.l.memberNativeLanguage(languageLabel(context, language)));
}

enum _StageAction {
  invite,
  cancelInvite,
  mute,
  unmute,
  demote,
  extendMicroMic,
  grant,
  revoke,
  transferHost,
  kick,
}

class _MemberActions extends StatelessWidget {
  const _MemberActions(
    this.voice,
    this.room,
    this.me,
    this.member, {
    required this.onStage,
    this.onKicked,
  });
  final LiveVoice voice;
  final JoinedRoom room;
  final String me;
  final RoomSpeaker member;
  final bool onStage;
  final void Function(String)? onKicked;

  @override
  Widget build(BuildContext c) {
    final target = member.id;
    if (!room.canModerate(me, target)) return const SizedBox.shrink();
    final actions = <_StageAction, String>{
      if (onStage && room.hostMuted(target))
        _StageAction.unmute: c.l.allowSpeaking,
      if (onStage && !room.hostMuted(target)) _StageAction.mute: c.l.mute,
      if (onStage && room.canManage && voice.isMicroMicSeat(target))
        _StageAction.extendMicroMic: c.l.extendMicroMic,
      if (onStage) _StageAction.demote: c.l.moveToAudience,
      if (!onStage && room.invited(target))
        _StageAction.cancelInvite: c.l.withdrawInvite,
      if (!onStage &&
          !room.invited(target) &&
          !room.raised(target) &&
          room.hasSeat)
        _StageAction.invite: c.l.inviteToStage,
      if (room.role == 'HOST' && room.moderators.contains(target))
        _StageAction.revoke: c.l.removeModerator,
      if (room.role == 'HOST' &&
          !room.moderators.contains(target) &&
          room.moderators.length < 5)
        _StageAction.grant: c.l.makeModerator,
      if (room.role == 'HOST') _StageAction.transferHost: c.l.transferHost,
      if (room.canManage) _StageAction.kick: c.l.removeAndBan,
    };
    if (actions.isEmpty) return const SizedBox.shrink();
    return PopupMenuButton<_StageAction>(
      enabled: voice.fresh && !voice.busy,
      tooltip: c.l.manageParticipant(member.name ?? c.l.participant),
      itemBuilder: (c) => [
        for (final entry in actions.entries)
          PopupMenuItem(value: entry.key, child: Text(entry.value)),
      ],
      onSelected: (action) async {
        if (action == _StageAction.extendMicroMic) {
          final extended = await voice.extendMicroMic(target);
          if (extended && c.mounted) {
            ScaffoldMessenger.of(c)
                .showSnackBar(SnackBar(content: Text(c.l.microMicExtended)));
          }
          return;
        }
        if (action == _StageAction.grant) {
          final approved = await confirmAction(
            c,
            c.l.grantModeratorConfirm(member.name ?? c.l.participant),
            description: c.l.moderatorPrivileges,
            action: c.l.makeModerator,
          );
          if (!approved || !c.mounted) return;
        }
        if (action == _StageAction.transferHost) {
          final approved = await confirmAction(
            c,
            c.l.transferHostConfirm(member.name ?? c.l.participant),
            description: c.l.hostPrivileges,
            action: c.l.transferHost,
          );
          if (!approved || !c.mounted) return;
          final transferred = await voice.transferHost(target);
          if (transferred && c.mounted) {
            ScaffoldMessenger.of(c).showSnackBar(
              SnackBar(
                content: Text(
                  c.l.hostTransferred(member.name ?? c.l.participant),
                ),
              ),
            );
          }
          return;
        }
        if (action == _StageAction.kick) {
          final name = member.name ?? c.l.participant;
          final approved = await confirmAction(
            c,
            c.l.kickConfirmTitle(name),
            description: c.l.kickConfirmMessage(name),
            action: c.l.removeAndBan,
          );
          if (!approved || !c.mounted) return;
          final removed = await voice.kickParticipant(me, target);
          if (!c.mounted) return;
          if (removed) onKicked?.call(target);
          ScaffoldMessenger.of(c).showSnackBar(
            SnackBar(
              content: Text(
                removed
                    ? c.l.participantRemoved(name)
                    : requestMessage(c, voice.error ?? const ApiFailure(500)),
              ),
            ),
          );
          return;
        }
        final api = voice.api;
        await voice.perform(
          (id) => switch (action) {
            _StageAction.invite => api.invite(id, target),
            _StageAction.cancelInvite => api.cancelInvite(id, target),
            _StageAction.mute || _StageAction.unmute => api.muteSpeaker(
              id,
              target,
              action == _StageAction.mute,
            ),
            _StageAction.extendMicroMic => api.extendMicroMic(id, target),
            _StageAction.demote => api.moveToAudience(id, target),
            _StageAction.grant || _StageAction.revoke => api.setModerator(
              id,
              target,
              action == _StageAction.grant,
            ),
            _StageAction.transferHost => api.transferHost(id, target),
            _StageAction.kick => api.kickParticipant(id, target),
          },
        );
      },
    );
  }
}

class StagePeople extends StatelessWidget {
  const StagePeople(
    this.voice,
    this.room,
    this.me, {
    this.imageOrigin,
    super.key,
  });
  final LiveVoice voice;
  final JoinedRoom room;
  final String me;
  final Uri? imageOrigin;
  @override
  Widget build(BuildContext context) {
    final queued = room.queue;
    final available = voice.fresh && !voice.busy;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (room.canManage && queued.isNotEmpty)
          ExpansionTile(
            initiallyExpanded: true,
            title: Text(context.l.raisedHands),
            children: [
              for (final member in queued)
                ListTile(
                  leading: PersonAvatar(
                    member.name ?? context.l.participant,
                    imageUrl: member.avatarUrl,
                    imageOrigin: imageOrigin,
                  ),
                  title: Text(member.name ?? context.l.participant),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ?_nativeLanguageSubtitle(context, member),
                      Wrap(
                        children: [
                          TextButton(
                            onPressed: available && room.hasSeat
                                ? () => voice.perform(
                                    (id) => voice.api.approve(id, member.id),
                                  )
                                : null,
                            child: Text(context.l.bringToStage),
                          ),
                          TextButton(
                            onPressed: available
                                ? () => voice.perform(
                                    (id) => voice.api.lowerHand(id, member.id),
                                  )
                                : null,
                            child: Text(context.l.decline),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
            ],
          ),
        if (room.audienceCount > 0)
          ExpansionTile(
            key: const ValueKey('room-audience-preview'),
            title: Text(context.l.listeners),
            subtitle: Text('${room.audience.length} / ${room.audienceCount}'),
            children: [
              for (final member in room.audience)
                ListTile(
                  leading: PersonAvatar(
                    member.name ?? context.l.participant,
                    imageUrl: member.avatarUrl,
                    imageOrigin: imageOrigin,
                  ),
                  title: Text(member.name ?? context.l.participant),
                  subtitle: _nativeLanguageSubtitle(context, member),
                  trailing: _MemberActions(
                    voice,
                    room,
                    me,
                    member,
                    onStage: false,
                  ),
                ),
              if (room.audienceCount > 0)
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton.icon(
                    onPressed: available
                        ? () => showModalBottomSheet<void>(
                            context: context,
                            useSafeArea: true,
                            isScrollControlled: true,
                            builder: (_) => _RoomAudienceSheet(
                              voice: voice,
                              room: room,
                              me: me,
                              imageOrigin: imageOrigin,
                            ),
                          )
                        : null,
                    icon: const Icon(Icons.groups_outlined),
                    label: Text(context.l.viewAllListeners),
                  ),
                ),
            ],
          ),
      ],
    );
  }
}

class _RoomAudienceSheet extends StatefulWidget {
  const _RoomAudienceSheet({
    required this.voice,
    required this.room,
    required this.me,
    required this.imageOrigin,
  });

  final LiveVoice voice;
  final JoinedRoom room;
  final String me;
  final Uri? imageOrigin;

  @override
  State<_RoomAudienceSheet> createState() => _RoomAudienceSheetState();
}

class _RoomAudienceSheetState extends State<_RoomAudienceSheet> {
  late final List<RoomSpeaker> _members;
  late bool _hasMore;
  String? _nextCursor;
  String? _failedCursor;
  Object? _error;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _members = [...widget.room.audience];
    _hasMore = widget.room.hasMoreAudience;
    _nextCursor = widget.room.nextAudienceCursor;
    if (_members.isEmpty && widget.room.audienceCount > 0) {
      unawaited(_loadPage(null));
    }
  }

  Future<void> _loadPage(String? cursor) async {
    if (_loading) return;
    setState(() {
      _loading = true;
      _error = null;
      _failedCursor = cursor;
    });
    try {
      final page = RoomAudiencePage.fromJson(
        (await widget.voice.api.audience(
              widget.room.room.id,
              cursor: cursor,
            )).data
            as Map<String, dynamic>,
      );
      if (!mounted) return;
      setState(() {
        final known = _members.map((member) => member.id).toSet();
        _members.addAll(
          page.audiencePreview.where((member) => known.add(member.id)),
        );
        _hasMore = page.hasMoreAudience && page.nextCursor != null;
        _nextCursor = page.nextCursor;
        _failedCursor = null;
      });
    } catch (error) {
      if (mounted) setState(() => _error = error);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 680),
        child: SizedBox(
          height: MediaQuery.sizeOf(context).height * .8,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 20, 24, 12),
                child: Text(
                  context.l.listeners,
                  style: context.text.headlineSmall,
                ),
              ),
              Expanded(
                child: _members.isEmpty && _loading
                    ? const Center(child: CircularProgressIndicator())
                    : _members.isEmpty && _error == null
                    ? EmptyContent(
                        icon: Icons.groups_outlined,
                        text: context.l.noListeners,
                      )
                    : ListView.builder(
                        itemCount: _members.length,
                        itemBuilder: (context, index) {
                          final member = _members[index];
                          return ListTile(
                            key: ValueKey('room-audience-member-${member.id}'),
                            leading: PersonAvatar(
                              member.name ?? context.l.participant,
                              imageUrl: member.avatarUrl,
                              imageOrigin: widget.imageOrigin,
                            ),
                            title: Text(member.name ?? context.l.participant),
                            subtitle: _nativeLanguageSubtitle(context, member),
                            trailing: _MemberActions(
                              widget.voice,
                              widget.room,
                              widget.me,
                              member,
                              onStage: false,
                              onKicked: (id) => setState(
                                () => _members.removeWhere((m) => m.id == id),
                              ),
                            ),
                          );
                        },
                      ),
              ),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
                  child: Semantics(
                    liveRegion: true,
                    child: Text(context.l.audienceLoadFailed),
                  ),
                ),
              if (_error != null || _hasMore)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                  child: Center(
                    child: TextButton.icon(
                      onPressed: _loading
                          ? null
                          : () => _loadPage(
                              _error == null ? _nextCursor : _failedCursor,
                            ),
                      icon: _loading
                          ? const SizedBox.square(
                              dimension: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Icon(
                              _error == null
                                  ? Icons.expand_more
                                  : Icons.refresh,
                            ),
                      label: Text(
                        _error == null
                            ? context.l.loadMoreListeners
                            : context.l.tryAgain,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    ),
  );
}
