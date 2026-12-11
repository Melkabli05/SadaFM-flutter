import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/rooms/models/joined_room.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/live_voice_provider.dart';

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
          subtitle: speaker.id == room.hostId
              ? Text(context.l.host)
              : room.moderators.contains(speaker.id)
              ? Text(context.l.moderatorRole)
              : null,
          trailing: _MemberActions(voice, room, me, speaker, onStage: true),
        ),
    ],
  );
}

enum _StageAction {
  invite,
  cancelInvite,
  mute,
  unmute,
  demote,
  grant,
  revoke,
  transferHost,
}

class _MemberActions extends StatelessWidget {
  const _MemberActions(
    this.voice,
    this.room,
    this.me,
    this.member, {
    required this.onStage,
  });
  final LiveVoice voice;
  final JoinedRoom room;
  final String me;
  final RoomSpeaker member;
  final bool onStage;

  @override
  Widget build(BuildContext c) {
    final target = member.id;
    if (!room.canModerate(me, target)) return const SizedBox.shrink();
    final actions = <_StageAction, String>{
      if (onStage && room.hostMuted(target))
        _StageAction.unmute: c.l.allowSpeaking,
      if (onStage && !room.hostMuted(target)) _StageAction.mute: c.l.mute,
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
            _StageAction.demote => api.moveToAudience(id, target),
            _StageAction.grant || _StageAction.revoke => api.setModerator(
              id,
              target,
              action == _StageAction.grant,
            ),
            _StageAction.transferHost => api.transferHost(id, target),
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
                  subtitle: Wrap(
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
                ),
            ],
          ),
        if (room.audience.isNotEmpty)
          ExpansionTile(
            title: Text(context.l.listeners),
            children: [
              for (final member in room.audience)
                ListTile(
                  leading: PersonAvatar(
                    member.name ?? context.l.participant,
                    imageUrl: member.avatarUrl,
                    imageOrigin: imageOrigin,
                  ),
                  title: Text(member.name ?? context.l.participant),
                  trailing: _MemberActions(
                    voice,
                    room,
                    me,
                    member,
                    onStage: false,
                  ),
                ),
            ],
          ),
      ],
    );
  }
}
