import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoModalPopupRoute;
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/live_voice_provider.dart';

/// Dismiss only this room's sheet if its session is released. Reconnecting
/// keeps the room ID, so a temporary connection loss does not discard forms.
Future<T?> showRoomSessionSheet<T>({
  required BuildContext context,
  required LiveVoice voice,
  required WidgetBuilder builder,
  bool isScrollControlled = false,
  bool asDialog = false,
  String? cupertinoBarrierLabel,
  bool? showDragHandle,
  Color? barrierColor,
}) async {
  final roomId = voice.roomId;
  if (roomId == null) return null;
  ModalRoute<T>? sheet;
  var removalScheduled = false;

  void onSessionChanged() {
    if (voice.roomId == roomId || removalScheduled) return;
    removalScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      removalScheduled = false;
      final route = sheet;
      if (voice.roomId != roomId && route != null && route.isActive) {
        route.navigator?.removeRoute(route);
      }
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  voice.addListener(onSessionChanged);
  try {
    Widget buildRoute(BuildContext context) {
      sheet = ModalRoute.of<T>(context);
      onSessionChanged();
      return builder(context);
    }

    if (cupertinoBarrierLabel != null) {
      return await Navigator.of(context, rootNavigator: true).push(
        CupertinoModalPopupRoute<T>(
          barrierLabel: cupertinoBarrierLabel,
          semanticsDismissible: true,
          builder: buildRoute,
        ),
      );
    }
    if (asDialog) {
      return await showDialog<T>(context: context, builder: buildRoute);
    }
    return await showModalBottomSheet<T>(
      context: context,
      useSafeArea: true,
      isScrollControlled: isScrollControlled,
      showDragHandle: showDragHandle,
      barrierColor: barrierColor,
      sheetAnimationStyle: SadaMotion.controlSheet(context),
      builder: buildRoute,
    );
  } finally {
    voice.removeListener(onSessionChanged);
  }
}
