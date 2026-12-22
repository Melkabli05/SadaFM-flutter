import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Tracks whether the floating bottom navigation capsule is tucked while
/// scrolling the Rooms discovery feed. Only consulted on the Rooms tab; the
/// Create room (+) button and active-room mini-player are never affected.
class RoomsNavTuckNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void tuck() {
    if (!state) state = true;
  }

  void reveal() {
    if (state) state = false;
  }
}

final roomsNavTuckProvider = NotifierProvider<RoomsNavTuckNotifier, bool>(
  RoomsNavTuckNotifier.new,
);
