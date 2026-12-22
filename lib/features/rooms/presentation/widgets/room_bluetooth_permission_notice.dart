import 'package:sadafm_mobile/design_system/loading_indicator.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/rooms/data/room_bluetooth_permission.dart';

class RoomBluetoothPermissionNotice extends StatelessWidget {
  const RoomBluetoothPermissionNotice({
    super.key,
    required this.state,
    required this.busy,
    required this.onRetry,
    required this.onOpenSettings,
  });

  final RoomBluetoothPermissionState state;
  final bool busy;
  final Future<void> Function() onRetry;
  final Future<void> Function() onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final permanent = state == RoomBluetoothPermissionState.permanentlyDenied;
    final message = switch (state) {
      RoomBluetoothPermissionState.denied => context.l.bluetoothAudioDenied,
      RoomBluetoothPermissionState.permanentlyDenied =>
        context.l.bluetoothAudioPermanentlyDenied,
      RoomBluetoothPermissionState.failed =>
        context.l.bluetoothAudioPermissionFailed,
      _ => null,
    };
    if (message == null) return const SizedBox.shrink();

    return Semantics(
      liveRegion: true,
      child: Material(
        color: context.colors.primaryContainer,
        shape: SadaShapes.medium,
        child: Padding(
          padding: const EdgeInsets.all(Space.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.bluetooth_disabled_outlined,
                    color: context.colors.onPrimaryContainer,
                  ),
                  const SizedBox(width: Space.sm),
                  Expanded(
                    child: Text(
                      message,
                      style: context.text.bodyMedium?.copyWith(
                        color: context.colors.onPrimaryContainer,
                      ),
                    ),
                  ),
                ],
              ),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: busy
                    ? const SizedBox(
                        height: 24,
                        width: 24,
                        child: SadaLoadingIndicator(strokeWidth: 2),
                      )
                    : TextButton(
                        onPressed: permanent ? onOpenSettings : onRetry,
                        child: Text(
                          permanent
                              ? context.l.openAppSettings
                              : context.l.retryBluetoothPermission,
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
