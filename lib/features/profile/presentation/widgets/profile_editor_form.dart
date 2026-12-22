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
              helperText: switch (usernameStatus) {
                ProfileUsernameStatus.unchanged => context.l.usernameFormatHint,
                ProfileUsernameStatus.invalid => context.l.usernameInvalid,
                ProfileUsernameStatus.checking => context.l.usernameChecking,
                ProfileUsernameStatus.available => context.l.usernameAvailable,
                ProfileUsernameStatus.taken => context.l.usernameTaken,
                ProfileUsernameStatus.failed => context.l.usernameCheckFailed,
              },
              helperMaxLines: 2,
              suffixIcon: switch (usernameStatus) {
                ProfileUsernameStatus.checking => const Padding(
                  padding: EdgeInsets.all(14),
                  child: SizedBox.square(
                    dimension: 18,
                    child: SadaLoadingIndicator(strokeWidth: 2),
                  ),
                ),
                ProfileUsernameStatus.failed => IconButton(
                  tooltip: context.l.tryAgain,
                  onPressed: onRetryUsernameCheck,
                  icon: const Icon(Icons.refresh),
                ),
                _ => null,
              },
            ),
          ),
          TextField(
            controller: nameController,
            maxLength: 50,
            enabled: !isSaving,
            onChanged: onNameChanged,
            textInputAction: TextInputAction.next,
            textCapitalization: TextCapitalization.words,
            decoration: profileEditField(context, context.l.displayName),
          ),
          TextField(
            controller: bioController,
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
