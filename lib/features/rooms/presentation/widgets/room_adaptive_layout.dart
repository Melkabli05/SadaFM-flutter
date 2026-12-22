import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';

typedef RoomLayoutMetrics = ({bool split, double inset, double paneWidth});

/// Use the actual safe-area width, rather than the device's screen width.
/// The unobscured window height selects landscape mode so opening the IME
/// cannot unexpectedly switch a portrait tablet to two columns.
RoomLayoutMetrics roomLayoutMetrics({
  required double width,
  required double windowHeight,
  required bool largeText,
}) {
  final split =
      width >= SadaBreakpoints.expanded ||
      (width >= SadaBreakpoints.medium && windowHeight <= 500 && !largeText);
  final gutter = width < SadaBreakpoints.extraCompact
      ? Space.sm
      : width < SadaBreakpoints.medium
      ? Space.md
      : Space.lg;
  final maxWidth = split ? 1280.0 : SadaBreakpoints.contentMaxWidth;
  final inset = ((width - maxWidth) / 2).clamp(gutter, double.infinity);
  final contentWidth = (width - 2 * inset).clamp(0.0, double.infinity);
  return (
    split: split,
    inset: inset,
    paneWidth: split ? (contentWidth - Space.lg) / 2 : contentWidth,
  );
}

class RoomContentFrame extends StatelessWidget {
  const RoomContentFrame({required this.builder, super.key});

  final Widget Function(BuildContext, double, RoomLayoutMetrics) builder;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) {
      final metrics = roomLayoutMetrics(
        width: bounds.maxWidth,
        windowHeight: MediaQuery.sizeOf(context).height,
        largeText: SadaLayout.stacksForLargeText(context),
      );
      return Padding(
        padding: EdgeInsets.symmetric(horizontal: metrics.inset),
        child: builder(context, bounds.maxHeight, metrics),
      );
    },
  );
}

/// Keep the conversation in the same child slot when the flex axis changes.
class RoomAdaptiveLayout extends StatelessWidget {
  const RoomAdaptiveLayout({
    required this.split,
    required this.stage,
    required this.conversation,
    super.key,
  });

  final bool split;
  final Widget stage;
  final Widget conversation;

  @override
  Widget build(BuildContext context) => Flex(
    direction: split ? Axis.horizontal : Axis.vertical,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (split) Expanded(child: stage) else stage,
      SizedBox(width: split ? Space.lg : 0),
      Expanded(child: conversation),
    ],
  );
}
