import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';

/// Keep the categories available on long feeds. Short windows and enlarged
/// text scroll the controls with the inbox so they never crowd out the rows.
class AlertsInbox<T> extends StatelessWidget {
  const AlertsInbox({
    required this.options,
    required this.value,
    required this.onChanged,
    required this.children,
    this.onRefresh,
    super.key,
  });

  final Map<T, String> options;
  final T value;
  final ValueChanged<T>? onChanged;
  final List<Widget> children;
  final Future<void> Function()? onRefresh;

  @override
  Widget build(BuildContext context) => SafeArea(
    child: LayoutBuilder(
      builder: (context, bounds) {
        final inset = SadaLayout.pageInset(bounds.maxWidth);
        final large = SadaLayout.stacksForLargeText(context, at: 14);
        // A filter row may wrap on compact phones or in French/Arabic.
        // In a short viewport, leave the entire inbox scrollable.
        final pinHeight = bounds.maxWidth < SadaBreakpoints.extraCompact
            ? 480.0
            : 360.0;
        final pinned = !large && bounds.maxHeight >= pinHeight;
        final filters = Wrap(
          spacing: Space.xs,
          runSpacing: Space.xxs,
          children: [
            for (final entry in options.entries)
              ChoiceChip(
                key: ValueKey(entry.key),
                label: Text(entry.value, textAlign: TextAlign.center),
                selected: value == entry.key,
                showCheckmark: true,
                selectedColor: context.colors.primaryContainer,
                checkmarkColor: context.colors.onPrimaryContainer,
                backgroundColor: Colors.transparent,
                shape: value == entry.key ? SadaShapes.pill : SadaShapes.small,
                side: entry.key == value
                    ? BorderSide.none
                    : BorderSide(color: context.colors.outline),
                chipAnimationStyle: SadaMotion.shouldReduceMotion(context)
                    ? ChipAnimationStyle(
                        enableAnimation: AnimationStyle.noAnimation,
                        selectAnimation: AnimationStyle.noAnimation,
                        avatarDrawerAnimation: AnimationStyle.noAnimation,
                      )
                    : null,
                materialTapTargetSize: MaterialTapTargetSize.padded,
                visualDensity: VisualDensity.standard,
                onSelected: onChanged == null
                    ? null
                    : (selected) {
                        if (!selected) return;
                        HapticFeedback.selectionClick();
                        onChanged!(entry.key);
                      },
              ),
          ],
        );
        final list = PageBody(
          key: PageStorageKey('alerts-$value'),
          topPadding: Space.sm,
          children: [
            if (!pinned) ...[filters, const SizedBox(height: Space.sm)],
            ...children,
          ],
        );
        final refresh = onRefresh;
        final feed = refresh == null
            ? list
            : RefreshIndicator.adaptive(onRefresh: refresh, child: list);
        if (!pinned) return feed;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: inset,
                vertical: Space.xs,
              ),
              child: filters,
            ),
            Expanded(child: feed),
          ],
        );
      },
    ),
  );
}
