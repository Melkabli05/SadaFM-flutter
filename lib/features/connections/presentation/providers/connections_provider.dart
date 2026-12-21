import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadafm_mobile/features/people/data/demo_people.dart';

const demoFollowers = {'chadia', 'negan'};
final blocksProvider = NotifierProvider<Blocks, Set<String>>(Blocks.new);

class Blocks extends Notifier<Set<String>> {
  @override
  Set<String> build() => {};
  void block(String id) {
    if (!demoPeople.any((p) => p.id == id)) return;
    ref.read(followsProvider.notifier).remove(id);
    state = {...state, id};
  }

  void unblock(String id) => state = {...state}..remove(id);
}

final followsProvider = NotifierProvider<Follows, Set<String>>(Follows.new);

class Follows extends Notifier<Set<String>> {
  @override
  Set<String> build() => {'chadia'};
  void toggle(String id) {
    if (ref.read(blocksProvider).contains(id) ||
        !demoPeople.any((p) => p.id == id)) {
      return;
    }
    state = state.contains(id) ? ({...state}..remove(id)) : {...state, id};
  }

  void remove(String id) => state = {...state}..remove(id);
}

final demoMutedLiveAlertsProvider =
    NotifierProvider<DemoMutedLiveAlerts, Set<String>>(DemoMutedLiveAlerts.new);

class DemoMutedLiveAlerts extends Notifier<Set<String>> {
  @override
  Set<String> build() => const {};

  void toggle(String id) =>
      state = state.contains(id) ? ({...state}..remove(id)) : {...state, id};
}
