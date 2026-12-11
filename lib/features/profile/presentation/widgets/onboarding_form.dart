import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/design_system/request_feedback.dart';
import 'package:sadafm_mobile/features/auth/presentation/providers/session_provider.dart';
import 'package:sadafm_mobile/features/profile/presentation/providers/member_profile_provider.dart';
import 'package:sadafm_mobile/l10n/language_labels.dart';

class OnboardingForm extends ConsumerStatefulWidget {
  const OnboardingForm({super.key});
  @override
  ConsumerState<OnboardingForm> createState() => _OnboardingFormState();
}

class _OnboardingFormState extends ConsumerState<OnboardingForm> {
  final form = GlobalKey<FormState>();
  final name = TextEditingController();
  String? native, learning, gender;
  bool busy = false;
  Object? error;
  static const options = ['ar', 'en', 'fr'];
  @override
  void dispose() {
    name.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (busy || !form.currentState!.validate()) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await ref
          .read(memberProfileProvider.notifier)
          .create(name.text.trim(), native!, gender!, learning);
    } catch (e) {
      if (mounted) setState(() => error = e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('SadaFM'),
      actions: [
        IconButton(
          tooltip: context.l.signOut,
          onPressed: busy ? null : ref.read(sessionProvider.notifier).signOut,
          icon: const Icon(Icons.logout),
        ),
      ],
    ),
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Form(
            key: form,
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                Text(
                  context.l.createProfile,
                  style: context.text.headlineMedium,
                ),
                const SizedBox(height: 20),
                TextFormField(
                  controller: name,
                  enabled: !busy,
                  maxLength: 50,
                  textCapitalization: TextCapitalization.words,
                  decoration: InputDecoration(labelText: context.l.displayName),
                  validator: (v) =>
                      (v ?? '').trim().isEmpty ? context.l.nameRequired : null,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  decoration: InputDecoration(labelText: context.l.native),
                  items: [
                    for (final code in options)
                      DropdownMenuItem(
                        value: code,
                        child: Text(languageLabel(context, code)),
                      ),
                  ],
                  validator: (v) => v == null ? context.l.chooseOption : null,
                  onChanged: busy
                      ? null
                      : (v) => setState(() {
                          native = v;
                          if (learning == v) learning = null;
                        }),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  key: ValueKey(native),
                  initialValue: learning,
                  decoration: InputDecoration(
                    labelText: context.l.learningOptional,
                  ),
                  items: [
                    DropdownMenuItem(
                      value: null,
                      child: Text(context.l.skipLanguage),
                    ),
                    for (final code in options.where((c) => c != native))
                      DropdownMenuItem(
                        value: code,
                        child: Text(languageLabel(context, code)),
                      ),
                  ],
                  onChanged: busy ? null : (v) => setState(() => learning = v),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  decoration: InputDecoration(
                    labelText: context.l.privateGender,
                    helperText: context.l.genderVisibility,
                    helperMaxLines: 3,
                  ),
                  items: [
                    DropdownMenuItem(
                      value: 'FEMALE',
                      child: Text(context.l.female),
                    ),
                    DropdownMenuItem(
                      value: 'MALE',
                      child: Text(context.l.male),
                    ),
                  ],
                  validator: (v) => v == null ? context.l.chooseOption : null,
                  onChanged: busy ? null : (v) => setState(() => gender = v),
                ),
                if (error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Semantics(
                      liveRegion: true,
                      child: Text(requestMessage(context, error!)),
                    ),
                  ),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: busy ? null : save,
                  child: Text(context.l.createProfile),
                ),
                if (busy) const LinearProgressIndicator(),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
