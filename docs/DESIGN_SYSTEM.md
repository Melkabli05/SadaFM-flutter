# Design-system entry point

Use the repository-root [DESIGN.md](../DESIGN.md) for the complete SadaFM mobile design system. It documents the implemented Ocean & Coral Material 3 themes, Flutter Material 3 Expressive compatibility, component choices, feature direction and accessibility checks.

Keep `lib/design_system/theme.dart` as the owner of the app theme, semantic roles, spacing, shapes, motion and Material component themes. Keep cross-feature view primitives in `lib/design_system/widgets.dart`; keep domain-specific components in their owning feature.
