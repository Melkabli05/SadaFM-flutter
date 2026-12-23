import 'package:sadafm_mobile/design_system/text_selection_menu.dart';
import 'package:sadafm_mobile/design_system/loading_indicator.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/profile/presentation/widgets/profile_edit_controls.dart';

enum ProfileUsernameStatus {
  unchanged,
  invalid,
  checking,
  available,
  taken,
  failed,
}

class ProfileEditorForm extends StatelessWidget {
  const ProfileEditorForm({
    required this.nameController,
    required this.bioController,
    required this.usernameController,
    required this.usernameStatus,
    required this.isSaving,
    required this.detailsEditor,
    required this.onUsernameChanged,
    required this.onNameChanged,
    required this.onRetryUsernameCheck,
    super.key,
  });

  final TextEditingController nameController;
  final TextEditingController bioController;
  final TextEditingController usernameController;
  final ProfileUsernameStatus usernameStatus;
  final bool isSaving;
  final Widget detailsEditor;
  final ValueChanged<String> onUsernameChanged;
  final ValueChanged<String> onNameChanged;
  final VoidCallback onRetryUsernameCheck;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      ProfileEditSection(
        title: context.l.aboutMe,
        icon: Icons.person_outline,
        children: [
          TextField(
            key: const ValueKey('profile-username'),
            controller: usernameController,
            contextMenuBuilder: sadaTextSelectionMenu,
            maxLength: 30,
            enabled: !isSaving,
            autocorrect: false,
            enableSuggestions: false,
            textCapitalization: TextCapitalization.none,
            inputFormatters: [
              TextInputFormatter.withFunction((oldValue, newValue) {
                final text = newValue.text.toLowerCase();
                return newValue.copyWith(
                  text: text,
                  selection: newValue.selection,
                );
              }),
            ],
            onChanged: onUsernameChanged,
            decoration: profileEditField(context, context.l.username).copyWith(
              prefixText: '@',
              error: switch (usernameStatus) {
                ProfileUsernameStatus.invalid => Semantics(
                  liveRegion: true,
                  child: Text(context.l.usernameInvalid),
                ),
                ProfileUsernameStatus.taken => Semantics(
                  liveRegion: true,
                  child: Text(context.l.usernameTaken),
                ),
                _ => null,
              },
              errorMaxLines: 4,
              helper: switch (usernameStatus) {
                ProfileUsernameStatus.unchanged => Text(
                  context.l.usernameFormatHint,
                ),
                ProfileUsernameStatus.checking => Semantics(
                  liveRegion: true,
                  child: Text(context.l.usernameChecking),
                ),
                ProfileUsernameStatus.available => Semantics(
                  liveRegion: true,
                  child: Text(context.l.usernameAvailable),
                ),
                ProfileUsernameStatus.failed => Semantics(
                  liveRegion: true,
                  child: Text(context.l.usernameCheckFailed),
                ),
                _ => null,
              },
              helperMaxLines: 4,
              suffixIcon: switch (usernameStatus) {
                ProfileUsernameStatus.checking => const Padding(
                  padding: EdgeInsets.all(14),
                  child: SizedBox.square(
                    dimension: 18,
                    child: SadaLoadingIndicator(strokeWidth: 2),
                  ),
                ),
                ProfileUsernameStatus.available => ExcludeSemantics(
                  child: Icon(
                    Icons.check_circle_outline,
                    color: context.colors.primary,
                  ),
                ),
                ProfileUsernameStatus.failed => IconButton(
                  tooltip: context.l.tryAgain,
                  onPressed: isSaving ? null : onRetryUsernameCheck,
                  icon: const Icon(Icons.refresh),
                ),
                _ => null,
              },
            ),
          ),
          TextField(
            controller: nameController,
            contextMenuBuilder: sadaTextSelectionMenu,
            maxLength: 50,
            enabled: !isSaving,
            onChanged: onNameChanged,
            textInputAction: TextInputAction.next,
            textCapitalization: TextCapitalization.words,
            decoration: profileEditField(context, context.l.displayName),
          ),
          TextField(
            controller: bioController,
            contextMenuBuilder: sadaTextSelectionMenu,
            maxLength: 300,
            minLines: 2,
            maxLines: 4,
            enabled: !isSaving,
            textCapitalization: TextCapitalization.sentences,
            decoration: profileEditField(
              context,
              context.l.bio,
              multiline: true,
            ),
          ),
        ],
      ),
      const SizedBox(height: Space.md),
      detailsEditor,
    ],
  );
}
