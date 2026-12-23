import 'package:cupertino_ui/cupertino_ui.dart'
    show CupertinoButton, CupertinoNavigationBar, CupertinoSheetRoute;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';

/// Connect the sheet's drag gesture to a list without inheriting the room feed.
ScrollController? sadaSheetScrollController(BuildContext context) =>
    ModalRoute.of(context) is CupertinoSheetRoute
    ? PrimaryScrollController.maybeOf(context)
    : null;

/// Rich content keeps its layout and uses the platform's sheet transition.
Future<T?> showSadaContentSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool isScrollControlled = false,
  bool? showDragHandle,
  Color? barrierColor,
  ShapeBorder? shape,
  bool wideDialog = false,
  double? iosTopGap,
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
  if (!kIsWeb && Theme.of(context).platform == TargetPlatform.iOS) {
    return Navigator.of(context, rootNavigator: true).push(
      CupertinoSheetRoute<T>(
        showDragHandle: showDragHandle ?? true,
        topGap: iosTopGap,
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
