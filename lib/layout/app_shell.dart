import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/design_system/platform_navigation.dart';
import 'package:sadafm_mobile/design_system/expressive_navigation.dart';
import 'package:sadafm_mobile/features/discovery/presentation/providers/rooms_nav_tuck_provider.dart';
import 'package:sadafm_mobile/design_system/keyboard_visibility.dart';
import 'package:sadafm_mobile/features/discovery/presentation/screens/rooms_screen.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/room_session_provider.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/active_room_bar.dart';
import 'package:sadafm_mobile/features/chats/presentation/providers/chat_provider.dart';
import 'package:sadafm_mobile/features/connections/presentation/providers/connections_provider.dart';
import 'package:sadafm_mobile/features/notifications/presentation/providers/notifications_provider.dart';

class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key, required this.shell});
  final StatefulNavigationShell shell;

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  bool _capsuleFocused = false;

  @override
  Widget build(BuildContext context) {
    final shell = widget.shell;
    final onRoomsTab = shell.currentIndex == 0;
    final hasActiveRoom = ref.watch(
      roomSessionProvider.select((s) => s.room != null),
    );
    final navTucked = ref.watch(roomsNavTuckProvider);
    final capsuleTucked =
        onRoomsTab && !_capsuleFocused && !hasActiveRoom && navTucked;

    final unread = ref
        .watch(chatProvider)
        .unread
        .difference(ref.watch(blocksProvider))
        .length;
    final alerts = ref.watch(alertsProvider).length;
    final destinations = [
      (Icons.graphic_eq, Icons.graphic_eq, context.l.rooms, 0, null),
      (Icons.people_outline, Icons.people, context.l.people, 0, null),
      (
        Icons.chat_bubble_outline,
        Icons.chat_bubble,
        context.l.chats,
        unread,
        unread > 0 ? '${context.l.unread}: $unread' : null,
      ),
      (
        Icons.notifications_none,
        Icons.notifications,
        context.l.alerts,
        alerts,
        alerts > 0 ? context.l.navUnreadAlerts(alerts) : null,
      ),
      (Icons.person_outline, Icons.person, context.l.profile, 0, null),
    ];
    Widget icon(IconData i, int count) => sadaNavigationBadge(
      context,
      i,
      count,
      communication: i == Icons.chat_bubble_outline || i == Icons.chat_bubble,
    );
    Future<void> create() async {
      // Open sheet without moving + or revealing navigation first.
      await createDemoRoom(context, ref);
      // Restore the capsule when the sheet closes; keep list position.
      if (mounted) ref.read(roomsNavTuckProvider.notifier).reveal();
    }

    void select(int index) {
      if (index == shell.currentIndex) return;
      // Always start Rooms (or any tab) with the capsule visible.
      ref.read(roomsNavTuckProvider.notifier).reveal();
      shell.goBranch(index, initialLocation: false);
    }

    return DisplayFeatureSubScreen(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= SadaBreakpoints.navigationRail;
          final keyboard = MediaQuery.viewInsetsOf(context).bottom > 0;
          final mobile = SadaPlatformNavigation.usesMobileBar(context);
          // Rooms keeps its FAB and player above the Apple bar, not behind it.
          final behindAppleTabs =
              !wide &&
              !keyboard &&
              !onRoomsTab &&
              SadaPlatformNavigation.usesAppleBar(context);
          return Scaffold(
            // Release capsule vertical space on Rooms scroll while keeping
            // ActiveRoomBar always reachable and unaffected.
            extendBody:
                behindAppleTabs ||
                (!mobile && onRoomsTab && !wide && !keyboard && !hasActiveRoom),
            body: Row(
              children: [
                if (wide)
                  NavigationRail(
                    selectedIndex: shell.currentIndex,
                    onDestinationSelected: select,
                    labelType: NavigationRailLabelType.all,
                    scrollable: true,
                    leading: IconButton.filled(
                      tooltip: context.l.createRoom,
                      onPressed: create,
                      style: SadaExpressiveNavigation.createButtonStyle(
                        context,
                      ),
                      icon: const Icon(Icons.add),
                    ),
                    destinations: [
                      for (final (i, selected, label, count, hint)
                          in destinations)
                        NavigationRailDestination(
                          icon: icon(i, count),
                          selectedIcon: icon(selected, count),
                          label: Semantics(hint: hint, child: Text(label)),
                        ),
                    ],
                  ),
                Expanded(
                  child: Column(
                    children: [
                      Expanded(
                        child: SadaKeyboardVisibility(
                          visible: keyboard,
                          child: shell,
                        ),
                      ),
                      ActiveRoomBar(
                        includeBottomInset: wide || keyboard || behindAppleTabs,
                        compact: keyboard || shell.currentIndex == 2,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            bottomNavigationBar: wide || keyboard
                ? null
                : SadaPlatformNavigation(
                    chatBadge: unread,
                    alertBadge: alerts,
                    showCreate: shell.currentIndex != 2,
                    capsuleTucked: capsuleTucked,
                    onCapsuleFocusChanged: (focused) {
                      if (_capsuleFocused != focused) {
                        setState(() => _capsuleFocused = focused);
                        if (focused) {
                          ref.read(roomsNavTuckProvider.notifier).reveal();
                        }
                      }
                    },
                    createLabel: context.l.createRoom,
                    onCreate: create,
                    selectedIndex: shell.currentIndex,
                    onSelect: select,
                    destinations: [
                      for (final (i, selected, label, count, hint)
                          in destinations)
                        (
                          icon: icon(i, count),
                          selectedIcon: icon(selected, count),
                          label: label,
                          hint: hint,
                        ),
                    ],
                  ),
          );
        },
      ),
    );
  }
}
