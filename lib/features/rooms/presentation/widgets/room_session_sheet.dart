import 'package:cupertino_ui/cupertino_ui.dart'
    show
        CupertinoButton,
        CupertinoModalPopupRoute,
        CupertinoNavigationBar,
        CupertinoSheetRoute;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadafm_mobile/features/rooms/models/room_session.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/room_session_provider.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/live_voice_provider.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_context_header.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_cupertino_dock_button.dart';

/// Connect the sheet's drag gesture to a list without inheriting the room feed.
ScrollController? roomSheetScrollController(BuildContext context) =>
    ModalRoute.of(context) is CupertinoSheetRoute
    ? PrimaryScrollController.maybeOf(context)
    : null;

/// Rich room lists keep their content and use the platform's sheet transition.
Future<T?> showRoomContentSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool isScrollControlled = false,
  bool? showDragHandle,
  Color? barrierColor,
  ShapeBorder? shape,
  bool wideDialog = false,
}) {
  if (wideDialog && SadaLayout.windowMode(context) != SadaWindowMode.compact) {
    return showDialog<T>(
      context: context,
      builder: (context) => Dialog(
        constraints: const BoxConstraints(
          maxWidth: SadaBreakpoints.modalMaxWidth,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: IconButton(
                tooltip: context.l.close,
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close),
              ),
            ),
            Flexible(child: Builder(builder: builder)),
          ],
        ),
      ),
    );
  }
  if (usesCupertinoRoomControls(context)) {
    return Navigator.of(context, rootNavigator: true).push(
      CupertinoSheetRoute<T>(
        showDragHandle: showDragHandle ?? true,
        scrollableBuilder: (context, controller) => Material(
          color: context.colors.surface,
          child: Column(
            children: [
              CupertinoNavigationBar(
                automaticallyImplyLeading: false,
                automaticallyImplyMiddle: false,
                transitionBetweenRoutes: false,
                backgroundColor: context.colors.surface,
                trailing: CupertinoButton(
                  padding: const EdgeInsets.symmetric(horizontal: Space.xs),
                  onPressed: () => Navigator.pop(context),
                  child: Text(context.l.close),
                ),
              ),
              Expanded(
                child: PrimaryScrollController(
                  controller: controller,
                  child: Builder(builder: builder),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
  return showModalBottomSheet<T>(
    context: context,
    useSafeArea: true,
    isScrollControlled: isScrollControlled,
    showDragHandle: showDragHandle,
    barrierColor: barrierColor,
    shape: shape,
    sheetAnimationStyle: SadaMotion.controlSheet(context),
    builder: builder,
  );
}

/// Preview sheets use the same native presentation and close only their own
/// route when the local room or its required activity is no longer available.
Future<T?> showPreviewRoomContentSheet<T>({
  required BuildContext context,
  required String roomId,
  required WidgetBuilder builder,
  bool Function(RoomSession)? available,
  bool wideDialog = false,
}) async {
  final container = ProviderScope.containerOf(context, listen: false);
  bool valid(RoomSession session) =>
      session.room?.id == roomId && (available?.call(session) ?? true);
  if (!valid(container.read(roomSessionProvider))) return null;
  ModalRoute<T>? route;
  var finished = false;
  void dismissIfUnavailable() {
    if (valid(container.read(roomSessionProvider))) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final current = route;
      if (!finished &&
          current != null &&
          current.isActive &&
          !valid(container.read(roomSessionProvider))) {
        current.navigator?.removeRoute(current);
      }
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  final subscription = container.listen(roomSessionProvider.select(valid), (
    _,
    active,
  ) {
    if (!active) dismissIfUnavailable();
  });
  try {
    final result = await showRoomContentSheet<T>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      shape: SadaShapes.sheet,
      wideDialog: wideDialog,
      builder: (context) {
        route = ModalRoute.of<T>(context);
        dismissIfUnavailable();
        return builder(context);
      },
    );
    return valid(container.read(roomSessionProvider)) ? result : null;
  } finally {
    finished = true;
    subscription.close();
  }
}

/// Dismiss only this room's sheet if its session is released. Reconnecting
/// keeps the room ID, so a temporary connection loss does not discard forms.
Future<T?> showRoomSessionSheet<T>({
  required BuildContext context,
  required LiveVoice voice,
  required WidgetBuilder builder,
  bool isScrollControlled = false,
  bool asDialog = false,
  bool adaptiveSheet = false,
  bool adaptiveDialog = false,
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
    if (adaptiveDialog) {
      return await showAdaptiveDialog<T>(
        context: context,
        barrierLabel: context.l.close,
        builder: buildRoute,
      );
    }
    if (asDialog) {
      return await showDialog<T>(context: context, builder: buildRoute);
    }
    if (adaptiveSheet) {
      return await showRoomContentSheet<T>(
        context: context,
        builder: buildRoute,
        isScrollControlled: isScrollControlled,
        showDragHandle: showDragHandle,
        barrierColor: barrierColor,
      );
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

/// A confirmation cannot outlive the room whose action it would authorize.
Future<bool> confirmRoomSessionAction(
  BuildContext context,
  LiveVoice voice,
  String title, {
  String? description,
  required String action,
  bool isDestructive = false,
  IconData? icon,
}) async {
  final id = voice.roomId;
  final confirmed = await showRoomSessionSheet<bool>(
    context: context,
    voice: voice,
    adaptiveDialog: true,
    builder: (context) {
      final dialog = actionConfirmationDialog(
        context,
        title,
        description: description,
        action: action,
        isDestructive: isDestructive,
        icon: icon,
      );
      return usesCupertinoRoomControls(context)
          ? roomCupertinoSheetTheme(context, heading: title, child: dialog)
          : dialog;
    },
  );
  return confirmed == true && voice.roomId == id;
}
