import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart' as cupertino;
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/expressive_navigation.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';

typedef SadaTabDestination = ({
  String label,
  String? hint,
  Widget icon,
  Widget selectedIcon,
});

/// Platform chrome only. The calling shell owns tabs, history and room audio.
class SadaPlatformNavigation extends StatelessWidget {
  const SadaPlatformNavigation({
    required this.destinations,
    required this.selectedIndex,
    required this.onSelect,
    required this.chatBadge,
    required this.alertBadge,
    required this.createLabel,
    required this.onCreate,
    this.showCreate = false,
    this.capsuleTucked = false,
    this.onCapsuleFocusChanged,
    super.key,
  });

  final List<SadaTabDestination> destinations;
  final int selectedIndex;
  final ValueChanged<int> onSelect;
  final int chatBadge, alertBadge;
  final String createLabel;
  final VoidCallback? onCreate;
  final bool showCreate, capsuleTucked;
  final ValueChanged<bool>? onCapsuleFocusChanged;

  static bool usesAppleBar(BuildContext context) =>
      !kIsWeb && Theme.of(context).platform == TargetPlatform.iOS;

  static bool usesMobileBar(BuildContext context) =>
      usesAppleBar(context) ||
      (!kIsWeb && Theme.of(context).platform == TargetPlatform.android);

  @override
  Widget build(BuildContext context) {
    if (usesAppleBar(context)) {
      return _AppleTabs(
        destinations: destinations,
        selectedIndex: selectedIndex,
        onSelect: onSelect,
        chatBadge: chatBadge,
        alertBadge: alertBadge,
      );
    }
    final android = usesMobileBar(context);
    if (!android || SadaLayout.stacksForLargeText(context, at: 14)) {
      // Preserve the full text scale and tap targets on very large Android
      // layouts. Desktop and web previews keep their existing dock.
      return SadaExpressiveNavigation(
        destinations: destinations,
        selectedIndex: selectedIndex,
        onSelect: onSelect,
        showCreate: !android && showCreate,
        capsuleTucked: !android && capsuleTucked,
        onCapsuleFocusChanged: android ? null : onCapsuleFocusChanged,
        enableScrub: !android,
        createLabel: createLabel,
        onCreate: onCreate,
      );
    }
    return NavigationBar(
      key: const ValueKey('sada-material-tabs'),
      height: Space.xxxxl + Space.lg,
      backgroundColor: context.colors.surfaceContainer,
      indicatorColor: context.colors.primaryContainer,
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      animationDuration: SadaMotion.duration(context, SadaMotion.standard),
      selectedIndex: selectedIndex,
      onDestinationSelected: (index) {
        if (index != selectedIndex) onSelect(index);
      },
      destinations: [
        for (final (index, item) in destinations.indexed)
          NavigationDestination(
            key: ValueKey('sada-nav-destination-$index'),
            icon: item.icon,
            selectedIcon: item.selectedIcon,
            label: item.label,
            tooltip: item.hint == null
                ? item.label
                : '${item.label} · ${item.hint}',
          ),
      ],
    );
  }
}

/// Keep Create in the pinned Rooms toolbar, clear of room rows and player.
class SadaRoomToolbarCreate extends StatelessWidget {
  const SadaRoomToolbarCreate({required this.onPressed, super.key});

  final VoidCallback? onPressed;

  static bool visible(BuildContext context) =>
      SadaPlatformNavigation.usesMobileBar(context) &&
      MediaQuery.sizeOf(context).width < SadaBreakpoints.navigationRail;

  @override
  Widget build(BuildContext context) {
    final label = context.l.createRoom;
    const targetKey = ValueKey('sada-nav-create');
    if (!SadaPlatformNavigation.usesAppleBar(context)) {
      return IconButton.filledTonal(
        key: targetKey,
        tooltip: label,
        style: IconButton.styleFrom(
          backgroundColor: context.colors.primaryContainer,
          foregroundColor: context.colors.onPrimaryContainer,
        ),
        onPressed: onPressed,
        icon: const Icon(Icons.add),
      );
    }
    return Tooltip(
      message: label,
      child: SizedBox.square(
        dimension: Space.xxxxl,
        child: cupertino.CupertinoButton(
          key: targetKey,
          padding: EdgeInsets.zero,
          onPressed: onPressed,
          child: Icon(
            Icons.add_rounded,
            color: context.colors.primary,
            semanticLabel: label,
          ),
        ),
      ),
    );
  }
}

class _AppleTabs extends StatefulWidget {
  const _AppleTabs({
    required this.destinations,
    required this.selectedIndex,
    required this.onSelect,
    required this.chatBadge,
    required this.alertBadge,
  });

  final List<SadaTabDestination> destinations;
  final int selectedIndex;
  final ValueChanged<int> onSelect;
  final int chatBadge, alertBadge;

  @override
  State<_AppleTabs> createState() => _AppleTabsState();
}

enum _AppleTab {
  rooms('waveform', 'waveform'),
  people('person.2', 'person.2.fill'),
  chats('bubble.left', 'bubble.left.fill'),
  alerts('bell', 'bell.fill'),
  profile('person.crop.circle', 'person.crop.circle.fill');

