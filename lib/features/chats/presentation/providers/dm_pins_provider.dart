import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadafm_mobile/features/chats/data/dm_pins.dart';

final dmPinsProvider = FutureProvider.autoDispose.family<Set<String>, String>(
  (ref, account) => readDmPins(account),
  retry: (_, _) => null,
);
