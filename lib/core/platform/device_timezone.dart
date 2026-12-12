import 'dart:async';

import 'package:flutter/services.dart';

const _deviceTimezoneChannel = MethodChannel('sadafm/device_timezone');

Future<String?> currentIanaTimezone() async {
  try {
    final timezone = await _deviceTimezoneChannel
        .invokeMethod<String>('currentIanaTimezone')
        .timeout(const Duration(seconds: 2));
    if (timezone == null || timezone.isEmpty || timezone.contains(' ')) {
      return null;
    }
    return timezone;
  } on MissingPluginException {
    return null;
  } on PlatformException {
    return null;
  } on TimeoutException {
    return null;
  }
}
