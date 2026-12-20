import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';

/// The same compact segment rail is used in the live inbox and local preview.
class AlertsFilterBar<T> extends StatelessWidget {
  const AlertsFilterBar({
    required this.options,
    required this.value,
    required this.onChanged,
    super.key,
  });

  final Map<T, String> options;
  final T value;
  final ValueChanged<T>? onChanged;

  @override
  Widget build(BuildContext context) => Material(
    color: context.colors.surfaceContainer,
    shape: SadaShapes.pill,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: Space.xs),
      child: SadaFilterRow(
        children: [
          for (final entry in options.entries)
            ChoiceChip(
              key: ValueKey(entry.key),
              label: Text(entry.value),
              selected: value == entry.key,
              showCheckmark: false,
              backgroundColor: Colors.transparent,
              shape: SadaShapes.pill,
              side: BorderSide.none,
              onSelected: onChanged == null
                  ? null
                  : (_) => onChanged!(entry.key),
            ),
        ],
      ),
    ),
  );
}
