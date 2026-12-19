import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/expressive_navigation.dart';
import 'package:sadafm_mobile/features/chats/presentation/providers/dm_providers.dart';
import 'package:sadafm_mobile/features/chats/presentation/screens/live_dm_inbox_screen.dart';
import 'package:sadafm_mobile/features/chats/presentation/screens/live_dm_thread_screen.dart';
import 'package:sadafm_mobile/features/chats/presentation/screens/dm_message_context_screen.dart';
import 'package:sadafm_mobile/features/auth/presentation/providers/session_provider.dart';
import 'package:sadafm_mobile/features/profile/presentation/providers/member_profile_provider.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/leave_live_room.dart';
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
            builder: (c, s) => LiveDmThreadScreen(s.pathParameters['id']!),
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
        ref.read(memberRelationshipChangesProvider.notifier).clear();
        ref.invalidate(memberRelationshipProvider);
        ref.invalidate(inboxPageProvider);
        ref.invalidate(unreadCountProvider);
        ref.invalidate(dmUnreadProvider);
        ref.invalidate(dmInboxProvider);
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
        ref.invalidate(memberPageProvider);
      } else {
        if (signal.refresh) {
          ref.read(memberRelationshipChangesProvider.notifier).clear();
          ref.invalidate(memberRelationshipProvider);
          ref.invalidate(dmUnreadProvider);
          ref.invalidate(dmInboxProvider);
        }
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

class _LiveRoomReturnBar extends ConsumerWidget {
  const _LiveRoomReturnBar({required this.voice, this.path});

  final LiveVoice voice;
  final String? path;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileId = ref.watch(memberProfileProvider).asData?.value?.id;
    return ListenableBuilder(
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
                color: context.colors.surfaceContainer,
                shape: SadaShapes.surface,
              ),
              child: InkWell(
                customBorder: SadaShapes.surface,
                onTap: () => context.push('/room/$roomId'),
                child: Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(12, 8, 8, 8),
                  child: Row(
                    children: [
                      SadaAccentIcon(
                        icon: voice.connected
                            ? Icons.graphic_eq
                            : Icons.headset_off,
                        accent: SadaAccent.ocean,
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
                                color: context.colors.onSurface,
                              ),
                            ),
                            Wrap(
                              spacing: Space.xs,
                              runSpacing: 0,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                SadaStatusCue(
                                  icon: voice.connected
                                      ? Icons.sensors
                                      : Icons.sync,
                                  label: voice.connected
                                      ? context.l.connected
                                      : voice.reconnecting
                                      ? context.l.reconnecting
                                      : context.l.reconnect,
                                  color: voice.connected
                                      ? context.colors.primary
                                      : context.colors.onSurfaceVariant,
                                ),
                                if (voice.micOn ||
                                    (voice.connected && voice.mayPublish))
                                  Text(
                                    '· ${voice.micOn ? context.l.micOn : context.l.micOff}',
                                    style: context.text.labelMedium?.copyWith(
                                      color: context.colors.onSurfaceVariant,
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      if (voice.micOn || (voice.connected && voice.mayPublish))
                        IconButton.filledTonal(
                          tooltip: voice.micOn
                              ? context.l.mute
                              : context.l.unmute,
                          onPressed: voice.micOn || (voice.fresh && !voice.busy)
                              ? () => voice.microphone(!voice.micOn)
                              : null,
                          style: IconButton.styleFrom(
                            backgroundColor:
                                context.colors.surfaceContainerHigh,
                            foregroundColor: context.colors.onSurface,
                          ),
                          icon: Icon(voice.micOn ? Icons.mic : Icons.mic_off),
                        ),
                      if (profileId != null)
                        IconButton(
                          key: const ValueKey('mini-room-leave'),
                          tooltip: context.l.leave,
                          icon: const Icon(Icons.call_end_outlined),
                          onPressed: voice.busy
                              ? null
                              : () async {
                                  final confirmed = await confirmAction(
                                    context,
                                    context.l.leaveConfirm,
                                    action: context.l.leave,
                                    isDestructive: true,
                                  );
                                  if (confirmed &&
                                      context.mounted &&
                                      voice.roomId == roomId) {
                                    await leaveLiveRoom(
                                      context,
                                      voice,
                                      profileId,
                                    );
                                  }
                                },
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
    Widget alerts(IconData icon) => Badge.count(
      count: unread,
      maxCount: 99,
      isLabelVisible: unread > 0,
      child: Icon(icon),
    );
    final items =
        <({String label, String? hint, Widget icon, Widget selectedIcon})>[
          (
            label: c.l.rooms,
            hint: null,
            icon: const Icon(Icons.spatial_audio_off_outlined),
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
            icon: Badge.count(
              count: unreadChats,
              maxCount: 99,
              isLabelVisible: unreadChats > 0,
              child: const Icon(Icons.chat_bubble_outline),
            ),
            selectedIcon: Badge.count(
              count: unreadChats,
              maxCount: 99,
              isLabelVisible: unreadChats > 0,
              child: const Icon(Icons.chat_bubble),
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
        return Scaffold(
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
                          style: IconButton.styleFrom(
                            fixedSize: const Size.square(
                              SadaExpressiveNavigation.createExtent,
                            ),
                            shape: SadaExpressiveNavigation.createShape,
                          ),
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
                    Expanded(child: shell),
                    _LiveRoomReturnBar(voice: voice),
                  ],
                ),
              ),
            ],
          ),
          bottomNavigationBar: wide || keyboard
              ? null
              : ListenableBuilder(
                  listenable: voice,
                  builder: (_, _) => SadaExpressiveNavigation(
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
