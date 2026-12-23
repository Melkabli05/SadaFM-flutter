import 'package:cupertino_ui/cupertino_ui.dart'
    show CupertinoSheetRoute, CupertinoButton;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:sadafm_mobile/design_system/loading_indicator.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/design_system/request_feedback.dart';
import 'package:sadafm_mobile/features/auth/presentation/providers/session_provider.dart';
import 'package:sadafm_mobile/features/profile/presentation/providers/member_profile_provider.dart';
import 'package:sadafm_mobile/features/notifications/presentation/providers/live_inbox.dart';
import 'package:sadafm_mobile/features/profile/presentation/widgets/account_profile_view.dart';
import 'package:sadafm_mobile/features/profile/presentation/widgets/profile_editor_sheet.dart';
import 'package:sadafm_mobile/features/profile/presentation/widgets/profile_live_room_card.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/live_voice_provider.dart';

void openProfileEditorSheet(BuildContext context) =>
    Navigator.restorablePush<void>(context, _profileEditorRoute);

@pragma('vm:entry-point')
Route<void> _profileEditorRoute(BuildContext context, Object? arguments) {
  if (!kIsWeb && Theme.of(context).platform == TargetPlatform.iOS) {
    return CupertinoSheetRoute<void>(
      // Editing is a draft. Close explicitly instead of dropping unsaved
      // changes with a drag gesture. Restorable route/fields are unchanged.
      enableDrag: false,
      showDragHandle: false,
      scrollableBuilder: (context, controller) => Material(
        color: context.colors.surface,
        child: PrimaryScrollController(
          controller: controller,
          child: const _RestoredProfileEditor(),
        ),
      ),
    );
  }
  final navigator = Navigator.of(context);
  final localizations = MaterialLocalizations.of(context);
  return ModalBottomSheetRoute<void>(
    builder: (_) => const _RestoredProfileEditor(),
    capturedThemes: InheritedTheme.capture(
      from: context,
      to: navigator.context,
    ),
    barrierLabel: localizations.scrimLabel,
    barrierOnTapHint: localizations.scrimOnTapHint(
      localizations.bottomSheetLabel,
    ),
    modalBarrierColor: Theme.of(context).bottomSheetTheme.modalBarrierColor,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    shape: SadaShapes.sheet,
    sheetAnimationStyle: SadaMotion.controlSheet(context),
    constraints: const BoxConstraints(maxWidth: 560),
  );
}

class _RestoredProfileEditor extends ConsumerWidget {
  const _RestoredProfileEditor();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    Widget fallback(Widget child) {
      if (ModalRoute.of(context) is! CupertinoSheetRoute) return child;
      return SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: CupertinoButton(
                minimumSize: const Size.square(48),
                onPressed: () => Navigator.pop(context),
                child: Text(context.l.cancel),
              ),
            ),
            Expanded(child: Center(child: child)),
          ],
        ),
      );
    }

    return ref
        .watch(memberProfileProvider)
        .when(
          data: (member) => member == null
              ? fallback(const SizedBox.shrink())
              : ProfileEditorSheet(member: member),
          loading: () => fallback(
            const Center(child: SadaLoadingIndicator(showLabel: true)),
          ),
          error: (error, _) => fallback(
            Padding(
              padding: const EdgeInsets.all(Space.xl),
              child: RequestFeedback(
                error,
                () => ref.invalidate(memberProfileProvider),
              ),
            ),
          ),
        );
  }
}

class AccountProfileScreen extends ConsumerWidget {
  const AccountProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final member = ref.watch(memberProfileProvider).requireValue!;
    final hasUnreadAlerts =
        (ref.watch(unreadCountProvider).asData?.value ?? 0) > 0;
    final hasNewFollowers =
        hasUnreadAlerts &&
        (member.socialStats?.followerCount ?? 0) > 0 &&
        ref.watch(unreadFollowerIdsProvider).isNotEmpty;
    final voice = ref.watch(liveVoiceProvider);
    final imageOrigin = Uri.parse(ref.watch(configurationProvider).userOrigin);

    return Scaffold(
      appBar: AppBar(
        title: Text(context.l.myProfile),
        actions: [
          IconButton(
            tooltip: context.l.notebook,
            icon: const Icon(Icons.bookmark_outline),
            onPressed: () => context.push('/profile/notebook'),
          ),
          IconButton(
            tooltip: context.l.settings,
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => context.push('/settings'),
          ),
        ],
      ),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: voice,
          builder: (context, _) {
            final joined = voice.joined;
            final room =
                voice.connected &&
                    voice.fresh &&
                    joined != null &&
                    voice.roomId == joined.room.id &&
                    joined.hostId == member.id
                ? joined.room
                : null;
            return AccountProfileView(
              member: member,
              hasNewFollowers: hasNewFollowers,
              imageOrigin: imageOrigin,
              roomId: voice.roomId,
              roomHighlight: room == null
                  ? null
                  : ProfileLiveRoomCard(
                      title: room.title,
                      count: room.count,
                      onReturnToRoom: () {
                        if (voice.roomId == room.id) {
                          context.push('/room/${Uri.encodeComponent(room.id)}');
                        }
                      },
                    ),
              onUploadAvatar: (bytes, type) => ref
                  .read(memberProfileProvider.notifier)
                  .uploadAvatar(bytes, type),
              onEditProfile: () => openProfileEditorSheet(context),
              onPreviewProfile: () =>
                  context.push('/people/${Uri.encodeComponent(member.id)}'),
              onOpenFollowers: () => context.push('/followers'),
              onOpenFollowing: () => context.push('/following'),
              onOpenAchievements: () => context.push('/achievements'),
              onSignOut: () async {
                final router = GoRouter.of(context);
                try {
                  if (await ref.read(sessionProvider.notifier).signOut()) {
                    router.go('/rooms');
                  }
                } catch (_) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(context.l.pushSignOutFailed)),
                    );
                  }
                }
              },
            );
          },
        ),
      ),
    );
  }
}
