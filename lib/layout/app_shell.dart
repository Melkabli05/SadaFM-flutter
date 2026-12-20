import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/design_system/expressive_navigation.dart';
import 'package:sadafm_mobile/features/discovery/presentation/screens/rooms_screen.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/active_room_bar.dart';
import 'package:sadafm_mobile/features/chats/presentation/providers/chat_provider.dart';
import 'package:sadafm_mobile/features/connections/presentation/providers/connections_provider.dart';
import 'package:sadafm_mobile/features/notifications/presentation/providers/notifications_provider.dart';

class AppShell extends ConsumerWidget {
  const AppShell({super.key, required this.shell});
  final StatefulNavigationShell shell;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
    void create() => createDemoRoom(context, ref);
    void select(int index) => shell.goBranch(index, initialLocation: false);
    return DisplayFeatureSubScreen(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= SadaBreakpoints.navigationRail;
          final keyboard = MediaQuery.viewInsetsOf(context).bottom > 0;
          return Scaffold(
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
                      Expanded(child: shell),
                      ActiveRoomBar(
                        includeBottomInset: wide || keyboard,
                        compact: keyboard || shell.currentIndex == 2,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            bottomNavigationBar: wide || keyboard
                ? null
                : SadaExpressiveNavigation(
                    showCreate: shell.currentIndex != 2,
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
