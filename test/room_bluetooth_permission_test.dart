import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sadafm_mobile/features/rooms/data/room_bluetooth_permission.dart';

const _permissionChannel = MethodChannel(
  'flutter.baseflow.com/permissions/methods',
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final permission = const AndroidRoomBluetoothPermission();

  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
    messenger.setMockMethodCallHandler(_permissionChannel, null);
  });

  test(
    'Android room access requests only Bluetooth and connect permissions',
    () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      final requests = <List<int>>[];
      messenger.setMockMethodCallHandler(_permissionChannel, (call) async {
        if (call.method == 'requestPermissions') {
          final requested = List<int>.from(call.arguments as List);
          requests.add(requested);
          return {for (final value in requested) value: 1};
        }
        throw StateError('Unexpected permission method ${call.method}');
      });

      expect(await permission.request(), RoomBluetoothPermissionState.granted);
      expect(requests, [
        [21],
        [30],
      ]);
    },
  );

  test(
    'a permanent Android denial is surfaced for settings recovery',
    () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      messenger.setMockMethodCallHandler(_permissionChannel, (call) async {
        if (call.method != 'requestPermissions') {
          throw StateError('Unexpected permission method ${call.method}');
        }
        final requested = List<int>.from(call.arguments as List);
        return {for (final value in requested) value: value == 30 ? 4 : 1};
      });

      expect(
        await permission.request(),
        RoomBluetoothPermissionState.permanentlyDenied,
      );
    },
  );

  test('other platforms do not request Bluetooth access', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;

    expect(
      await permission.request(),
      RoomBluetoothPermissionState.notRequired,
    );
  });
}
