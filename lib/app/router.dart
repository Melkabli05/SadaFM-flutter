import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sadafm_mobile/layout/app_shell.dart';
import 'package:sadafm_mobile/features/discovery/presentation/screens/rooms_screen.dart';
import 'package:sadafm_mobile/features/rooms/presentation/screens/room_screen.dart';
import 'package:sadafm_mobile/features/people/presentation/screens/people_screen.dart';
import 'package:sadafm_mobile/features/connections/presentation/screens/connections_screen.dart';
import 'package:sadafm_mobile/features/chats/presentation/screens/inbox_screen.dart';
import 'package:sadafm_mobile/features/chats/presentation/screens/conversation_screen.dart';
import 'package:sadafm_mobile/features/notifications/presentation/screens/alerts_screen.dart';
import 'package:sadafm_mobile/features/profile/presentation/screens/profile_screen.dart';
import 'package:sadafm_mobile/features/profile/presentation/screens/edit_profile_screen.dart';
import 'package:sadafm_mobile/features/settings/presentation/screens/settings_screen.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    restorationScopeId: 'sadafm_router',
    initialLocation: '/rooms',
    routes: [
      StatefulShellRoute.indexedStack(
        restorationScopeId: 'main_navigation',
        pageBuilder: (context, state, shell) => MaterialPage<void>(
          restorationId: 'main_navigation_page',
          child: AppShell(shell: shell),
        ),
        branches: [
          for (final (path, screen, restorationScopeId)
              in <(String, Widget, String)>[
                ('/rooms', const RoomsScreen(), 'rooms_tab'),
                ('/people', const PeopleScreen(), 'people_tab'),
                ('/chats', const ChatsScreen(), 'chats_tab'),
                ('/alerts', const AlertsScreen(), 'alerts_tab'),
                ('/profile', const ProfileScreen(), 'profile_tab'),
              ])
            StatefulShellBranch(
              restorationScopeId: restorationScopeId,
              routes: [
                GoRoute(path: path, builder: (context, state) => screen),
              ],
            ),
        ],
      ),
      GoRoute(
        path: '/room/:id',
        builder: (context, state) =>
            RoomScreen(id: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/chat/:id',
        builder: (context, state) =>
            ConversationScreen(id: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/connections',
        builder: (context, state) => const ConnectionsScreen(),
      ),
      GoRoute(
        path: '/blocks',
        builder: (context, state) => const ConnectionsScreen(blockedOnly: true),
      ),
      GoRoute(
        path: '/settings',
        builder: (context, state) => const SettingsScreen(),
      ),
      GoRoute(
        path: '/edit-profile',
        builder: (context, state) => const EditProfileScreen(),
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});
