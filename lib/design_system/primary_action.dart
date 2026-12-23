import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoButton;
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/loading_indicator.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';

/// One decisive action, with a stable target while the request is pending.
class SadaPrimaryAction extends StatelessWidget {
  const SadaPrimaryAction({
    required this.label,
    required this.onPressed,
    this.busy = false,
    this.compact = false,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool busy, compact;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final action = busy ? null : onPressed;
    final height = compact ? 48.0 : 56.0;
    final content = Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      spacing: Space.sm,
      children: [
        if (busy)
          SadaLoadingIndicator(
            strokeWidth: 2,
            expressive: true,
            color: colors.onSurfaceVariant,
          ),
        Flexible(child: Text(label, textAlign: TextAlign.center)),
      ],
    );
    if (Theme.of(context).platform == TargetPlatform.iOS) {
      return CupertinoButton.filled(
        minimumSize: Size.square(height),
        padding: const EdgeInsets.symmetric(
          horizontal: Space.md,
          vertical: Space.sm,
        ),
        color: colors.primary,
        foregroundColor: action == null
            ? colors.onSurfaceVariant
            : colors.onPrimary,
        disabledColor: colors.surfaceContainerHigh,
        onPressed: action,
        child: DefaultTextStyle.merge(
          style: context.text.labelLarge!.copyWith(
            color: action == null ? colors.onSurfaceVariant : colors.onPrimary,
          ),
          child: content,
        ),
      );
    }
    return FilledButton(
      onPressed: action,
      style: FilledButton.styleFrom(
        sizeVariant: compact
            ? ButtonSizeVariant.small
            : ButtonSizeVariant.medium,
        minimumSize: Size.square(height),
        tapTargetSize: MaterialTapTargetSize.padded,
        animationDuration: SadaMotion.duration(context, SadaMotion.fast),
      ),
      child: content,
    );
  }
}
