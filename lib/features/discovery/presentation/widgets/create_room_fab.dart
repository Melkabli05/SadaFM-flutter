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

  // Reserve the standard 56 dp FAB and Flutter's 16 dp endFloat margin.
  // The scrolling viewport stops above the action, so Join remains tappable.
  static const _clearance = 56.0 + Space.lg;

  static bool visible(BuildContext context) =>
      SadaPlatformNavigation.usesMobileBar(context) &&
      MediaQuery.sizeOf(context).width < SadaBreakpoints.navigationRail &&
      !RoomFabKeyboard.visibleOf(context);

  static double bodyClearance(BuildContext context) =>
      visible(context) ? MediaQuery.paddingOf(context).bottom + _clearance : 0;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return FloatingActionButton(
      key: const ValueKey('sada-nav-create'),
      heroTag: null,
      tooltip: context.l.createRoom,
      onPressed: onPressed,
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
