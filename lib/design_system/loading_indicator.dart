import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoActivityIndicator;
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';

/// Indeterminate work only. Known progress keeps its actual value and track.
/// A busy indicator has a localized accessible name and a quiet static
/// equivalent when the system requests reduced motion.
class SadaLoadingIndicator extends StatelessWidget {
  const SadaLoadingIndicator({
    this.color,
    this.strokeWidth,
    this.semanticsLabel,
    this.showLabel = false,
    this.expressive = false,
    super.key,
  });

  final Color? color;
  final double? strokeWidth;
  final String? semanticsLabel;
  final bool showLabel;
  final bool expressive;

  @override
  Widget build(BuildContext context) {
    final label = semanticsLabel ?? context.l.loading;
    final ink = color ?? context.colors.primary;
    final apple = switch (Theme.of(context).platform) {
      TargetPlatform.iOS || TargetPlatform.macOS => true,
      _ => false,
    };
    final reduceMotion = SadaMotion.shouldReduceMotion(context);
    final size = strokeWidth == 2 ? 20.0 : 32.0;
    final indicator = FittedBox(
      fit: BoxFit.scaleDown,
      child: SizedBox.square(
        dimension: size,
        child: reduceMotion
            ? Icon(Icons.hourglass_empty, color: ink, size: size)
            : apple
            ? CupertinoActivityIndicator(color: ink, radius: size / 2)
            : expressive
            ? LoadingIndicator(
                color: ink,
                constraints: BoxConstraints.tightFor(width: size, height: size),
              )
            : CircularProgressIndicator(color: ink, strokeWidth: strokeWidth),
      ),
    );
    return Semantics(
      label: label,
      excludeSemantics: true,
      child: showLabel
          ? Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                indicator,
                const SizedBox(height: Space.sm),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  style: context.text.bodySmall?.copyWith(
                    color: context.colors.onSurfaceVariant,
                  ),
                ),
              ],
            )
          : indicator,
    );
  }
}
