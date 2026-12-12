import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/request_feedback.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';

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
    required this.canSave,
    required this.error,
    required this.detailsEditor,
    required this.onUsernameChanged,
    required this.onNameChanged,
    required this.onRetryUsernameCheck,
    required this.onSave,
    super.key,
  });

  final TextEditingController nameController;
  final TextEditingController bioController;
  final TextEditingController usernameController;
  final ProfileUsernameStatus usernameStatus;
  final bool isSaving;
  final bool canSave;
  final Object? error;
  final Widget detailsEditor;
  final ValueChanged<String> onUsernameChanged;
  final ValueChanged<String> onNameChanged;
  final VoidCallback onRetryUsernameCheck;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(context.l.editProfile, style: context.text.headlineSmall),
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
            return newValue.copyWith(text: text, selection: newValue.selection);
          }),
        ],
        onChanged: onUsernameChanged,
        decoration: InputDecoration(
          labelText: context.l.username,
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
                child: CircularProgressIndicator(strokeWidth: 2),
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
        decoration: InputDecoration(labelText: context.l.displayName),
      ),
      TextField(
        controller: bioController,
        maxLength: 300,
        maxLines: 3,
        enabled: !isSaving,
        decoration: InputDecoration(labelText: context.l.bio),
      ),
      detailsEditor,
      if (error != null)
        Semantics(
          liveRegion: true,
          child: Text(
            error is String
                ? error! as String
                : requestMessage(context, error!),
          ),
        ),
      FilledButton(
        onPressed: canSave ? onSave : null,
        child: Text(context.l.save),
      ),
      if (isSaving) const LinearProgressIndicator(),
    ],
  );
}
