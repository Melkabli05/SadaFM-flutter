import 'package:flutter/services.dart';

/// Device-local inbox presentation preference, scoped to the signed-in account.
const _channel = MethodChannel('sadafm/dm_pins');

Future<Set<String>> readDmPins(String account) async =>
    (await _channel.invokeListMethod<String>('read', account) ?? []).toSet();

Future<void> setDmPinned(String account, String conversation, bool pinned) =>
    _channel.invokeMethod<void>('set', {
      'account': account,
      'conversation': conversation,
      'pinned': pinned,
    });