  const _AppleTab(this.icon, this.selectedIcon);
  final String icon, selectedIcon;
}

class _AppleTabsState extends State<_AppleTabs> {
  static const _platform = MethodChannel('sadafm/native_tabs');
  static const _viewType = 'sadafm/native_tabs/bar';
  // This is a property of the installed binary and OS, not the current route.
  static Future<bool>? _capability;
  static bool? _available;
  MethodChannel? _view;
  bool _bridgeFailed = false;

  static Future<bool> _detect() async {
    try {
      return _available =
          await _platform.invokeMethod<bool>('isAvailable') == true;
    } on PlatformException {
      return _available = false;
    } on MissingPluginException {
      return _available = false;
    }
  }

  @override
  void initState() {
    super.initState();
    if (_available == null) {
      unawaited(
        (_capability ??= _detect()).then((_) {
          if (mounted) setState(() {});
        }),
      );
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    unawaited(_sync());
  }

  @override
  void didUpdateWidget(covariant _AppleTabs oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.selectedIndex != oldWidget.selectedIndex ||
        widget.chatBadge != oldWidget.chatBadge ||
        widget.alertBadge != oldWidget.alertBadge ||
        !listEquals(
          widget.destinations.map((item) => item.label).toList(),
          oldWidget.destinations.map((item) => item.label).toList(),
        )) {
      unawaited(_sync());
    }
  }

  String? _badgeFor(_AppleTab tab) {
    final count = switch (tab) {
      _AppleTab.chats => widget.chatBadge,
      _AppleTab.alerts => widget.alertBadge,
      _ => 0,
    };
    return count == 0 ? null : (count > 99 ? '99+' : '$count');
  }

  Map<String, Object?> _payload() => {
    'selectedId': _AppleTab.values[widget.selectedIndex].name,
    'rtl': Directionality.of(context) == TextDirection.rtl,
    'dark': Theme.of(context).brightness == Brightness.dark,
    'items': [
      for (final (index, tab) in _AppleTab.values.indexed)
        {
          'id': tab.name,
          'label': widget.destinations[index].label,
          'icon': tab.icon,
          'selectedIcon': tab.selectedIcon,
          'badge': _badgeFor(tab),
        },
    ],
  };

  Future<void> _sync() async {
    final channel = _view;
    if (channel == null || _bridgeFailed) return;
    try {
      await channel.invokeMethod<void>('update', _payload());
    } on PlatformException {
      if (mounted && identical(channel, _view)) {
        setState(() => _bridgeFailed = true);
      }
    } on MissingPluginException {
      if (mounted && identical(channel, _view)) {
        setState(() => _bridgeFailed = true);
      }
    }
  }

  void _detach() {
    _view?.setMethodCallHandler(null);
    _view = null;
  }

  void _attached(int id) {
    if (!mounted) return;
    _detach();
    _view = MethodChannel('$_viewType/$id')
      ..setMethodCallHandler((call) async {
        if (call.method != 'select' || !mounted) return;
        final index = _AppleTab.values.indexWhere(
          (tab) => tab.name == call.arguments,
        );
        if (index >= 0 && index < widget.destinations.length) _select(index);
      });
    unawaited(_sync());
  }

  void _select(int index) {
    if (index != widget.selectedIndex) widget.onSelect(index);
  }

  @override
  void dispose() {
    _detach();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final native =
        _available == true &&
        !_bridgeFailed &&
        widget.destinations.length == _AppleTab.values.length;
    if (!native && SadaLayout.stacksForLargeText(context, at: 14)) {
      return SadaExpressiveNavigation(
        key: const ValueKey('sada-cupertino-large-tabs'),
        destinations: widget.destinations,
        selectedIndex: widget.selectedIndex,
        onSelect: _select,
        createLabel: context.l.createRoom,
        onCreate: null,
        showCreate: false,
        enableScrub: false,
      );
    }
    return SafeArea(
      top: false,
      child: SizedBox(
        height: SadaLayout.stacksForLargeText(context, at: 14)
            ? Space.xxxxl + Space.xxxl
            : Space.xxxxl + Space.lg,
        child: native
            ? UiKitView(
                key: const ValueKey('sada-uikit-tabs'),
                viewType: _viewType,
                creationParams: _payload(),
                creationParamsCodec: const StandardMessageCodec(),
                layoutDirection: Directionality.of(context),
                onPlatformViewCreated: _attached,
              )
            : cupertino.CupertinoTabBar(
                key: const ValueKey('sada-cupertino-tabs'),
                backgroundColor: context.colors.surface,
                activeColor: context.colors.primary,
                inactiveColor: context.colors.onSurfaceVariant,
                currentIndex: widget.selectedIndex,
                onTap: _select,
                items: [
                  for (final (index, item) in widget.destinations.indexed)
                    BottomNavigationBarItem(
                      label: item.label,
                      icon: Semantics(
                        key: ValueKey('sada-nav-destination-$index'),
                        hint: item.hint,
                        child: item.icon,
                      ),
                      activeIcon: Semantics(
                        key: ValueKey('sada-nav-destination-$index-active'),
                        hint: item.hint,
                        child: item.selectedIcon,
                      ),
                    ),
                ],
              ),
      ),
    );
  }
}
