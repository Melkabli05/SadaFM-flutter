import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/language_picker.dart';
import 'package:sadafm_mobile/design_system/request_feedback.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/auth/presentation/providers/session_provider.dart';
import 'package:sadafm_mobile/features/profile/models/language_matrix.dart';
import 'package:sadafm_mobile/features/profile/models/profile_creation.dart';
import 'package:sadafm_mobile/features/profile/presentation/providers/member_profile_provider.dart';
import 'package:sadafm_mobile/features/profile/presentation/widgets/avatar_upload_control.dart';
import 'package:sadafm_mobile/features/profile/presentation/widgets/onboarding_country_picker.dart';
import 'package:sadafm_mobile/features/profile/presentation/widgets/profile_detail_labels.dart';
import 'package:sadafm_mobile/features/profile/presentation/widgets/profile_details_editor.dart';
import 'package:sadafm_mobile/l10n/language_labels.dart';

class OnboardingForm extends ConsumerStatefulWidget {
  const OnboardingForm({super.key});

  @override
  ConsumerState<OnboardingForm> createState() => _OnboardingFormState();
}

class _OnboardingFormState extends ConsumerState<OnboardingForm> {
  static const _steps = 3;
  static const _levels = ['BEGINNER', 'INTERMEDIATE', 'ADVANCED', 'FLUENT'];

  final _about = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _bio = TextEditingController();
  final _scroll = ScrollController();
  final _learning = <String, String>{};
  final _interests = <String>{};
  final _objectives = <String>{};

  int _step = 0;
  String? _native, _gender, _country;
  ({Uint8List bytes, String contentType})? _avatar;
  bool _validateAbout = false;
  bool _missingNative = false;
  bool _busy = false;
  bool _moreInterests = false;
  Object? _error;

  @override
  void dispose() {
    _name.dispose();
    _bio.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _goTo(int step) {
    if (_busy || step < 0 || step >= _steps) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _step = step;
      _error = null;
    });
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  void _continue() {
    if (_step == 0) {
      setState(() => _validateAbout = true);
      if (!(_about.currentState?.validate() ?? false)) return;
    } else if (_step == 1 && _native == null) {
      setState(() => _missingNative = true);
      return;
    }
    _goTo(_step + 1);
  }

