import 'package:cupertino_ui/cupertino_ui.dart'
    show CupertinoAdaptiveTextSelectionToolbar, GlobalCupertinoLocalizations;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';

/// Flutter uses the system text menu when available and a localized Cupertino
/// fallback on older Apple runtimes, rather than a Material-only imitation.
Widget sadaTextSelectionMenu(BuildContext context, EditableTextState field) {
  if (SystemContextMenu.isSupportedByField(field)) {
    return SystemContextMenu.editableText(editableTextState: field);
  }
  if (!kIsWeb && Theme.of(context).platform == TargetPlatform.iOS) {
    return Localizations.override(
      context: context,
      delegates: const [GlobalCupertinoLocalizations.delegate],
      child: CupertinoAdaptiveTextSelectionToolbar.editableText(
        editableTextState: field,
      ),
    );
  }
  return AdaptiveTextSelectionToolbar.editableText(editableTextState: field);
}
