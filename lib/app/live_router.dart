import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/auth/presentation/widgets/account_gate.dart';
import 'package:sadafm_mobile/features/discovery/presentation/screens/live_discovery_screen.dart';
import 'package:sadafm_mobile/features/discovery/presentation/providers/live_directory_provider.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/create_room_sheet.dart';
import 'package:sadafm_mobile/features/rooms/presentation/screens/live_room_screen.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/live_voice_provider.dart';
import 'package:sadafm_mobile/features/people/presentation/screens/member_directory_screen.dart';
import 'package:sadafm_mobile/features/people/presentation/providers/member_directory.dart';
import 'package:sadafm_mobile/features/profile/presentation/screens/account_profile_screen.dart';
import 'package:sadafm_mobile/features/achievements/presentation/screens/earned_badges_screen.dart';
import 'package:sadafm_mobile/features/notifications/presentation/screens/live_alerts_screen.dart';
import 'package:sadafm_mobile/features/notifications/presentation/providers/live_inbox.dart';
import 'package:sadafm_mobile/features/settings/presentation/screens/account_settings_screen.dart';
import 'package:sadafm_mobile/features/settings/presentation/providers/account_preferences.dart';

import 'package:sadafm_mobile/features/connections/presentation/screens/blocked_members_screen.dart';
import 'package:sadafm_mobile/features/profile/presentation/screens/public_member_screen.dart';

const _mainTabPaths = {'/rooms', '/people', '/alerts', '/profile'};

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
            path: '/room/:id',
            builder: (c, s) => LiveRoomScreen(s.pathParameters['id']!),
          ),
          GoRoute(
            path: '/settings',
            builder: (c, s) => const AccountSettingsScreen(),
          ),
          GoRoute(
            path: '/achievements',
            builder: (c, s) => const EarnedBadgesScreen(),
          ),
          GoRoute(
            path: '/people/:id',
            builder: (c, s) => PublicMemberScreen(s.pathParameters['id']!),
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
  @override
  void initState() {
    super.initState();
    lifecycle = AppLifecycleListener(
      onResume: () {
        ref.invalidate(liveDirectoryProvider);
        ref.invalidate(inboxEventsProvider);
        ref.invalidate(inboxPageProvider);
        ref.invalidate(unreadCountProvider);
        ref.invalidate(memberPageProvider);
        ref.invalidate(accountPreferencesProvider);
        final voice = ref.read(liveVoiceProvider);
        unawaited(voice.refreshBluetoothPermission());
        voice.refresh();
      },
    );
  }

  @override
  void dispose() {
    lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext c) {
    ref.listen(inboxEventsProvider, (_, event) {
      if (event.hasValue) {
        ref.invalidate(inboxPageProvider);
        ref.invalidate(unreadCountProvider);
      }
    });
    final voice = ref.watch(liveVoiceProvider);
    return Scaffold(
      body: Column(
        children: [
          Expanded(child: widget.child),
          if (!_mainTabPaths.contains(widget.path))
            _LiveRoomReturnBar(voice: voice, path: widget.path),
        ],
      ),
    );
  }
}

class _LiveRoomReturnBar extends StatelessWidget {
  const _LiveRoomReturnBar({required this.voice, this.path});

