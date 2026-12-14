import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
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
      (Icons.mic_none, context.l.rooms, 0),
      (Icons.people_outline, context.l.people, 0),
      (Icons.chat_bubble_outline, context.l.chats, unread),
      (Icons.notifications_none, context.l.alerts, alerts),
      (Icons.person_outline, context.l.profile, 0),
    ];
    Widget icon(IconData i, int count) =>
        Badge(isLabelVisible: count > 0, label: Text('$count'), child: Icon(i));
    void select(int index) => shell.goBranch(index, initialLocation: false);
    return DisplayFeatureSubScreen(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= SadaBreakpoints.navigationRail;
          return Scaffold(
            body: Row(
              children: [
                if (wide)
                  NavigationRail(
                    selectedIndex: shell.currentIndex,
                    onDestinationSelected: select,
                    labelType: NavigationRailLabelType.all,
                    destinations: [
                      for (final (i, label, count) in destinations)
                        NavigationRailDestination(
                          icon: icon(i, count),
                          label: Text(label),
                        ),
                    ],
                  ),
                Expanded(
                  child: Column(
                    children: [
                      Expanded(child: shell),
                      const ActiveRoomBar(),
                    ],
                  ),
                ),
              ],
            ),
            bottomNavigationBar: wide
                ? null
                : SadaBottomNavigationBar(
                    selectedIndex: shell.currentIndex,
                    onDestinationSelected: select,
                    destinations: [
                      for (final (i, label, count) in destinations)
                        NavigationDestination(
                          icon: icon(i, count),
                          label: label,
                        ),
                    ],
                  ),
          );
        },
      ),
    );
  }
}
