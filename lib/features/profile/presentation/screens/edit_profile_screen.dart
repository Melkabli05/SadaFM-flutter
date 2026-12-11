import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/l10n/language_labels.dart';
import 'package:sadafm_mobile/features/profile/presentation/providers/profile_provider.dart';

class EditProfileScreen extends ConsumerStatefulWidget {
  const EditProfileScreen({super.key});
  @override
  ConsumerState<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends ConsumerState<EditProfileScreen> {
  final form = GlobalKey<FormState>();
  late final TextEditingController name, bio;
  late final Map<String, String> learning;
  @override
  void initState() {
    super.initState();
    final p = ref.read(profileProvider);
    name = TextEditingController(text: p.name);
    bio = TextEditingController(text: p.bio);
    learning = Map.of(p.learning);
  }

  @override
  void dispose() {
    name.dispose();
    bio.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(context.l.editProfile)),
    body: Form(
      key: form,
      child: PageBody(
        children: [
          TextFormField(
            controller: name,
            maxLength: 50,
            decoration: InputDecoration(labelText: context.l.displayName),
            validator: (v) =>
                v == null || v.trim().isEmpty ? context.l.nameRequired : null,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: bio,
            maxLength: 300,
            maxLines: 4,
            decoration: InputDecoration(labelText: context.l.bio),
          ),
          Text(context.l.languages, style: context.text.titleLarge),
          ListTile(
            title: Text(context.l.arabic),
            subtitle: Text(context.l.native),
          ),
          for (final code in ['en', 'fr'])
            CheckboxListTile(
              title: Text(languageLabel(context, code)),
              value: learning.containsKey(code),
              onChanged: (v) => setState(() {
                if (v == true) {
                  learning.putIfAbsent(code, () => 'beginner');
                } else {
                  learning.remove(code);
                }
              }),
            ),
          for (final code in ['en', 'fr'].where(learning.containsKey))
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: DropdownButtonFormField<String>(
                key: ValueKey(code),
                initialValue: learning[code],
                decoration: InputDecoration(
                  labelText:
                      '${languageLabel(context, code)} · ${context.l.languageLevel}',
                ),
                items: [
                  for (final level in ['beginner', 'intermediate', 'advanced'])
                    DropdownMenuItem(
                      value: level,
                      child: Text(levelLabel(context, level)),
                    ),
                ],
                onChanged: (v) {
                  if (v != null) setState(() => learning[code] = v);
                },
              ),
            ),
          FilledButton(
            onPressed: () {
              if (form.currentState!.validate()) {
                ref
                    .read(profileProvider.notifier)
                    .update(name.text, bio.text, learning: learning);
                context.canPop() ? context.pop() : context.go('/profile');
              }
            },
            child: Text(context.l.save),
          ),
        ],
      ),
    ),
  );
}