  Future<void> _save({bool skipPreferences = false}) async {
    if (_busy || _step != 2 || _native == null || _gender == null) return;
    final messenger = ScaffoldMessenger.of(context);
    final avatar = _avatar;
    final photoWarning = context.l.onboardingPhotoNotSaved;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final photoSaved = await ref
          .read(memberProfileProvider.notifier)
          .create(
            ProfileCreation(
              name: _name.text,
              nativeLanguage: _native!,
              gender: _gender!,
              countryCode: _country,
              bio: _bio.text,
              learning: [
                for (final entry in _learning.entries)
                  LearningLanguageEntry(entry.key, entry.value),
              ],
              interests: skipPreferences ? const [] : _interests.toList(),
              objectives: skipPreferences ? const [] : _objectives.toList(),
            ),
            avatar: avatar == null
                ? null
                : (bytes: avatar.bytes, contentType: avatar.contentType),
          );
      if (mounted && messenger.mounted && !photoSaved && avatar != null) {
        messenger.showSnackBar(SnackBar(content: Text(photoWarning)));
      }
    } catch (error) {
      if (mounted) setState(() => _error = error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _selectNative() => showLanguagePicker(
    context,
    title: context.l.onboardingNative,
    selectedLanguage: _native,
    onSelected: (code) {
      if (code == null || !mounted) return;
      setState(() {
        _native = code;
        _learning.remove(code);
        _missingNative = false;
      });
    },
  );

  Future<void> _addLearning() => showLanguagePicker(
    context,
    title: context.l.addLanguage,
    selectedLanguage: null,
    allowedLanguages: languageCodes.where(
      (code) => code != _native && !_learning.containsKey(code),
    ),
    onSelected: (code) {
      if (code == null ||
          !mounted ||
          code == _native ||
          _learning.length >= ProfileCreation.maxLearning) {
        return;
      }
      setState(() => _learning.putIfAbsent(code, () => 'BEGINNER'));
    },
  );

  @override
  Widget build(BuildContext context) {
    final titles = [
      context.l.onboardingAbout,
      context.l.onboardingLanguages,
      context.l.onboardingPersonalize,
    ];
    final progress = context.l.onboardingProgress(_step + 1, _steps);
    final tight = SadaLayout.stacksForLargeText(context, at: 16);
    final canSkip =
        !_busy && _step == 2 && _interests.isEmpty && _objectives.isEmpty;
    return PopScope<Object?>(
      canPop: _step == 0 && !_busy,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !_busy && _step > 0) _goTo(_step - 1);
      },
      child: Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: false,
          title: const Text('SadaFM'),
          titleTextStyle: context.text.brandTitle,
          actions: [
            Padding(
              padding: const EdgeInsetsDirectional.only(end: Space.sm),
              child: TextButton(
                style: TextButton.styleFrom(minimumSize: const Size(0, 48)),
                onPressed: _busy
                    ? null
                    : ref.read(sessionProvider.notifier).signOut,
                child: Text(context.l.signOut),
              ),
            ),
          ],
        ),
        body: SafeArea(
          top: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: ListView(
                      controller: _scroll,
                      padding: const EdgeInsets.all(Space.lg),
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      children: [
                        Semantics(
                          header: true,
                          liveRegion: true,
                          label: '$progress. ${titles[_step]}',
                          child: ExcludeSemantics(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  progress,
                                  style: context.text.labelMedium?.copyWith(
                                    color: context.colors.onSurfaceVariant,
                                  ),
                                ),
                                const SizedBox(height: Space.xs),
                                Row(
                                  key: const ValueKey('onboarding-progress'),
                                  spacing: Space.xs,
                                  children: [
                                    for (var index = 0; index < _steps; index++)
                                      Expanded(
                                        child: DecoratedBox(
                                          decoration: ShapeDecoration(
                                            color: index <= _step
                                                ? context.colors.primary
                                                : context
                                                      .colors
                                                      .surfaceContainerHighest,
                                            shape: const StadiumBorder(),
                                          ),
                                          child: const SizedBox(
                                            height: Space.xs,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: Space.md),
                                Text(
                                  titles[_step],
                                  style: context.text.onboardingHeadline,
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: Space.md),
                        switch (_step) {
                          0 => _aboutStep(context),
                          1 => _languagesStep(context),
                          _ => _personalizeStep(context),
                        },
                        if (_error case final error?)
                          Padding(
                            padding: const EdgeInsets.only(top: Space.sm),
                            child: Semantics(
                              liveRegion: true,
                              child: Text(
                                requestMessage(context, error),
                                style: TextStyle(color: context.colors.error),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(
                      Space.lg,
                      Space.xs,
                      Space.lg,
                      Space.sm,
                    ),
                    child: tight
                        ? Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (_step > 0)
                                _secondaryActions(context, canSkip),
                              _primary(context),
                            ],
                          )
                        : Row(
                            children: [
                              if (_step > 0)
                                _secondaryActions(context, canSkip),
                              Expanded(child: _primary(context)),
                            ],
                          ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _secondaryActions(BuildContext context, bool canSkip) => Wrap(
    children: [
      IconButton(
        tooltip: MaterialLocalizations.of(context).backButtonTooltip,
        icon: const BackButtonIcon(),
        onPressed: _busy ? null : () => _goTo(_step - 1),
      ),
      if (canSkip)
        TextButton(
          onPressed: () => _save(skipPreferences: true),
          child: Text(context.l.onboardingSkip),
        ),
    ],
  );

  Widget _primary(BuildContext context) => FilledButton(
    key: const ValueKey('onboarding-primary'),
    style: FilledButton.styleFrom(minimumSize: const Size(48, 48)),
    onPressed: _busy ? null : (_step == 2 ? () => _save() : _continue),
    child: _busy
        ? SizedBox.square(
            dimension: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              semanticsLabel: context.l.onboardingSaving,
            ),
          )
        : Text(
            _step == 2
                ? context.l.onboardingFinish
                : context.l.onboardingContinue,
          ),
  );

  Widget _aboutStep(BuildContext context) => Form(
    key: _about,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: Space.sm,
          runSpacing: Space.xs,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            AvatarUploadControl(
              stageOnly: true,
              enabled: !_busy,
              onboardingAvatar: switch (_avatar) {
                final photo? => ClipOval(
                  child: Image.memory(
                    photo.bytes,
                    width: 64,
                    height: 64,
                    fit: BoxFit.cover,
                    excludeFromSemantics: true,
                    errorBuilder: (_, _, _) =>
                        const PersonAvatar('', radius: 32),
                  ),
                ),
                null => ValueListenableBuilder<TextEditingValue>(
                  valueListenable: _name,
                  builder: (context, name, _) =>
                      PersonAvatar(name.text.trim(), radius: 32),
                ),
              },
              upload: (bytes, contentType) async {
                if (mounted) {
                  setState(
                    () => _avatar = (
                      bytes: Uint8List.fromList(bytes),
                      contentType: contentType,
                    ),
                  );
                }
              },
            ),
            if (_avatar != null)
              IconButton(
                tooltip: context.l.onboardingRemovePhoto,
                onPressed: _busy ? null : () => setState(() => _avatar = null),
                icon: const Icon(Icons.close),
              ),
          ],
        ),
        const SizedBox(height: Space.md),
        TextFormField(
          key: const ValueKey('onboarding-name'),
          controller: _name,
          maxLength: ProfileCreation.maxNameLength,
          textCapitalization: TextCapitalization.words,
          autofillHints: const [AutofillHints.name],
          textInputAction: TextInputAction.next,
          buildCounter: _counterNearLimit(ProfileCreation.maxNameLength),
          decoration: InputDecoration(labelText: context.l.displayName),
          validator: (v) {
            final value = v?.trim() ?? '';
            if (value.isEmpty) return context.l.nameRequired;
            return value.length > ProfileCreation.maxNameLength
                ? context.l.onboardingTextLimit(ProfileCreation.maxNameLength)
                : null;
          },
        ),
        const SizedBox(height: Space.sm),
        FormField<String>(
          initialValue: _gender,
          validator: (value) => value == null ? context.l.chooseOption : null,
          builder: (field) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(context.l.privateGender, style: context.text.titleSmall),
              Text(context.l.genderVisibility, style: context.text.bodySmall),
              const SizedBox(height: Space.xs),
              Wrap(
                spacing: Space.sm,
                children: [
                  for (final (code, title) in [
                    ('FEMALE', context.l.female),
                    ('MALE', context.l.male),
                  ])
                    ChoiceChip(
                      avatar: Icon(
                        code == 'FEMALE' ? Icons.female : Icons.male,
                      ),
                      label: Text(title),
                      selected: _gender == code,
                      onSelected: _busy
                          ? null
                          : (selected) {
                              if (!selected) return;
                              field.didChange(code);
                              setState(() => _gender = code);
                            },
                    ),
                ],
              ),
              if (_validateAbout && field.hasError)
                Semantics(
                  liveRegion: true,
                  child: Text(
                    field.errorText!,
                    style: TextStyle(color: context.colors.error),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: Space.md),
        OnboardingCountryPicker(
          countryCode: _country,
          enabled: !_busy,
          onChanged: (value) => setState(() => _country = value),
        ),
        const SizedBox(height: Space.md),
        TextFormField(
          controller: _bio,
          maxLength: ProfileCreation.maxBioLength,
          minLines: 2,
          maxLines: 4,
          buildCounter: _counterNearLimit(ProfileCreation.maxBioLength),
          decoration: InputDecoration(labelText: context.l.bio),
          validator: (value) =>
              (value?.trim().length ?? 0) > ProfileCreation.maxBioLength
              ? context.l.onboardingTextLimit(ProfileCreation.maxBioLength)
              : null,
        ),
      ],
    ),
  );

  InputCounterWidgetBuilder _counterNearLimit(int limit) =>
      (context, {required currentLength, required isFocused, maxLength}) =>
          currentLength < limit - 10 ? null : Text('$currentLength / $limit');

  Widget _languagesStep(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(context.l.onboardingNative, style: context.text.titleSmall),
      OutlinedButton.icon(
        key: const ValueKey('onboarding-native'),
        onPressed: _selectNative,
        icon: const Icon(Icons.language),
        label: Text(
          _native == null
              ? context.l.chooseOption
              : languageLabel(context, _native!),
        ),
      ),
      if (_missingNative)
        Semantics(
          liveRegion: true,
          child: Text(
            context.l.onboardingNativeRequired,
            style: TextStyle(color: context.colors.error),
          ),
        ),
      const SizedBox(height: Space.lg),
      Text(context.l.onboardingPractice, style: context.text.titleSmall),
      Text(context.l.onboardingPracticeHelp),
      for (final entry in _learning.entries)
        Padding(
          padding: const EdgeInsets.only(top: Space.sm),
          child: Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  key: ValueKey(entry.key),
                  initialValue: entry.value,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: languageLabel(context, entry.key),
                  ),
                  items: [
                    for (final level in _levels)
                      DropdownMenuItem(
                        value: level,
                        child: Text(levelLabel(context, level)),
                      ),
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => _learning[entry.key] = value);
                    }
                  },
                ),
              ),
              IconButton(
                tooltip:
                    '${context.l.remove}: ${languageLabel(context, entry.key)}',
                onPressed: () => setState(() => _learning.remove(entry.key)),
                icon: const Icon(Icons.close),
              ),
            ],
          ),
        ),
      if (_learning.length < ProfileCreation.maxLearning)
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            key: const ValueKey('onboarding-add-learning'),
            onPressed: _addLearning,
            icon: const Icon(Icons.add),
            label: Text(context.l.addLanguage),
          ),
        ),
    ],
  );

  Widget _personalizeStep(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _choices(
        title: context.l.profileLearningGoals,
        help: context.l.profileLearningGoalsHelp(ProfileCreation.maxObjectives),
        codes: profileObjectiveCodes,
        label: (code) => profileObjectiveLabel(context, code),
        selection: _objectives,
        limit: ProfileCreation.maxObjectives,
      ),
      const SizedBox(height: Space.lg),
      _choices(
        title: context.l.profileInterests,
        help: context.l.profileInterestsHelp(ProfileCreation.maxInterests),
        codes: _moreInterests
            ? profileInterestCodes
            : profileInterestCodes.where(
                (code) =>
                    profileInterestCodes.indexOf(code) < 12 ||
                    _interests.contains(code),
              ),
        label: (code) => profileInterestLabel(context, code),
        selection: _interests,
        limit: ProfileCreation.maxInterests,
      ),
      TextButton(
        onPressed: _busy
            ? null
            : () => setState(() => _moreInterests = !_moreInterests),
        child: Text(
          _moreInterests
              ? context.l.onboardingFewerInterests
              : context.l.onboardingMoreInterests,
        ),
      ),
    ],
  );

  Widget _choices({
    required String title,
    required String help,
    required Iterable<String> codes,
    required String Function(String) label,
    required Set<String> selection,
    required int limit,
  }) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(title, style: context.text.titleSmall),
      Text(help, style: context.text.bodySmall),
      const SizedBox(height: Space.xs),
      Wrap(
        spacing: Space.sm,
        runSpacing: Space.xs,
        children: [
          for (final code in codes)
            FilterChip(
              label: Text(label(code)),
              selected: selection.contains(code),
              onSelected:
                  _busy ||
                      (selection.length >= limit && !selection.contains(code))
                  ? null
                  : (selected) => setState(() {
                      if (selected) {
                        selection.add(code);
                      } else {
                        selection.remove(code);
                      }
                    }),
            ),
        ],
      ),
    ],
  );
}
