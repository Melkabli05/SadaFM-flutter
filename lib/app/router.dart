import 'package:sadafm_mobile/features/chats/models/dm_models.dart';
import 'package:sadafm_mobile/features/profile/presentation/screens/demo_member_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sadafm_mobile/layout/app_shell.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/active_room_bar.dart';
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
import 'package:sadafm_mobile/features/settings/presentation/widgets/account_preferences_form.dart';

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
        path: '/people/:id',
        builder: (_, state) => _PreviewDetailFrame(
          child: DemoMemberScreen(state.pathParameters['id']!),
        ),
      ),
      GoRoute(
        path: '/chat/:id',
        builder: (context, state) => ConversationScreen(
          id: state.pathParameters['id']!,
          initialDraft: state.uri.queryParameters['draft'],
          greeting: state.extra is DmGreetingEntry
              ? state.extra as DmGreetingEntry
              : null,
        ),
      ),
      GoRoute(
        path: '/connections',
        builder: (_, state) => _PreviewDetailFrame(
          child: ConnectionsScreen(
            showFollowing: state.uri.queryParameters['tab'] == 'following',
          ),
        ),
      ),
      for (final (path, screen) in <(String, Widget)>[
        ('/blocks', const ConnectionsScreen(blockedOnly: true)),
        ('/settings', const SettingsScreen()),
        for (final category in [
          SettingsCategory.appearance,
          SettingsCategory.privacy,
        ])
          ('/settings/${category.name}', SettingsScreen(category: category)),
        ('/edit-profile', const EditProfileScreen()),
      ])
        GoRoute(
          path: path,
          builder: (_, _) => _PreviewDetailFrame(child: screen),
        ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});

/// Keep the preview player on detail routes without adding a nested Navigator
/// (the native app bar and system Back must still pop the actual route).
class _PreviewDetailFrame extends StatelessWidget {
  const _PreviewDetailFrame({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Column(
      children: [
        Expanded(child: child),
        ActiveRoomBar(compact: MediaQuery.viewInsetsOf(context).bottom > 0),
      ],
    ),
  );
}
