import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';

enum RoomBluetoothPermissionState {
  notRequested,
  notRequired,
  granted,
  denied,
  permanentlyDenied,
  failed,
}

abstract interface class RoomBluetoothPermission {
  Future<RoomBluetoothPermissionState> request();
  Future<RoomBluetoothPermissionState> status();
}

class NoopRoomBluetoothPermission implements RoomBluetoothPermission {
  const NoopRoomBluetoothPermission();

  @override
  Future<RoomBluetoothPermissionState> request() async =>
      RoomBluetoothPermissionState.notRequired;

  @override
  Future<RoomBluetoothPermissionState> status() async =>
      RoomBluetoothPermissionState.notRequired;
}

class AndroidRoomBluetoothPermission implements RoomBluetoothPermission {
  const AndroidRoomBluetoothPermission();

  bool get _isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  @override
  Future<RoomBluetoothPermissionState> request() async {
    if (!_isAndroid) return RoomBluetoothPermissionState.notRequired;

    final bluetooth = await Permission.bluetooth.request();
    if (!bluetooth.isGranted) return _fromStatus(bluetooth);

    final bluetoothConnect = await Permission.bluetoothConnect.request();
    return _fromStatus(bluetoothConnect);
  }

  @override
  Future<RoomBluetoothPermissionState> status() async {
    if (!_isAndroid) return RoomBluetoothPermissionState.notRequired;

    final bluetooth = await Permission.bluetooth.status;
    if (!bluetooth.isGranted) return _fromStatus(bluetooth);

    final bluetoothConnect = await Permission.bluetoothConnect.status;
    return _fromStatus(bluetoothConnect);
  }

  RoomBluetoothPermissionState _fromStatus(PermissionStatus status) {
    if (status.isGranted) return RoomBluetoothPermissionState.granted;
    if (status.isPermanentlyDenied || status.isRestricted) {
      return RoomBluetoothPermissionState.permanentlyDenied;
    }
    return RoomBluetoothPermissionState.denied;
  }
}
