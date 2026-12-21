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
            SwitchListTile.adaptive(
              key: const ValueKey('device-push'),
              contentPadding: const EdgeInsets.symmetric(horizontal: Space.sm),
              minTileHeight: Space.xxxxl,
              minLeadingWidth: Space.lg,
              horizontalTitleGap: Space.sm,
              secondary: const Icon(Icons.phone_android_outlined, size: 20),
              title: Text(context.l.devicePush),
              subtitle: Text(detail),
              value: push.optedIn,
              onChanged:
                  status == PushStatus.unavailable || status == PushStatus.busy
                  ? null
                  : (enabled) async {
                      if (enabled) {
                        await push.enable();
                      } else {
                        await push.disable();
                      }
                    },
            ),
            if (status == PushStatus.waiting || status == PushStatus.failed)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton(
                  onPressed: push.optedIn ? push.retry : push.enable,
                  child: Text(context.l.tryAgain),
                ),
              ),
            if (status == PushStatus.denied)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton(
                  onPressed: openAppSettings,
                  child: Text(context.l.pushOpenSettings),
                ),
              ),
          ],
        );
      },
    );
  }
}
