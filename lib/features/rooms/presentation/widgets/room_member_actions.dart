import 'package:sadafm_mobile/design_system/context_menu.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/core/network/api_client.dart';
import 'package:sadafm_mobile/design_system/request_feedback.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/rooms/models/joined_room.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/live_voice_provider.dart';

enum _MemberAction {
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

class RoomMemberActions extends StatelessWidget {
  const RoomMemberActions({
    required this.voice,
    required this.room,
    required this.currentUserId,
    required this.member,
    required this.onStage,
    this.onKicked,
    super.key,
  });

  final LiveVoice voice;
  final JoinedRoom room;
  final String currentUserId;
  final RoomSpeaker member;
  final bool onStage;
  final void Function(String)? onKicked;

  @override
  Widget build(BuildContext context) {
    final targetUserId = member.id;
    if (!room.canModerate(currentUserId, targetUserId)) {
      return const SizedBox.shrink();
    }

    final availableActions = _availableActions(context, targetUserId);
    if (availableActions.isEmpty) return const SizedBox.shrink();

    return SadaContextMenu(
      enabled: voice.fresh && !voice.busy,
      tooltip: context.l.manageParticipant(
        member.name ?? context.l.participant,
      ),
      items: [
        for (final entry in availableActions.entries)
          SadaMenuAction(
            icon: switch (entry.key) {
              _MemberAction.invite => Icons.mic_none,
              _MemberAction.cancelInvite => Icons.cancel_outlined,
              _MemberAction.mute => Icons.mic_off_outlined,
              _MemberAction.unmute => Icons.mic_outlined,
              _MemberAction.demote => Icons.arrow_downward,
              _MemberAction.extendMicroMic => Icons.more_time,
              _MemberAction.grant => Icons.admin_panel_settings_outlined,
              _MemberAction.revoke => Icons.person_remove_outlined,
              _MemberAction.transferHost => Icons.swap_horiz,
              _MemberAction.kick => Icons.block,
            },
            label: entry.value,
            onPressed: () {
              if (!voice.fresh || voice.busy) return;
              _handleAction(context, entry.key, targetUserId);
            },
            destructive: entry.key == _MemberAction.kick,
          ),
      ],
    );
  }

  Map<_MemberAction, String> _availableActions(
    BuildContext context,
    String targetUserId,
  ) => {
    if (onStage && room.hostMuted(targetUserId))
      _MemberAction.unmute: context.l.allowSpeaking,
    if (onStage && !room.hostMuted(targetUserId))
      _MemberAction.mute: context.l.mute,
    if (onStage && room.canManage && voice.isMicroMicSeat(targetUserId))
      _MemberAction.extendMicroMic: context.l.extendMicroMic,
    if (onStage) _MemberAction.demote: context.l.moveToAudience,
    if (!onStage && room.invited(targetUserId))
      _MemberAction.cancelInvite: context.l.withdrawInvite,
    if (!onStage &&
        !room.invited(targetUserId) &&
        !room.raised(targetUserId) &&
        room.hasSeat)
      _MemberAction.invite: context.l.inviteToStage,
    if (room.role == 'HOST' && room.moderators.contains(targetUserId))
      _MemberAction.revoke: context.l.removeModerator,
    if (room.role == 'HOST' &&
        !room.moderators.contains(targetUserId) &&
        room.moderators.length < 5)
      _MemberAction.grant: context.l.makeModerator,
    if (room.role == 'HOST') _MemberAction.transferHost: context.l.transferHost,
    if (room.canManage) _MemberAction.kick: context.l.removeAndBan,
  };

  Future<void> _handleAction(
    BuildContext context,
    _MemberAction action,
    String targetUserId,
  ) async {
    switch (action) {
      case _MemberAction.extendMicroMic:
        await _extendMicroMic(context, targetUserId);
        return;
      case _MemberAction.grant:
        if (!await _confirmModeratorGrant(context)) return;
        await _performRoomAction(action, targetUserId);
        return;
      case _MemberAction.transferHost:
        await _transferHost(context, targetUserId);
        return;
      case _MemberAction.kick:
        await _kick(context, targetUserId);
        return;
      case _MemberAction.invite:
      case _MemberAction.cancelInvite:
      case _MemberAction.mute:
      case _MemberAction.unmute:
      case _MemberAction.demote:
      case _MemberAction.revoke:
        await _performRoomAction(action, targetUserId);
        return;
    }
  }

  Future<void> _extendMicroMic(
    BuildContext context,
    String targetUserId,
  ) async {
    final extended = await voice.extendMicroMic(targetUserId);
    if (extended && context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(context.l.microMicExtended)));
    }
  }

  Future<bool> _confirmModeratorGrant(BuildContext context) async {
    final approved = await confirmAction(
      context,
      context.l.grantModeratorConfirm(member.name ?? context.l.participant),
      description: context.l.moderatorPrivileges,
      action: context.l.makeModerator,
    );
    return approved && context.mounted;
  }

  Future<void> _transferHost(BuildContext context, String targetUserId) async {
    final approved = await confirmAction(
      context,
      context.l.transferHostConfirm(member.name ?? context.l.participant),
      description: context.l.hostPrivileges,
      action: context.l.transferHost,
    );
    if (!approved || !context.mounted) return;

    final transferred = await voice.transferHost(targetUserId);
    if (!transferred || !context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          context.l.hostTransferred(member.name ?? context.l.participant),
        ),
      ),
    );
  }

  Future<void> _kick(BuildContext context, String targetUserId) async {
    final name = member.name ?? context.l.participant;
    final approved = await confirmAction(
      context,
      context.l.kickConfirmTitle(name),
      description: context.l.kickConfirmMessage(name),
      action: context.l.removeAndBan,
      isDestructive: true,
    );
    if (!approved || !context.mounted) return;

    final removed = await voice.kickParticipant(currentUserId, targetUserId);
    if (!context.mounted) return;
    if (removed) onKicked?.call(targetUserId);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          removed
              ? context.l.participantRemoved(name)
              : requestMessage(context, voice.error ?? const ApiFailure(500)),
        ),
      ),
    );
  }

  Future<void> _performRoomAction(
    _MemberAction action,
    String targetUserId,
  ) async {
    final api = voice.api;
    await voice.perform(
      (roomId) => switch (action) {
        _MemberAction.invite => api.invite(roomId, targetUserId),
        _MemberAction.cancelInvite => api.cancelInvite(roomId, targetUserId),
        _MemberAction.mute || _MemberAction.unmute => api.muteSpeaker(
          roomId,
          targetUserId,
          action == _MemberAction.mute,
        ),
        _MemberAction.extendMicroMic => api.extendMicroMic(
          roomId,
          targetUserId,
        ),
        _MemberAction.demote => api.moveToAudience(roomId, targetUserId),
        _MemberAction.grant || _MemberAction.revoke => api.setModerator(
          roomId,
          targetUserId,
          action == _MemberAction.grant,
        ),
        _MemberAction.transferHost => api.transferHost(roomId, targetUserId),
        _MemberAction.kick => api.kickParticipant(roomId, targetUserId),
      },
    );
  }
}
