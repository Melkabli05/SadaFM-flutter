import 'package:sadafm_mobile/design_system/theme.dart';

/// Stable seat geometry shared by the live and preview stages.
/// Width is the available pane width, not the device width.
int stageColumnCount(double width, int count, bool largeText) {
  if (count <= 1 || width < 120) return 1;
  if (largeText) return width < 260 ? 1 : 2;
  if (count == 2) return 2;
  if (width < 260) return 2;
  if (count <= 4) {
    return count == 4 && width >= 336
        ? 4
        : count == 3
        ? 3
        : 2;
  }
  if (count <= 6 || width < 336) return 3;
  return 4;
}

double stageAvatarRadius(double paneWidth, double tileWidth, int count) {
  final phone = paneWidth < 440;
  return count == 1
      ? (phone ? 28.0 : 38.0)
      : (tileWidth * .33).clamp(20.0, phone ? 28.0 : 30.0);
}

/// Count actual portraits after reserving an overflow slot when necessary.
int gameStagePreviewCount(double width, int speakers) {
  if (speakers <= 0) return 0;
  if (width >= 560) return speakers.clamp(0, 12);
  final slots = (width / 28).floor().clamp(2, 9);
  final limit = slots.clamp(1, 8);
  return speakers <= limit ? speakers : (slots - 1).clamp(1, limit);
}

typedef StageTileMetrics = ({double width, double radius, int previewLimit});

/// Keep the geometry calculation identical for the demo, live grid and
/// full roster. A compact preview has one row; the normal preview has two.
StageTileMetrics stageTileMetrics(
  double paneWidth,
  int count,
  bool largeText, {
  bool compact = false,
}) {
  final columns = stageColumnCount(paneWidth, count, largeText);
  final width = ((paneWidth - Space.xs * (columns - 1)) / columns).clamp(
    0.0,
    double.infinity,
  );
  final radius = stageAvatarRadius(
    paneWidth,
    width,
    count,
  ).clamp(0.0, ((width - Space.md) / 2).clamp(0.0, double.infinity));
  return (
    width: width,
    radius: radius,
    previewLimit: columns * (compact ? 1 : 2),
  );
}

/// Conservative two-row budget including capacity heading, overflow and audience rail.
double stageGridBudget(
  double paneWidth,
  int count,
  double textSize,
  bool largeText,
) {
  final columns = stageColumnCount(paneWidth, count, largeText);
  final preview = count.clamp(0, columns * 2);
  return 28 +
      (preview / columns).ceil() * (78 + textSize * 1.4) +
      (count > preview ? 56 : 0) +
      61;
}

typedef RoomStageFit = ({
  bool grid,
  bool summary,
  bool summaryWithAudience,
  bool activityPeek,
  bool activityInline,
});

/// Reserve readable space for comments first. Both room routes make the same
/// decision using the body/pane constraints after the dock and keyboard.
RoomStageFit fitRoomStage({
  required double paneWidth,
  required double paneHeight,
  required int speakers,
  required double textSize,
  required bool largeText,
  required bool keyboardOpen,
  required bool split,
  required bool hasActivityPeek,
  double gridExtra = 0,
  double inlineActivityHeight = 0,
  bool gameMode = false,
}) {
  final commentReserve = split
      ? 0.0
      : textSize * (keyboardOpen ? 2 : 4) + Space.xxl;
  final summaryHeight = (textSize * 2.75 + 16).clamp(56.0, double.infinity);
  final peekHeight = textSize * (largeText ? 2 : 2.75) + Space.xxxxl;
  final activityPeek =
      !keyboardOpen &&
      hasActivityPeek &&
      paneHeight >= commentReserve + summaryHeight + peekHeight;
  final gridBudget = gameMode
      ? 112.0
      : stageGridBudget(paneWidth, speakers, textSize, largeText) + gridExtra;
  final activityInline =
      activityPeek &&
      inlineActivityHeight > 0 &&
      !largeText &&
      paneHeight >=
          commentReserve + gridBudget + peekHeight + inlineActivityHeight;
  final available =
      paneHeight -
      commentReserve -
      (activityPeek ? peekHeight : 0) -
      (activityInline ? inlineActivityHeight : 0);
  return (
    grid: !keyboardOpen && !largeText && available >= gridBudget,
    summary: available >= summaryHeight,
    summaryWithAudience: !keyboardOpen && available >= summaryHeight + 61,
    activityPeek: activityPeek,
    activityInline: activityInline,
  );
}
