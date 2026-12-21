import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/platform_navigation.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';

/// Carries the keyboard state through a Scaffold that already applied its inset.
class RoomFabKeyboard extends InheritedWidget {
  const RoomFabKeyboard({
    required this.visible,
    required super.child,
    super.key,
  });

  final bool visible;

  static bool visibleOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<RoomFabKeyboard>()?.visible ??
      MediaQuery.viewInsetsOf(context).bottom > 0;

  @override
  bool updateShouldNotify(RoomFabKeyboard oldWidget) =>
      visible != oldWidget.visible;
}

/// The native Rooms action sits above the tabs and persistent room player.
class CreateRoomFab extends StatelessWidget {
  const CreateRoomFab({required this.onPressed, super.key});

  final VoidCallback? onPressed;

  // Extra scroll extent, not a shelf: the last action can scroll past the FAB.
  static const _lap = 56.0 + Space.lg;

  static bool visible(BuildContext context) =>
      SadaPlatformNavigation.usesMobileBar(context) &&
      MediaQuery.sizeOf(context).width < SadaBreakpoints.navigationRail &&
      !RoomFabKeyboard.visibleOf(context);

  static double scrollClearance(BuildContext context) =>
      visible(context) ? _lap : 0;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final pressShape = SadaShapes.press(
      context,
      rest: SadaShapes.expressiveSurface,
      pressed: SadaShapes.large,
    );
    return FloatingActionButton(
      key: const ValueKey('sada-nav-create'),
      heroTag: null,
      tooltip: context.l.createRoom,
      onPressed: onPressed,
      shape: WidgetStateOutlinedBorder.resolveWith(pressShape.resolve),
      clipBehavior: Clip.antiAlias,
      elevation: 3,
      highlightElevation: 1,
      disabledElevation: 0,
      backgroundColor: onPressed == null
          ? colors.surfaceContainerHigh
          : colors.primary,
      foregroundColor: onPressed == null
          ? colors.onSurfaceVariant
          : colors.onPrimary,
      child: const Icon(Icons.add_rounded),
    );
  }
}
