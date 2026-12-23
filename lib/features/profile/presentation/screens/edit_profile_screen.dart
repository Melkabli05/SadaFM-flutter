import 'package:flutter/foundation.dart' show mapEquals;
import 'package:sadafm_mobile/design_system/text_selection_menu.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/profile/models/profile_data.dart';
import 'package:sadafm_mobile/features/profile/models/profile_details.dart';
import 'package:sadafm_mobile/features/profile/presentation/providers/profile_provider.dart';
import 'package:sadafm_mobile/features/profile/presentation/widgets/language_level_sheet.dart';
import 'package:sadafm_mobile/features/profile/presentation/widgets/profile_details_editor.dart';
import 'package:sadafm_mobile/features/profile/presentation/widgets/profile_edit_controls.dart';
import 'package:sadafm_mobile/features/profile/presentation/widgets/profile_language_tile.dart';
import 'package:sadafm_mobile/l10n/language_labels.dart';

class EditProfileScreen extends ConsumerStatefulWidget {
  const EditProfileScreen({super.key});

  @override
  ConsumerState<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends ConsumerState<EditProfileScreen> {
  static const _demoLanguages = ['en', 'fr'];
  static const _removeLevel = 'remove-language';

  final form = GlobalKey<FormState>();
  late final ProfileData _original;
  late final TextEditingController name, bio;
  late final Map<String, String> learning;
  late final Set<String> _interests, _goals;
  late final Set<AvailabilityEntry> _availability;

  @override
  void initState() {
    super.initState();
    _original = ref.read(profileProvider);
    name = TextEditingController(text: _original.name);
    bio = TextEditingController(text: _original.bio);
    learning = Map.of(_original.learning);
    _interests = _original.details.interests.toSet();
    _goals = _original.details.learningObjectives.toSet();
    _availability = _original.details.availability.toSet();
  }

  @override
  void dispose() {
    name.dispose();
    bio.dispose();
    super.dispose();
  }

  ProfileDetails get _details => ProfileDetails(
    interests: _interests.toList(),
    learningObjectives: _goals.toList(),
    availability: _availability.toList(),
    timezone: _original.details.timezone,
  );

  bool get _changed =>
      name.text.trim() != _original.name ||
      bio.text.trim() != _original.bio ||
      !mapEquals(learning, _original.learning) ||
      !_details.matches(_original.details);

  void _toggle<T>(Set<T> values, T value, {int? limit}) {
    setState(() {
      if (!values.remove(value) && (limit == null || values.length < limit)) {
        values.add(value);
      }
    });
  }

  Future<void> _selectLevel(String language) async {
    final selected = await showLanguageLevelSheet(
      context,
      language: language,
      current: learning[language]!,
      levels: const ['beginner', 'intermediate', 'advanced'],
      removeValue: _removeLevel,
    );
    if (!mounted || selected == null) return;
    setState(() {
      if (selected == _removeLevel) {
        learning.remove(language);
      } else {
        learning[language] = selected;
      }
    });
  }

  void _save() {
    if (!(form.currentState?.validate() ?? false)) return;
    ref
        .read(profileProvider.notifier)
        .update(name.text, bio.text, learning: learning, details: _details);
    context.canPop() ? context.pop() : context.go('/profile');
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(context.l.editProfile)),
    body: Form(
      key: form,
      child: Column(
        children: [
          Expanded(
            child: PageBody(
              topPadding: Space.sm,
              children: [
                const DemoNote(),
                ProfileEditSection(
                  title: context.l.aboutMe,
                  icon: Icons.person_outline,
                  children: [
                    TextFormField(
                      controller: name,
                      contextMenuBuilder: sadaTextSelectionMenu,
                      maxLength: 50,
                      textInputAction: TextInputAction.next,
                      textCapitalization: TextCapitalization.words,
                      onChanged: (_) => setState(() {}),
                      decoration: profileEditField(
                        context,
                        context.l.displayName,
                      ),
                      autovalidateMode: AutovalidateMode.onUserInteraction,
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                          ? context.l.nameRequired
                          : null,
                    ),
                    TextFormField(
                      controller: bio,
                      contextMenuBuilder: sadaTextSelectionMenu,
                      maxLength: 300,
                      minLines: 2,
                      maxLines: 4,
                      textCapitalization: TextCapitalization.sentences,
                      onChanged: (_) => setState(() {}),
                      decoration: profileEditField(
                        context,
                        context.l.bio,
                        multiline: true,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: Space.md),
                ProfileEditSection(
                  title: context.l.languages,
                  icon: Icons.translate_outlined,
                  children: [
                    const ProfileLanguageTile(code: 'ar', ownerLayout: true),
                    for (final entry in learning.entries)
                      ProfileLanguageTile(
                        key: ValueKey('profile-level-${entry.key}'),
                        code: entry.key,
                        level: entry.value,
                        ownerLayout: true,
                        onManage: () => _selectLevel(entry.key),
                      ),
                    if (_demoLanguages.any(
                      (code) => !learning.containsKey(code),
                    ))
                      Wrap(
                        spacing: Space.xs,
                        runSpacing: Space.xs,
                        children: [
                          for (final code in _demoLanguages.where(
                            (code) => !learning.containsKey(code),
                          ))
                            Tooltip(
                              message: context.l.addLanguage,
                              child: ProfileAddLanguageButton(
                                label: languageLabel(context, code),
                                onPressed: () =>
                                    setState(() => learning[code] = 'beginner'),
                              ),
                            ),
                        ],
                      ),
                  ],
                ),
                const SizedBox(height: Space.md),
                ProfileDetailsEditor(
                  interests: _interests,
                  learningObjectives: _goals,
                  availability: _availability,
                  timezone: _original.details.timezone,
                  deviceTimezone: null,
                  timezoneLoading: false,
                  isSaving: false,
                  onToggleInterest: (code) =>
                      _toggle(_interests, code, limit: 8),
                  onToggleObjective: (code) => _toggle(_goals, code, limit: 4),
                  onApplyPreset: (entries) => setState(
                    () => _availability
                      ..clear()
                      ..addAll(entries),
                  ),
                  onToggleAvailability: (entry) =>
                      _toggle(_availability, entry),
                ),
              ],
            ),
          ),
          ProfileEditSaveBar(
            onSave: _changed && name.text.trim().isNotEmpty ? _save : null,
          ),
        ],
      ),
    ),
  );
}
