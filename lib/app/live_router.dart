import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/platform_navigation.dart';
import 'package:sadafm_mobile/design_system/expressive_navigation.dart';
import 'package:sadafm_mobile/features/chats/presentation/providers/dm_providers.dart';
import 'package:sadafm_mobile/features/chats/models/dm_models.dart';
import 'package:sadafm_mobile/features/chats/presentation/screens/live_dm_inbox_screen.dart';
import 'package:sadafm_mobile/features/chats/presentation/screens/live_dm_thread_screen.dart';
import 'package:sadafm_mobile/features/chats/presentation/screens/dm_message_context_screen.dart';
import 'package:sadafm_mobile/features/auth/presentation/providers/session_provider.dart';
import 'package:sadafm_mobile/features/profile/presentation/providers/member_profile_provider.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/live_in_room_banner.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/auth/presentation/widgets/account_gate.dart';
import 'package:sadafm_mobile/features/discovery/presentation/screens/live_discovery_screen.dart';
import 'package:sadafm_mobile/design_system/keyboard_visibility.dart';
import 'package:sadafm_mobile/features/discovery/presentation/providers/live_directory_provider.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/create_room_sheet.dart';
import 'package:sadafm_mobile/features/rooms/presentation/screens/live_room_screen.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/live_voice_provider.dart';
import 'package:sadafm_mobile/features/people/presentation/screens/member_directory_screen.dart';
import 'package:sadafm_mobile/features/people/presentation/providers/member_directory.dart';
import 'package:sadafm_mobile/features/people/models/member_page.dart';
import 'package:sadafm_mobile/features/profile/presentation/screens/account_profile_screen.dart';
import 'package:sadafm_mobile/features/profile/presentation/screens/notebook_screen.dart';
import 'package:sadafm_mobile/features/achievements/presentation/screens/earned_badges_screen.dart';
import 'package:sadafm_mobile/features/notifications/presentation/screens/live_alerts_screen.dart';
import 'package:sadafm_mobile/features/notifications/presentation/providers/live_inbox.dart';
import 'package:sadafm_mobile/features/settings/presentation/screens/account_settings_screen.dart';
import 'package:sadafm_mobile/features/settings/presentation/widgets/account_preferences_form.dart';
import 'package:sadafm_mobile/features/settings/presentation/providers/account_preferences.dart';

import 'package:sadafm_mobile/features/connections/presentation/screens/blocked_members_screen.dart';
import 'package:sadafm_mobile/features/connections/presentation/providers/member_relationships.dart';
import 'package:sadafm_mobile/features/profile/presentation/screens/public_member_screen.dart';

const _mainTabPaths = {'/rooms', '/people', '/chats', '/alerts', '/profile'};

