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
