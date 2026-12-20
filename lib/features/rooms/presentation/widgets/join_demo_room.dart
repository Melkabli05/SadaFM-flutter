import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/rooms/models/room.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/room_session_provider.dart';

Future<void> joinDemoRoom(
  BuildContext context,
  WidgetRef ref,
  DemoRoom room,
) async {
  final current = ref.read(roomSessionProvider).room;
  if (current != null &&
      current.id != room.id &&
      !await confirmAction(
        context,
        context.l.switchConfirm,
        description: context.l.switchDetails,
        action: context.l.proceed,
      )) {
    return;
  }
  if (!context.mounted) return;
  ref.read(roomSessionProvider.notifier).join(room);
  context.push('/room/${room.id}');
}
