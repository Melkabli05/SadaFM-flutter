import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';

// Shared room gutters and pane spacing: densest only on extra-compact phones.
const roomPaneGap = Space.xl;
double roomHorizontalGutter(double width) =>
    width < SadaBreakpoints.extraCompact
    ? Space.sm
    : width < SadaBreakpoints.medium
    ? Space.lg
    : Space.xl;

/// Keep voice, Send and writing space ahead of secondary activity controls.
bool roomActivityFitsDock({
  required double width,
  required bool keyboardOpen,
  required bool largeText,
  required bool hasReturnAction,
}) => !keyboardOpen && width >= (largeText || hasReturnAction ? 460 : 350);

/// Share the same comment budget between the demo and live activity panes.
double roomActivityCommentsReserve(double height, double textSize) {
  final minimum = (textSize * 2 + Space.xxl).clamp(72.0, 135.0);
  if (height < 128 + minimum) return 0;
  return (height * .26).clamp(minimum, 135.0);
}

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
      (width >= SadaBreakpoints.expanded &&
          (!largeText || width >= SadaBreakpoints.large)) ||
      (width >= SadaBreakpoints.medium && windowHeight <= 500 && !largeText);
  final gutter = roomHorizontalGutter(width);
  final maxWidth = split ? 1280.0 : SadaBreakpoints.contentMaxWidth;
  final inset = ((width - maxWidth) / 2).clamp(gutter, double.infinity);
  final contentWidth = (width - 2 * inset).clamp(0.0, double.infinity);
  return (
    split: split,
    inset: inset,
    paneWidth: split ? (contentWidth - roomPaneGap) / 2 : contentWidth,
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
      SizedBox(width: split ? roomPaneGap : 0, height: split ? 0 : Space.xs),
      Expanded(child: conversation),
    ],
  );
}
