import 'package:flutter/widgets.dart';

/// Carries the keyboard state through a Scaffold that already applied its inset.
class SadaKeyboardVisibility extends InheritedWidget {
  const SadaKeyboardVisibility({
    required this.visible,
    required super.child,
    super.key,
  });

  final bool visible;

  static bool visibleOf(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<SadaKeyboardVisibility>()
          ?.visible ??
      MediaQuery.viewInsetsOf(context).bottom > 0;

  @override
  bool updateShouldNotify(SadaKeyboardVisibility oldWidget) =>
      visible != oldWidget.visible;
}