  final LiveVoice voice;
  final String? path;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: voice,
    builder: (context, _) {
      final roomId = voice.roomId;
      if (roomId == null || path == '/room/$roomId') {
        return const SizedBox.shrink();
      }
      return Material(
        key: const ValueKey('live-room-return-bar'),
        color: Colors.transparent,
        child: SafeArea(
          top: false,
          minimum: const EdgeInsets.fromLTRB(12, 4, 12, 8),
          child: AnimatedContainer(
            duration: SadaMotion.duration(context, SadaMotion.standard),
            curve: SadaMotion.effectsCurve,
            decoration: ShapeDecoration(
              color: voice.connected
                  ? context.colors.primaryContainer
                  : context.colors.secondaryContainer,
              shape: SadaShapes.expressiveSurface,
            ),
            child: InkWell(
              customBorder: SadaShapes.expressiveSurface,
              onTap: () => context.push('/room/$roomId'),
              child: Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(12, 8, 8, 8),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: ShapeDecoration(
                        color: context.colors.surfaceContainerLowest,
                        shape: const CircleBorder(),
                      ),
                      child: Icon(
                        voice.connected ? Icons.graphic_eq : Icons.headset_off,
                        color: voice.connected
                            ? context.colors.primary
                            : context.colors.onSecondaryContainer,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            voice.joined?.room.title ?? context.l.returnRoom,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: context.text.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: voice.connected
                                  ? context.colors.onPrimaryContainer
                                  : context.colors.onSecondaryContainer,
                            ),
                          ),
                          Wrap(
                            spacing: Space.xs,
                            runSpacing: 0,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                voice.connected
                                    ? context.l.connected
                                    : voice.reconnecting
                                    ? context.l.reconnecting
                                    : context.l.reconnect,
                                style: context.text.labelMedium?.copyWith(
                                  color: voice.connected
                                      ? context.colors.onPrimaryContainer
                                      : context.colors.onSecondaryContainer,
                                ),
                              ),
                              if (voice.connected && voice.mayPublish)
                                Text(
                                  '· ${voice.micOn ? context.l.micOn : context.l.micOff}',
                                  style: context.text.labelMedium?.copyWith(
                                    color: voice.connected
                                        ? context.colors.onPrimaryContainer
                                        : context.colors.onSecondaryContainer,
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    if (voice.connected && voice.mayPublish)
                      IconButton.filledTonal(
                        tooltip: voice.micOn
                            ? context.l.mute
                            : context.l.unmute,
                        onPressed: () => voice.microphone(!voice.micOn),
                        icon: Icon(voice.micOn ? Icons.mic : Icons.mic_off),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
}

class _LiveTabs extends ConsumerWidget {
  const _LiveTabs(this.shell);
  final StatefulNavigationShell shell;
  @override
  Widget build(BuildContext c, WidgetRef ref) {
    final unread = ref.watch(unreadCountProvider).asData?.value ?? 0;
    final voice = ref.watch(liveVoiceProvider);
    final canStartRoom =
        shell.currentIndex == 0 && voice.roomId == null && !voice.busy;
    final items = [
      (Icons.spatial_audio_off_outlined, c.l.rooms),
      (Icons.people_outline, c.l.people),
      (Icons.notifications_none, c.l.alerts),
      (Icons.person_outline, c.l.profile),
    ];
    Widget icon(int i) => i == 2 && unread > 0
        ? Badge.count(count: unread, child: Icon(items[i].$1))
        : Icon(items[i].$1);
    void select(int i) => shell.goBranch(i);
    Future<void> startRoom() async {
      final id = await showCreateRoomSheet(c);
      if (id != null && c.mounted) {
        await c.push('/room/${Uri.encodeComponent(id)}');
      }
    }

    return LayoutBuilder(
      builder: (c, box) {
        final wide = box.maxWidth >= SadaBreakpoints.navigationRail;
        return Scaffold(
          body: Row(
            children: [
              if (wide)
                SafeArea(
                  child: NavigationRail(
                    selectedIndex: shell.currentIndex,
                    onDestinationSelected: select,
                    labelType: NavigationRailLabelType.all,
                    trailing: canStartRoom
                        ? Padding(
                            padding: const EdgeInsets.only(top: Space.lg),
                            child: FloatingActionButton(
                              tooltip: c.l.startARoom,
                              onPressed: startRoom,
                              child: const Icon(Icons.add),
                            ),
                          )
                        : null,
                    destinations: [
                      for (var i = 0; i < items.length; i++)
                        NavigationRailDestination(
                          icon: icon(i),
                          label: Text(items[i].$2),
                        ),
                    ],
                  ),
                ),
              Expanded(
                child: Column(
                  children: [
                    Expanded(child: shell),
                    _LiveRoomReturnBar(voice: voice),
                  ],
                ),
              ),
            ],
          ),
          bottomNavigationBar: wide
              ? null
              : SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(12, 4, 12, 8),
                    child: Row(
                      children: [
                        Expanded(
                          child: Material(
                            color: c.colors.surfaceContainerLow,
                            shape: SadaShapes.extraExtraLarge,
                            clipBehavior: Clip.antiAlias,
                            child: SadaBottomNavigationBar(
                              selectedIndex: shell.currentIndex,
                              onDestinationSelected: select,
                              destinations: [
                                for (var i = 0; i < items.length; i++)
                                  NavigationDestination(
                                    icon: icon(i),
                                    label: items[i].$2,
                                  ),
                              ],
                            ),
                          ),
                        ),
                        if (canStartRoom) ...[
                          const SizedBox(width: Space.sm),
                          if (box.maxWidth >= 500 &&
                              !SadaLayout.stacksForLargeText(c))
                            FloatingActionButton.extended(
                              tooltip: c.l.startARoom,
                              onPressed: startRoom,
                              icon: const Icon(Icons.add),
                              label: Text(c.l.startARoom),
                            )
                          else
                            FloatingActionButton(
                              tooltip: c.l.startARoom,
                              onPressed: startRoom,
                              child: const Icon(Icons.add),
                            ),
                        ],
                      ],
                    ),
                  ),
                ),
        );
      },
    );
  }
}