final liveRouterProvider = Provider((ref) {
  final router = GoRouter(
    restorationScopeId: 'sadafm_router',
    initialLocation: '/rooms',
    routes: [
      ShellRoute(
        restorationScopeId: 'live_account_shell',
        pageBuilder: (c, s, child) => MaterialPage<void>(
          restorationId: 'live_account_shell_page',
          child: DisplayFeatureSubScreen(
            child: AccountGate(
              child: _LiveFrame(path: s.uri.path, child: child),
            ),
          ),
        ),
        routes: [
          StatefulShellRoute.indexedStack(
            restorationScopeId: 'live_navigation',
            pageBuilder: (c, s, shell) => MaterialPage<void>(
              restorationId: 'live_navigation_page',
              child: _LiveTabs(shell),
            ),
            branches: [
              for (final (path, screen, restorationScopeId)
                  in <(String, Widget, String)>[
                    ('/rooms', const LiveDiscoveryScreen(), 'rooms_tab'),
                    ('/people', const MemberDirectoryScreen(), 'people_tab'),
                    ('/chats', const LiveDmInboxScreen(), 'chats_tab'),
                    ('/alerts', const LiveAlertsScreen(), 'alerts_tab'),
                    ('/profile', const AccountProfileScreen(), 'profile_tab'),
                  ])
                StatefulShellBranch(
                  restorationScopeId: restorationScopeId,
                  routes: [GoRoute(path: path, builder: (c, s) => screen)],
                ),
            ],
          ),
          GoRoute(
            path: '/chat/:id',
            builder: (_, state) {
              final entry = state.extra;
              return LiveDmThreadScreen(
                state.pathParameters['id']!,
                greeting: entry is DmGreetingEntry ? entry : null,
              );
            },
          ),
          GoRoute(
            path: '/chat/:id/message/:messageId',
            builder: (c, s) => DmMessageContextScreen(
              conversationId: s.pathParameters['id']!,
              messageId: s.pathParameters['messageId']!,
            ),
          ),
          GoRoute(
            path: '/room/:id',
            builder: (c, s) => LiveRoomScreen(s.pathParameters['id']!),
          ),
          GoRoute(
            path: '/profile/notebook',
            builder: (c, s) => const NotebookScreen(),
          ),
          GoRoute(
            path: '/settings',
            builder: (c, s) => const AccountSettingsScreen(),
          ),
          for (final section in SettingsCategory.values)
            GoRoute(
              path: '/settings/${section.name}',
              builder: (c, s) => AccountSettingsScreen(category: section),
            ),
          GoRoute(
            path: '/achievements',
            builder: (c, s) => const EarnedBadgesScreen(),
          ),
          GoRoute(
            path: '/people/:id',
            builder: (_, state) {
              final id = state.pathParameters['id']!;
              final seed = state.extra;
              return PublicMemberScreen(
                id,
                key: ValueKey(id),
                preview: seed is MemberSummary && seed.id == id ? seed : null,
              );
            },
          ),
          GoRoute(
            path: '/blocks',
            builder: (c, s) => const BlockedMembersScreen(),
          ),
          for (final list in ['following', 'followers'])
            GoRoute(
              path: '/$list',
              builder: (c, s) => MemberDirectoryScreen(list: list),
            ),
        ],
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});

class _LiveFrame extends ConsumerStatefulWidget {
  const _LiveFrame({required this.path, required this.child});
  final String path;
  final Widget child;
  @override
  ConsumerState<_LiveFrame> createState() => _FrameState();
}

class _FrameState extends ConsumerState<_LiveFrame> {
  late final AppLifecycleListener lifecycle;
  Timer? _alertsRefreshTimer;

  void _refreshAlerts() {
    _alertsRefreshTimer?.cancel();
    _alertsRefreshTimer = null;
    ref.invalidate(inboxPageProvider);
    ref.invalidate(unreadCountProvider);
  }

  @override
  void initState() {
    super.initState();
    lifecycle = AppLifecycleListener(
      onPause: () => unawaited(ref.read(liveVoiceProvider).suspendMicrophone()),
      onResume: () {
        ref.invalidate(liveDirectoryProvider);
        ref.invalidate(inboxEventsProvider);
        ref.read(memberRelationshipChangesProvider.notifier).clear();
        ref.invalidate(memberRelationshipProvider);
        _refreshAlerts();
        ref.invalidate(dmUnreadProvider);
        ref.invalidate(dmInboxProvider);
        ref.invalidate(memberPageProvider);
        ref.invalidate(publicMemberLiveRoomProvider);
        ref.invalidate(accountPreferencesProvider);
        final voice = ref.read(liveVoiceProvider);
        unawaited(voice.refreshBluetoothPermission());
        voice.refresh();
      },
    );
  }

  @override
  void dispose() {
    _alertsRefreshTimer?.cancel();
    lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext c) {
    ref.listen(inboxEventsProvider, (_, event) {
      final signal = event.asData?.value;
      if (signal == null) return;
      if (signal.dmEvent case final dm?) {
        if (![
          'DM_TYPING',
          'DM_READ',
          'DM_REACTION_UPDATED',
        ].contains(dm.name)) {
          ref.invalidate(dmUnreadProvider);
          ref.invalidate(dmInboxProvider);
        }
        return;
      }
      final id = signal.actorId;
      if (id != null) {
        ref.read(memberRelationshipChangesProvider.notifier).confirm(id, (
          following: signal.following!,
          followsMe: signal.followsMe!,
        ));
        ref.invalidate(publicMemberProvider(id));
        ref.invalidate(publicMemberLiveRoomProvider(id));
        ref.invalidate(memberPageProvider);
      } else {
        if (signal.refresh) {
          ref.read(memberRelationshipChangesProvider.notifier).clear();
          ref.invalidate(memberRelationshipProvider);
          ref.invalidate(dmUnreadProvider);
          ref.invalidate(dmInboxProvider);
          _refreshAlerts();
        } else {
          // Keep the window anchored to the first arrival so a sustained
          // burst cannot postpone reconciliation indefinitely.
          _alertsRefreshTimer ??= Timer(
            const Duration(milliseconds: 200),
            _refreshAlerts,
          );
        }
      }
    });
    final voice = ref.watch(liveVoiceProvider);
    return Scaffold(
      body: Column(
        children: [
          Expanded(child: widget.child),
          if (!_mainTabPaths.contains(widget.path))
            LiveInRoomBanner(
              voice: voice,
              path: widget.path,
              compact:
                  widget.path.startsWith('/chat/') ||
                  MediaQuery.viewInsetsOf(c).bottom > 0,
            ),
        ],
      ),
    );
  }
}

class _LiveTabs extends ConsumerStatefulWidget {
  const _LiveTabs(this.shell);
  final StatefulNavigationShell shell;

  @override
  ConsumerState<_LiveTabs> createState() => _LiveTabsState();
}

class _LiveTabsState extends ConsumerState<_LiveTabs> {
  bool _creating = false;

  Future<void> _startRoom(BuildContext context, LiveVoice voice) async {
    if (_creating || voice.busy) return;
    setState(() => _creating = true);
    try {
      final id = await showCreateRoomSheet(context, allowRoomSwitch: true);
      if (id != null && context.mounted) {
        // Restore the original branch underneath the immersive room route.
        unawaited(context.push<void>('/room/${Uri.encodeComponent(id)}'));
      }
    } finally {
      if (mounted) setState(() => _creating = false);
    }
  }

  @override
  Widget build(BuildContext c) {
    final unread = ref.watch(unreadCountProvider).asData?.value ?? 0;
    final unreadChats = ref.watch(dmUnreadProvider).asData?.value ?? 0;
    final voice = ref.watch(liveVoiceProvider);
    final profile = ref.watch(memberProfileProvider).asData?.value;
    final imageOrigin = Uri.tryParse(
      ref.watch(configurationProvider).userOrigin,
    );
    final avatar = profile?.avatarUrl == null
        ? null
        : PersonAvatar(
            profile!.name,
            radius: 12,
            imageOrigin: imageOrigin,
            imageUrl: profile.avatarUrl,
          );
    final alertBadge = unread > 0 ? c.l.navUnreadAlerts(unread) : null;
    Widget alerts(IconData icon) => sadaNavigationBadge(c, icon, unread);
    final items =
        <({String label, String? hint, Widget icon, Widget selectedIcon})>[
          (
            label: c.l.rooms,
            hint: null,
            icon: const Icon(Icons.graphic_eq),
            selectedIcon: const Icon(Icons.graphic_eq),
          ),
          (
            label: c.l.people,
            hint: null,
            icon: const Icon(Icons.people_outline),
            selectedIcon: const Icon(Icons.people),
          ),
          (
            label: c.l.chats,
            hint: unreadChats > 0 ? '${c.l.unread}: $unreadChats' : null,
            icon: sadaNavigationBadge(
              c,
              Icons.chat_bubble_outline,
              unreadChats,
              communication: true,
            ),
            selectedIcon: sadaNavigationBadge(
              c,
              Icons.chat_bubble,
              unreadChats,
              communication: true,
            ),
          ),
          (
            label: c.l.alerts,
            hint: alertBadge,
            icon: alerts(Icons.notifications_none),
            selectedIcon: alerts(Icons.notifications),
          ),
          (
            label: c.l.profile,
            hint: null,
            icon: avatar ?? const Icon(Icons.person_outline),
            selectedIcon: avatar ?? const Icon(Icons.person),
          ),
        ];
    final shell = widget.shell;
    void select(int index) {
      if (index != shell.currentIndex) shell.goBranch(index);
    }

    return LayoutBuilder(
      builder: (c, box) {
        final wide = box.maxWidth >= SadaBreakpoints.navigationRail;
        final keyboard = MediaQuery.viewInsetsOf(c).bottom > 0;
        final behindAppleTabs =
            !wide &&
            !keyboard &&
            shell.currentIndex != 0 &&
            SadaPlatformNavigation.usesAppleBar(c);
        return Scaffold(
          extendBody: behindAppleTabs,
          body: Row(
            children: [
              if (wide)
                SafeArea(
                  child: ListenableBuilder(
                    listenable: voice,
                    builder: (_, _) => NavigationRail(
                      selectedIndex: shell.currentIndex,
                      onDestinationSelected: select,
                      labelType: NavigationRailLabelType.all,
                      scrollable: true,
                      leading: Padding(
                        padding: const EdgeInsets.only(bottom: Space.lg),
                        child: IconButton.filled(
                          tooltip: c.l.createRoom,
                          onPressed: _creating || voice.busy
                              ? null
                              : () => _startRoom(c, voice),
                          style: SadaExpressiveNavigation.createButtonStyle(c),
                          icon: const Icon(Icons.add),
                        ),
                      ),
                      destinations: [
                        for (final item in items)
                          NavigationRailDestination(
                            icon: item.icon,
                            selectedIcon: item.selectedIcon,
                            label: Semantics(
                              hint: item.hint,
                              child: Text(item.label),
                            ),
                          ),
                      ],
                    ),
                  ),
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
                    LiveInRoomBanner(
                      voice: voice,
                      compact: keyboard || shell.currentIndex == 2,
                      includeBottomInset: wide || keyboard || behindAppleTabs,
                    ),
                  ],
                ),
              ),
            ],
          ),
          bottomNavigationBar: wide || keyboard
              ? null
              : ListenableBuilder(
                  listenable: voice,
                  builder: (_, _) => SadaPlatformNavigation(
                    chatBadge: unreadChats,
                    alertBadge: unread,
                    showCreate: shell.currentIndex != 2,
                    destinations: items,
                    selectedIndex: shell.currentIndex,
                    onSelect: select,
                    createLabel: c.l.createRoom,
                    onCreate: _creating || voice.busy
                        ? null
                        : () => _startRoom(c, voice),
                  ),
                ),
        );
      },
    );
  }
}
