import 'package:flutter_riverpod/flutter_riverpod.dart';

final alertsProvider = NotifierProvider<AlertsController, Set<int>>(
  AlertsController.new,
);
final visibleAlertsProvider = NotifierProvider<VisibleAlerts, Set<int>>(
  VisibleAlerts.new,
);

class AlertsController extends Notifier<Set<int>> {
  @override
  Set<int> build() => {0, 1};
  void read(int id) => state = {...state}..remove(id);
  void unread(int id) {
    if (ref.read(visibleAlertsProvider).contains(id)) state = {...state, id};
  }

  void readAll() => state = {};
}

class VisibleAlerts extends Notifier<Set<int>> {
  @override
  Set<int> build() => {0, 1, 2, 3, 4};
  void remove(int id) {
    state = {...state}..remove(id);
    ref.read(alertsProvider.notifier).read(id);
  }

  void restore(int id, bool wasUnread) {
    state = {...state, id};
    if (wasUnread) ref.read(alertsProvider.notifier).unread(id);
  }

  void clear() {
    state = {};
    ref.read(alertsProvider.notifier).readAll();
  }
}
