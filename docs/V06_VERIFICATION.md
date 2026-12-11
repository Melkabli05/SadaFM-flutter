# v0.6 verification evidence

Static checks passed: project-local imports/basic boundaries (54 Dart files); balanced delimiters (heuristic only, not a Dart parser); shell syntax; 153 matching localization keys and all `.l.` references present; 16 API/network/contract files byte-identical to v0.5. No dependencies added. Three regression tests authored (draft retention, draft isolation, theme values), not run.

## Selected semantic color contrast
Computed from sRGB using WCAG relative luminance formula. These pairs pass 4.5:1; this is not a full rendered accessibility audit.

| Background | Foreground | Light | Dark |
|---|---|---:|---:|
| primary | onPrimary | 6.60:1 | 7.35:1 |
| primaryContainer | onPrimaryContainer | 9.48:1 | 7.61:1 |
| secondary | onSecondary | 6.94:1 | 8.22:1 |
| secondaryContainer | onSecondaryContainer | 7.92:1 | 6.78:1 |
| tertiaryContainer | onTertiaryContainer | 8.67:1 | 8.13:1 |
| surface | onSurface | 16.32:1 | 13.70:1 |
| surfaceContainerLowest | onSurface | 15.35:1 | 14.52:1 |
| surfaceContainer | onSurfaceVariant | 7.71:1 | 8.77:1 |

Flutter/Dart absent: dependency resolution, compilation, formatting, analyzer, Flutter tests, screenshots and device behavior are unverified. Release gate intentionally fails for unverified API coverage. No live backend connection.
