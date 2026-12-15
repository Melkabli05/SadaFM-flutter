import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/live_voice_provider.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_host_leave_sheet.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_session_sheet.dart';

/// Preserve the existing host handoff and never leave a different session.
Future<bool> leaveLiveRoom(
  BuildContext context,
  LiveVoice voice,
  String myId,
) async {
  final roomId = voice.roomId;
  if (roomId == null || voice.busy) return false;
  final room = voice.joined;
  String? successor;
  if (room?.role == 'HOST') {
    final guests = {
      for (final participant in [...room!.speakers, ...room.audience])
        if (participant.id != myId) participant.id: participant,
    };
    if (guests.isEmpty && room.room.count > 1) {
      await voice.refresh();
      return false;
    }
    final result = await showRoomSessionSheet<String>(
      context: context,
      voice: voice,
      builder: (sheetContext) => RoomHostLeaveSheet(
        successors: guests.values.toList(),
        onSelect: (userId) => Navigator.pop(sheetContext, userId),
      ),
    );
    if (result == null) return false;
    successor = result.isEmpty ? null : result;
  }
  if (!context.mounted || voice.roomId != roomId || voice.busy) return false;
  await voice.leave(successor: successor);
  return voice.roomId == null;
}
