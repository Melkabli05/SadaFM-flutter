import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/notifications/presentation/providers/push_registration.dart';

class DevicePushTile extends ConsumerWidget {
  const DevicePushTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final push = ref.watch(pushRegistrationProvider);
    return ListenableBuilder(
      listenable: push,
      builder: (context, _) {
        final status = push.status;
        final detail = switch (status) {
          PushStatus.unavailable => context.l.pushUnavailable,
          PushStatus.off => context.l.pushOff,
          PushStatus.busy => context.l.pushWorking,
          PushStatus.waiting => context.l.pushWaiting,
          PushStatus.on => context.l.pushOn,
          PushStatus.denied => context.l.pushDenied,
          PushStatus.failed => context.l.pushFailed,
        };
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              liveRegion: true,
              child: SwitchListTile.adaptive(
                key: const ValueKey('device-push'),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: Space.sm,
                ),
                minTileHeight: Space.xxxxl,
                minLeadingWidth: Space.lg,
                horizontalTitleGap: Space.sm,
                secondary: Icon(switch (Theme.of(context).platform) {
                  TargetPlatform.iOS ||
                  TargetPlatform.macOS => Icons.phone_iphone,
                  _ => Icons.phone_android_outlined,
                }, size: 20),
                thumbIcon: WidgetStateProperty.resolveWith(
                  (states) => states.contains(WidgetState.selected)
                      ? const Icon(Icons.check, size: 16)
                      : null,
                ),
                title: Text(
                  context.l.devicePush,
                  style: context.text.bodyMedium?.copyWith(
                    color: context.colors.onSurface,
                  ),
                ),
                // The disabled switch communicates unavailability. Its explanation
                // is information, so it must stay readable.
                subtitle: Text(
                  detail,
                  style: context.text.bodySmall?.copyWith(
                    color: context.colors.onSurfaceVariant,
                  ),
                ),
                value: push.optedIn,
                onChanged:
                    status == PushStatus.unavailable ||
                        status == PushStatus.busy
                    ? null
                    : (enabled) async {
                        if (enabled) {
                          await push.enable();
                        } else {
                          await push.disable();
                        }
                      },
              ),
            ),
            if (status == PushStatus.waiting || status == PushStatus.failed)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton.icon(
                  icon: const Icon(Icons.refresh),
                  onPressed: push.optedIn ? push.retry : push.enable,
                  label: Text(context.l.tryAgain),
                ),
              ),
            if (status == PushStatus.denied)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton.icon(
                  icon: const Icon(Icons.settings_outlined),
                  onPressed: openAppSettings,
                  label: Text(context.l.pushOpenSettings),
                ),
              ),
          ],
        );
      },
    );
  }
}
