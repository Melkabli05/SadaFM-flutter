import 'package:flutter/physics.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';

/// Emphasizes a newly selected reaction without replaying on history mount
/// or on count changes. Apply the animation to the selected glyph only.
class SadaReactionFeedback extends StatefulWidget {
  const SadaReactionFeedback({
    required this.selected,
    required this.builder,
    super.key,
  });

  final String? selected;
  final Widget Function(BuildContext, Animation<double>) builder;

  @override
  State<SadaReactionFeedback> createState() => _SadaReactionFeedbackState();
}

class _SadaReactionFeedbackState extends State<SadaReactionFeedback>
    with SingleTickerProviderStateMixin {
  late final _scale = AnimationController.unbounded(vsync: this, value: 1);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (SadaMotion.shouldReduceMotion(context)) _scale.value = 1;
  }

  @override
  void didUpdateWidget(covariant SadaReactionFeedback oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.selected == oldWidget.selected) return;
    if (widget.selected == null || SadaMotion.shouldReduceMotion(context)) {
      _scale.value = 1;
      return;
    }
    _scale.animateWith(
      SpringSimulation(
        Springs.expressiveFastSpatial,
        0.88,
        1,
        0,
        snapToEnd: true,
        tolerance: const Tolerance(distance: 0.002, velocity: 0.02),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _scale);

  @override
  void dispose() {
    _scale.dispose();
    super.dispose();
  }
}

/// One compact emoji and count. Selected styling changes only when the
/// owning conversation state changes, not while a network request is pending.
class SadaReactionChip extends StatelessWidget {
  const SadaReactionChip({
    required this.emoji,
    required this.count,
    required this.selected,
    required this.scale,
    this.onPressed,
    super.key,
  });

  final String emoji;
  final int count;
  final bool selected;
  final Animation<double> scale;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final emojiLabel = Text(emoji);
    final label = ExcludeSemantics(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: Space.xxs,
        children: [
          if (selected)
            ScaleTransition(scale: scale, child: emojiLabel)
          else
            emojiLabel,
          Text('$count'),
        ],
      ),
    );
    return Semantics(
      label: context.l.reactionCount(emoji, count),
      selected: selected,
      child: onPressed == null
          ? Chip(label: label)
          : InputChip(
              selected: selected,
              showCheckmark: false,
              materialTapTargetSize: MaterialTapTargetSize.padded,
              visualDensity: VisualDensity.standard,
              label: label,
              onPressed: onPressed,
            ),
    );
  }
}
