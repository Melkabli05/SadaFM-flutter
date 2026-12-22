import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/expressive_navigation.dart';
import 'package:sadafm_mobile/design_system/keyboard_visibility.dart';
import 'package:sadafm_mobile/design_system/platform_navigation.dart';
import 'package:sadafm_mobile/design_system/theme.dart';

/// Common native tab composition. Routes own navigation and account/session
/// state; this widget only adapts the shell and positions the active room bar.
class SadaTabScaffold extends StatelessWidget {
  const SadaTabScaffold({
    required this.body,
    required this.destinations,
    required this.selectedIndex,
    required this.onSelect,
    required this.createLabel,
    required this.onCreate,
    required this.roomBar,
    required this.chatBadge,
    required this.alertBadge,
    this.extendDiscovery = false,
    this.capsuleTucked = false,
    this.onCapsuleFocusChanged,
    super.key,
  });

  final Widget body;
  final List<SadaTabDestination> destinations;
  final int selectedIndex, chatBadge, alertBadge;
  final ValueChanged<int> onSelect;
  final String createLabel;
  final VoidCallback? onCreate;
  final Widget Function(bool compact, bool includeBottomInset) roomBar;
  final bool extendDiscovery, capsuleTucked;
  final ValueChanged<bool>? onCapsuleFocusChanged;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) {
      final wide = bounds.maxWidth >= SadaBreakpoints.navigationRail;
      final keyboard = MediaQuery.viewInsetsOf(context).bottom > 0;
      final behindAppleTabs =
          !wide &&
          !keyboard &&
          selectedIndex != 0 &&
          SadaPlatformNavigation.usesAppleBar(context);
      final floatingDiscovery =
          extendDiscovery &&
          !wide &&
          !keyboard &&
          selectedIndex == 0 &&
          !SadaPlatformNavigation.usesMobileBar(context);

      return Scaffold(
        extendBody: behindAppleTabs || floatingDiscovery,
        body: Row(
          children: [
            if (wide)
              SafeArea(
                child: NavigationRail(
                  selectedIndex: selectedIndex,
                  onDestinationSelected: onSelect,
                  labelType: NavigationRailLabelType.all,
                  scrollable: true,
                  leading: Padding(
                    padding: const EdgeInsets.only(bottom: Space.lg),
                    child: IconButton.filled(
                      tooltip: createLabel,
                      onPressed: onCreate,
                      style: SadaExpressiveNavigation.createButtonStyle(
                        context,
                      ),
                      icon: const Icon(Icons.add),
                    ),
                  ),
                  destinations: [
                    for (final item in destinations)
                      NavigationRailDestination(
                        icon: item.icon,
                        selectedIcon: item.selectedIcon,
                        label: Semantics(
                          hint: item.hint,
                          child: Text(item.label),
                        ),
                      ),
                  ],
                ),
              ),
            Expanded(
              key: const ValueKey('sada-tab-content'),
              child: Column(
                children: [
                  Expanded(
                    child: SadaKeyboardVisibility(
                      visible: keyboard,
                      child: body,
                    ),
                  ),
                  roomBar(
                    keyboard || selectedIndex == 2,
                    wide || keyboard || behindAppleTabs,
                  ),
                ],
              ),
            ),
          ],
        ),
        bottomNavigationBar: wide || keyboard
            ? null
            : SadaPlatformNavigation(
                chatBadge: chatBadge,
                alertBadge: alertBadge,
                showCreate: selectedIndex != 2,
                capsuleTucked: capsuleTucked,
                onCapsuleFocusChanged: onCapsuleFocusChanged,
                createLabel: createLabel,
                onCreate: onCreate,
                selectedIndex: selectedIndex,
                onSelect: onSelect,
                destinations: destinations,
              ),
      );
    },
  );
}
