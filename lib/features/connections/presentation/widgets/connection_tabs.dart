import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';

/// Related destinations within Connections, not a filter toggle.
class ConnectionTabs extends StatelessWidget {
  const ConnectionTabs({this.onTap, super.key});

  final ValueChanged<int>? onTap;

  @override
  Widget build(BuildContext context) => TabBar.secondary(
    onTap: onTap,
    tabs: [
      for (final (index, label) in [
        context.l.followers,
        context.l.following,
      ].indexed)
        Tab(
          height: SadaLayout.stacksForLargeText(context, at: 14)
              ? Space.xxxxl + Space.xxl
              : Space.xxxxl,
          child: Text(
            label,
            key: ValueKey('connection-mode-$index'),
            textAlign: TextAlign.center,
          ),
        ),
    ],
  );
}
