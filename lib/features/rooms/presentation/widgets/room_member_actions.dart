import 'package:sadafm_mobile/design_system/context_menu.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/core/network/api_client.dart';
import 'package:sadafm_mobile/design_system/request_feedback.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/rooms/models/joined_room.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/live_voice_provider.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_session_sheet.dart';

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
    this.loadedAudienceMember = false,
    this.onKicked,
    super.key,
  });

  final LiveVoice voice;
  final JoinedRoom room;
  final String currentUserId;
  final RoomSpeaker member;
  final bool loadedAudienceMember;
  final void Function(String)? onKicked;

  @override
  Widget build(BuildContext context) {
    final targetUserId = member.id;
    final availableActions = _availableActions(context, targetUserId);
    if (availableActions.isEmpty) return const SizedBox.shrink();

    return SadaContextMenu(
      enabled: voice.connected && voice.fresh && !voice.busy,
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
            onPressed: () => _handleAction(context, entry.key, targetUserId),
            destructive: entry.key == _MemberAction.kick,
          ),
      ],
    );
  }

  Map<_MemberAction, String> _availableActions(
    BuildContext context,
    String targetUserId,
  ) {
    final current = voice.joined;
    if (current == null ||
        voice.roomId != this.room.room.id ||
        current.room.id != this.room.room.id ||
        !current.canModerate(currentUserId, targetUserId)) {
      return const {};
    }
    final onStage = current.participantOnStage(
      targetUserId,
      loadedAudienceMember: loadedAudienceMember,
    );
    if (onStage == null) return const {};
    final room = current;
    return {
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
      if (room.role == 'HOST')
        _MemberAction.transferHost: context.l.transferHost,
      if (room.canManage) _MemberAction.kick: context.l.removeAndBan,
    };
  }

  bool _canAct(BuildContext context, _MemberAction action, String target) {
    if (voice.connected &&
        voice.fresh &&
        !voice.busy &&
        _availableActions(context, target).containsKey(action)) {
      return true;
    }
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      SnackBar(content: Text(context.l.roomParticipantActionUnavailable)),
    );
    return false;
  }

  Future<void> _handleAction(
    BuildContext context,
    _MemberAction action,
    String targetUserId,
  ) async {
    if (!_canAct(context, action, targetUserId)) return;
    final l = context.l;
    final name = member.name ?? l.participant;
    final confirmation = switch (action) {
      _MemberAction.grant => (
        title: l.grantModeratorConfirm(name),
        description: l.moderatorPrivileges,
        label: l.makeModerator,
        destructive: false,
      ),
      _MemberAction.transferHost => (
        title: l.transferHostConfirm(name),
        description: l.hostPrivileges,
        label: l.transferHost,
        destructive: false,
      ),
      _MemberAction.kick => (
        title: l.kickConfirmTitle(name),
        description: l.kickConfirmMessage(name),
        label: l.removeAndBan,
        destructive: true,
      ),
      _ => null,
    };
    if (confirmation != null) {
      final approved = await confirmRoomSessionAction(
        context,
        voice,
        confirmation.title,
        description: confirmation.description,
        action: confirmation.label,
        isDestructive: confirmation.destructive,
      );
      if (!approved ||
          !context.mounted ||
          !_canAct(context, action, targetUserId)) {
        return;
      }
    }

    final messenger = ScaffoldMessenger.maybeOf(context);
    final api = voice.api;
    final applied = await switch (action) {
      _MemberAction.extendMicroMic => voice.extendMicroMic(targetUserId),
      _MemberAction.transferHost => voice.transferHost(targetUserId),
      _MemberAction.kick => voice.kickParticipant(currentUserId, targetUserId),
      _MemberAction.invite => voice.perform(
        (id) => api.invite(id, targetUserId),
      ),
      _MemberAction.cancelInvite => voice.perform(
        (id) => api.cancelInvite(id, targetUserId),
      ),
      _MemberAction.mute || _MemberAction.unmute => voice.perform(
        (id) => api.muteSpeaker(id, targetUserId, action == _MemberAction.mute),
      ),
      _MemberAction.demote => voice.perform(
        (id) => api.moveToAudience(id, targetUserId),
      ),
      _MemberAction.grant || _MemberAction.revoke => voice.perform(
        (id) =>
            api.setModerator(id, targetUserId, action == _MemberAction.grant),
      ),
    };
    if (voice.roomId != room.room.id) return;
    if (applied && action == _MemberAction.kick) onKicked?.call(targetUserId);
    final feedback = !applied
        ? (context.mounted
              ? requestMessage(context, voice.error ?? const ApiFailure(500))
              : null)
        : switch (action) {
            _MemberAction.kick => l.participantRemoved(name),
            _MemberAction.transferHost => l.hostTransferred(name),
            _MemberAction.extendMicroMic => l.microMicExtended,
            _ => null,
          };
    if (feedback != null && messenger?.mounted == true) {
      messenger!.showSnackBar(SnackBar(content: Text(feedback)));
    }
  }
}
