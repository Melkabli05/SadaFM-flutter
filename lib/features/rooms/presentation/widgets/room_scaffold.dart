import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';

import 'room_adaptive_layout.dart';

/// The room's dock stays outside the scrolling content and above the IME.
/// Session ownership, navigation and editor state remain with the route.
class RoomScaffold extends StatelessWidget {
  const RoomScaffold({
    required this.body,
    this.appBar,
    this.dock,
    this.overlays = const [],
    super.key,
  });

  final PreferredSizeWidget? appBar;
  final Widget body;
  final Widget? dock;
  final List<Widget> overlays;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: appBar,
    resizeToAvoidBottomInset: true,
    body: SafeArea(
      top: appBar == null,
      child: dock == null
          ? body
          : Column(
              children: [
                Expanded(
                  child: Stack(
                    fit: StackFit.expand,
                    children: [body, ...overlays],
                  ),
                ),
                dock!,
              ],
            ),
    ),
  );
}

/// Shared tonal containment and spacing for the live and preview docks.
class RoomDockSurface extends StatelessWidget {
  const RoomDockSurface({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) => Material(
    color: context.colors.surfaceContainerLow,
    child: LayoutBuilder(
      builder: (context, bounds) {
        final gutter = roomHorizontalGutter(bounds.maxWidth);
        return Padding(
          padding: EdgeInsets.symmetric(horizontal: gutter, vertical: Space.xs),
          child: Center(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: SadaBreakpoints.contentMaxWidth,
              ),
              child: child,
            ),
          ),
        );
      },
    ),
  );
}
