/// Stable seat geometry shared by the live and preview stages.
/// Width is the available pane width, not the device width.
int stageColumnCount(double width, int count, bool largeText) {
  if (count <= 1) return 1;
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
