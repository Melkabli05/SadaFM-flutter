import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';

class ProfileEditSection extends StatelessWidget {
  const ProfileEditSection({
    required this.title,
    required this.icon,
    required this.children,
    super.key,
  });

  final String title;
  final IconData icon;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Card.filled(
    margin: EdgeInsets.zero,
    semanticContainer: false,
    color: context.colors.surfaceContainerLow,
    shape: SadaShapes.expressiveSurface,
    child: Padding(
      padding: const EdgeInsets.all(Space.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: Space.sm,
        children: [
          Row(
            spacing: Space.sm,
            children: [
              SadaAccentIcon(
                icon: icon,
                accent: SadaAccent.ocean,
                extent: Space.xxxl,
                shape: SadaShapes.expressiveSurface,
              ),
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(title, style: context.text.titleMedium),
                ),
              ),
            ],
          ),
          ...children,
        ],
      ),
    ),
  );
}

InputDecoration profileEditField(
  BuildContext context,
  String label, {
  bool multiline = false,
}) => InputDecoration(
  labelText: label,
  alignLabelWithHint: multiline,
  filled: true,
  fillColor: context.colors.surfaceContainerLowest,
);

/// Fixed at the bottom of the editor, outside the scrolling fields.
class ProfileEditSaveBar extends StatelessWidget {
  const ProfileEditSaveBar({
    required this.onSave,
    this.saving = false,
    this.message,
    super.key,
  });

  final VoidCallback? onSave;
  final bool saving;
  final Widget? message;

  @override
  Widget build(BuildContext context) => Material(
    color: context.colors.surface,
    child: SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          Space.md,
          Space.xs,
          Space.md,
          Space.sm,
        ),
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: Space.xs,
              children: [
                ?message,
                if (saving) const LinearProgressIndicator(),
                FilledButton.icon(
                  key: const ValueKey('profile-editor-save'),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(48, 56),
                    sizeVariant: ButtonSizeVariant.medium,
                    shapeVariant: ButtonShapeVariant.round,
                    animationDuration: SadaMotion.shouldReduceMotion(context)
                        ? Duration.zero
                        : null,
                    shape: SadaMotion.shouldReduceMotion(context)
                        ? SadaShapes.pill
                        : null,
                  ),
                  onPressed: saving ? null : onSave,
                  icon: const Icon(Icons.check),
                  label: Text(context.l.save, textAlign: TextAlign.center),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
