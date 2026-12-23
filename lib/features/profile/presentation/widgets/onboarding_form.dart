import 'dart:typed_data';

import 'package:sadafm_mobile/design_system/loading_indicator.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:cupertino_ui/cupertino_ui.dart'
    show CupertinoButton, CupertinoNavigationBar;
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/language_picker.dart';
import 'package:sadafm_mobile/design_system/text_selection_menu.dart';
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
import 'package:sadafm_mobile/features/profile/presentation/widgets/profile_language_tile.dart';
import 'package:sadafm_mobile/features/profile/presentation/widgets/language_level_sheet.dart';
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

  Future<void> _save() async {
    if (_busy || _step != 2 || _native == null || _gender == null) return;
    FocusManager.instance.primaryFocus?.unfocus();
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
              interests: _interests.toList(),
              objectives: _objectives.toList(),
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

  Future<void> _manageLearning(String code) async {
    final current = _learning[code];
    if (current == null || _busy) return;
    const remove = 'remove-language';
    final value = await showLanguageLevelSheet(
      context,
      language: code,
      current: current,
      levels: _levels,
      removeValue: remove,
    );
    if (!mounted || _busy || value == null || !_learning.containsKey(code)) {
      return;
    }
    setState(() {
      if (value == remove) {
        _learning.remove(code);
      } else {
        _learning[code] = value;
      }
    });
  }

  bool _ios(BuildContext context) =>
      !kIsWeb && Theme.of(context).platform == TargetPlatform.iOS;

  PreferredSizeWidget _appBar(BuildContext context) {
    final brand = Row(
      mainAxisSize: MainAxisSize.min,
      spacing: Space.xs,
      children: [
        Image.asset(
          Theme.of(context).brightness == Brightness.dark
              ? 'assets/brand/mark_dark.png'
              : 'assets/brand/mark.png',
          width: 28,
          height: 24,
          excludeFromSemantics: true,
        ),
        Flexible(
          child: Text(
            'SadaFM',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.text.brandTitle,
          ),
        ),
      ],
    );
    final signOut = _busy ? null : ref.read(sessionProvider.notifier).signOut;
    // On compact windows at large system text, keep the same action available
    // without letting an unbounded localized toolbar label overflow.
    final compactSignOut =
        MediaQuery.sizeOf(context).width < SadaBreakpoints.medium &&
        SadaLayout.stacksForLargeText(context, at: 16);
    if (_ios(context) && !SadaLayout.stacksForLargeText(context, at: 16)) {
      return CupertinoNavigationBar(
        automaticallyImplyLeading: false,
        automaticallyImplyMiddle: false,
        transitionBetweenRoutes: false,
        enableBackgroundFilterBlur: false,
        automaticBackgroundVisibility: false,
        backgroundColor: context.colors.surface,
        brightness: Theme.of(context).brightness,
        border: null,
        leading: _step == 0
            ? null
            : CupertinoButton(
                minimumSize: const Size.square(48),
                padding: EdgeInsets.zero,
                onPressed: _busy ? null : () => _goTo(_step - 1),
                child: Semantics(
                  label: MaterialLocalizations.of(context).backButtonTooltip,
                  child: IconTheme(
                    data: IconThemeData(color: context.colors.primary),
                    child: const BackButtonIcon(),
                  ),
                ),
              ),
        middle: brand,
        trailing: CupertinoButton(
          minimumSize: const Size.square(48),
          padding: const EdgeInsets.symmetric(horizontal: Space.xs),
          onPressed: signOut,
          child: Text(context.l.signOut),
        ),
      );
    }
    return AppBar(
      automaticallyImplyLeading: false,
      title: brand,
      titleTextStyle: context.text.brandTitle,
      actions: [
        Padding(
          padding: const EdgeInsetsDirectional.only(end: Space.sm),
          child: compactSignOut
              ? IconButton(
                  tooltip: context.l.signOut,
                  icon: const Icon(Icons.logout),
                  style: IconButton.styleFrom(
                    minimumSize: const Size.square(48),
                  ),
                  onPressed: signOut,
                )
              : TextButton(
                  style: TextButton.styleFrom(minimumSize: const Size(0, 48)),
                  onPressed: signOut,
                  child: Text(context.l.signOut),
                ),
        ),
      ],
    );
  }

  ChipAnimationStyle? _chipMotion(BuildContext context) =>
      SadaMotion.shouldReduceMotion(context)
      ? ChipAnimationStyle(
          enableAnimation: AnimationStyle.noAnimation,
          selectAnimation: AnimationStyle.noAnimation,
          avatarDrawerAnimation: AnimationStyle.noAnimation,
        )
      : null;

  @override
  Widget build(BuildContext context) {
    final titles = [
      context.l.onboardingAbout,
      context.l.onboardingLanguages,
      context.l.onboardingPersonalize,
    ];
    final progress = context.l.onboardingProgress(_step + 1, _steps);
    return PopScope<Object?>(
      canPop: _step == 0 && !_busy,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !_busy && _step > 0) _goTo(_step - 1);
      },
      child: Scaffold(
        appBar: _appBar(context),
        body: SafeArea(
          top: false,
          child: LayoutBuilder(
            builder: (context, bounds) {
              final expanded =
                  bounds.maxWidth >= SadaBreakpoints.expanded &&
                  !SadaLayout.stacksForLargeText(context, at: 16);
              final medium = bounds.maxWidth >= SadaBreakpoints.medium;
              final pinActions =
                  !expanded ||
                  bounds.maxHeight < 480 ||
                  MediaQuery.viewInsetsOf(context).bottom > 0;
              final inset = expanded
                  ? Space.xl
                  : bounds.maxWidth < SadaBreakpoints.extraCompact
                  ? Space.sm
                  : Space.lg;
              const supportWidth = 224.0;
              const paneGap = Space.xl;
              final header = _OnboardingStepHeader(
                key: const ValueKey('onboarding-step-header'),
                step: _step,
                steps: _steps,
                progress: progress,
                title: titles[_step],
                detail: _step == 2 ? context.l.onboardingOptional : null,
                compact:
                    !expanded &&
                    (bounds.maxWidth < SadaBreakpoints.extraCompact ||
                        bounds.maxHeight < 460),
              );
              final form = KeyedSubtree(
                key: const ValueKey('onboarding-step-content'),
                child: switch (_step) {
                  0 => _aboutStep(context),
                  1 => _languagesStep(context),
                  _ => _personalizeStep(context),
                },
              );
              return Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: expanded
                        ? SadaBreakpoints.contentMaxWidth
                        : medium
                        ? SadaBreakpoints.modalMaxWidth
                        : 480,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: ListView(
                          key: const ValueKey('onboarding-scroll'),
                          controller: _scroll,
                          padding: EdgeInsetsDirectional.fromSTEB(
                            inset,
                            Space.sm,
                            inset,
                            Space.lg,
                          ),
                          keyboardDismissBehavior:
                              ScrollViewKeyboardDismissBehavior.onDrag,
                          children: [
                            Flex(
                              direction: expanded
                                  ? Axis.horizontal
                                  : Axis.vertical,
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              spacing: expanded ? paneGap : Space.lg,
                              children: [
                                SizedBox(
                                  width: expanded
                                      ? supportWidth
                                      : double.infinity,
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    spacing: Space.sm,
                                    children: [
                                      header,
                                      if (expanded)
                                        _OnboardingStepOverview(
                                          titles: titles,
                                          current: _step,
                                        ),
                                    ],
                                  ),
                                ),
                                Flexible(
                                  flex: expanded ? 1 : 0,
                                  child: SizedBox(
                                    width: double.infinity,
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: [
                                        form,
                                        if (!pinActions) ...[
                                          const SizedBox(height: Space.lg),
                                          _actionBar(context, expanded: true),
                                        ],
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      if (pinActions)
                        Padding(
                          padding: EdgeInsetsDirectional.fromSTEB(
                            inset + (expanded ? supportWidth + paneGap : 0),
                            0,
                            inset,
                            Space.xs,
                          ),
                          child: _actionBar(context, expanded: expanded),
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _actionBar(BuildContext context, {required bool expanded}) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    mainAxisSize: MainAxisSize.min,
    spacing: Space.sm,
    children: [
      const Divider(height: 1),
      if (_error case final error?)
        Semantics(
          liveRegion: true,
          child: Text(
            requestMessage(context, error),
            style: TextStyle(color: context.colors.error),
          ),
        ),
      Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        spacing: Space.sm,
        children: [
          if (_step > 0 &&
              (!_ios(context) ||
                  SadaLayout.stacksForLargeText(context, at: 16)))
            IconButton.filledTonal(
              tooltip: MaterialLocalizations.of(context).backButtonTooltip,
              icon: const BackButtonIcon(),
              style: IconButton.styleFrom(
                backgroundColor: context.colors.surfaceContainerHigh,
                foregroundColor: context.colors.onSurfaceVariant,
                minimumSize: const Size.square(48),
              ),
              onPressed: _busy ? null : () => _goTo(_step - 1),
            ),
          if (expanded) ...[
            const Spacer(),
            SizedBox(width: 240, child: _primary(context)),
          ] else
            Expanded(child: _primary(context)),
        ],
      ),
    ],
  );

  Widget _primary(BuildContext context) => FilledButton(
    key: const ValueKey('onboarding-primary'),
    style: FilledButton.styleFrom(
      minimumSize: const Size(48, 56),
      sizeVariant: ButtonSizeVariant.medium,
      shapeVariant: ButtonShapeVariant.round,
      animationDuration: SadaMotion.shouldReduceMotion(context)
          ? Duration.zero
          : null,
      shape: SadaMotion.shouldReduceMotion(context) ? SadaShapes.pill : null,
    ),
    onPressed: _busy ? null : (_step == 2 ? _save : _continue),
    child: _busy
        ? Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: Space.sm,
            children: [
              ExcludeSemantics(child: SadaLoadingIndicator(strokeWidth: 2)),
              Text(context.l.onboardingSaving),
            ],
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
        TextFormField(
          key: const ValueKey('onboarding-name'),
          controller: _name,
          maxLength: ProfileCreation.maxNameLength,
          textCapitalization: TextCapitalization.words,
          autofillHints: const [AutofillHints.name],
          textInputAction: TextInputAction.done,
          contextMenuBuilder: sadaTextSelectionMenu,
          onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
          buildCounter: _counterNearLimit(ProfileCreation.maxNameLength),
          decoration: InputDecoration(
            labelText: context.l.displayName,
            prefixIcon: const Icon(Icons.person_outline_rounded),
          ),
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
              if (_ios(context))
                RadioGroup<String>(
                  groupValue: _gender,
                  onChanged: (code) {
                    if (_busy || code == null || code == _gender) return;
                    field.didChange(code);
                    setState(() => _gender = code);
                  },
                  child: Column(
                    spacing: Space.xxs,
                    children: [
                      for (final (code, title) in [
                        ('FEMALE', context.l.female),
                        ('MALE', context.l.male),
                      ])
                        RadioListTile<String>.adaptive(
                          key: ValueKey('onboarding-gender-$code'),
                          value: code,
                          enabled: !_busy,
                          minTileHeight: 48,
                          useCupertinoCheckmarkStyle: true,
                          activeColor: context.colors.primary,
                          selected: _gender == code,
                          shape: _gender == code
                              ? SadaShapes.pill
                              : SadaShapes.small,
                          tileColor: context.colors.surfaceContainerLow,
                          selectedTileColor: context.colors.primaryContainer,
                          title: Text(
                            title,
                            style: TextStyle(
                              color: _gender == code
                                  ? context.colors.onPrimaryContainer
                                  : context.colors.onSurface,
                            ),
                          ),
                        ),
                    ],
                  ),
                )
              else
                Wrap(
                  spacing: Space.sm,
                  children: [
                    for (final (code, title) in [
                      ('FEMALE', context.l.female),
                      ('MALE', context.l.male),
                    ])
                      ChoiceChip(
                        avatar: _gender == code
                            ? null
                            : Icon(
                                code == 'FEMALE' ? Icons.female : Icons.male,
                              ),
                        label: Text(title),
                        materialTapTargetSize: MaterialTapTargetSize.padded,
                        showCheckmark: true,
                        shape: _gender == code
                            ? SadaShapes.pill
                            : SadaShapes.small,
                        selectedColor: context.colors.primaryContainer,
                        checkmarkColor: context.colors.onPrimaryContainer,
                        labelStyle: _gender == code
                            ? TextStyle(
                                color: context.colors.onPrimaryContainer,
                              )
                            : null,
                        chipAnimationStyle: _chipMotion(context),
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
        Card.filled(
          key: const ValueKey('onboarding-optional-details'),
          margin: EdgeInsets.zero,
          shape: SadaShapes.large,
          color: context.colors.surfaceContainerLow,
          semanticContainer: false,
          child: Padding(
            padding: const EdgeInsets.all(Space.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  context.l.onboardingMoreAbout,
                  style: context.text.titleSmall,
                ),
                const SizedBox(height: Space.xs),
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
                            width: 52,
                            height: 52,
                            fit: BoxFit.cover,
                            excludeFromSemantics: true,
                            errorBuilder: (_, _, _) =>
                                const PersonAvatar('', radius: 26),
                          ),
                        ),
                        null => ValueListenableBuilder<TextEditingValue>(
                          valueListenable: _name,
                          builder: (context, name, _) =>
                              PersonAvatar(name.text.trim(), radius: 26),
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
                        onPressed: _busy
                            ? null
                            : () => setState(() => _avatar = null),
                        icon: const Icon(Icons.close),
                      ),
                  ],
                ),
                const SizedBox(height: Space.sm),
                OnboardingCountryPicker(
                  countryCode: _country,
                  enabled: !_busy,
                  onChanged: (value) => setState(() => _country = value),
                ),
                const SizedBox(height: Space.md),
                TextFormField(
                  controller: _bio,
                  textCapitalization: TextCapitalization.sentences,
                  contextMenuBuilder: sadaTextSelectionMenu,
                  onTapOutside: (_) =>
                      FocusManager.instance.primaryFocus?.unfocus(),
                  maxLength: ProfileCreation.maxBioLength,
                  minLines: 2,
                  maxLines: 4,
                  buildCounter: _counterNearLimit(ProfileCreation.maxBioLength),
                  decoration: InputDecoration(labelText: context.l.bio),
                  validator: (value) =>
                      (value?.trim().length ?? 0) > ProfileCreation.maxBioLength
                      ? context.l.onboardingTextLimit(
                          ProfileCreation.maxBioLength,
                        )
                      : null,
                ),
              ],
            ),
          ),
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
      const SizedBox(height: Space.xs),
      if (_native case final code?)
        ProfileLanguageTile(
          key: const ValueKey('onboarding-native'),
          code: code,
          ownerLayout: true,
          onManage: _selectNative,
          manageLabel: context.l.onboardingNative,
        )
      else
        FilledButton.tonal(
          key: const ValueKey('onboarding-native'),
          style: FilledButton.styleFrom(
            minimumSize: const Size(48, 56),
            sizeVariant: ButtonSizeVariant.medium,
            shapeVariant: ButtonShapeVariant.square,
            backgroundColor: context.colors.primaryContainer,
            foregroundColor: context.colors.onPrimaryContainer,
            padding: const EdgeInsets.symmetric(
              horizontal: Space.md,
              vertical: Space.sm,
            ),
          ).copyWith(shape: SadaShapes.press(context, rest: SadaShapes.large)),
          onPressed: _selectNative,
          child: Row(
            spacing: Space.sm,
            children: [
              const Icon(Icons.language_rounded),
              Expanded(
                child: Text(
                  _native == null
                      ? context.l.chooseOption
                      : languageLabel(context, _native!),
                ),
              ),
              const Icon(Icons.expand_more_rounded),
            ],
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
      Text(context.l.onboardingPracticeHelp, style: context.text.bodySmall),
      const SizedBox(height: Space.xs),
      if (_learning.isNotEmpty)
        ProfileLearningTiles(
          ownerLayout: true,
          tiles: [
            for (final entry in _learning.entries)
              ProfileLanguageTile(
                key: ValueKey('onboarding-learning-${entry.key}'),
                code: entry.key,
                level: entry.value,
                ownerLayout: true,
                onManage: () => _manageLearning(entry.key),
              ),
          ],
        ),
      if (_learning.isNotEmpty) const SizedBox(height: Space.sm),
      if (_learning.length < ProfileCreation.maxLearning)
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: ProfileAddLanguageButton(
            key: const ValueKey('onboarding-add-learning'),
            onPressed: _addLearning,
            label: context.l.addLanguage,
          ),
        ),
    ],
  );

  Widget _personalizeStep(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _choices(
        title: context.l.profileLearningGoals,
        icon: Icons.flag_outlined,
        help: context.l.profileLearningGoalsHelp(ProfileCreation.maxObjectives),
        codes: profileObjectiveCodes,
        label: (code) => profileObjectiveLabel(context, code),
        selection: _objectives,
        limit: ProfileCreation.maxObjectives,
      ),
      const SizedBox(height: Space.lg),
      _choices(
        title: context.l.profileInterests,
        icon: Icons.interests_outlined,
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
    required IconData icon,
    required String help,
    required Iterable<String> codes,
    required String Function(String) label,
    required Set<String> selection,
    required int limit,
  }) => Card.filled(
    margin: EdgeInsets.zero,
    shape: SadaShapes.large,
    color: context.colors.surfaceContainerLow,
    semanticContainer: false,
    child: Padding(
      padding: const EdgeInsets.all(Space.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            spacing: Space.sm,
            children: [
              ExcludeSemantics(
                child: Icon(icon, size: 18, color: context.colors.primary),
              ),
              Expanded(child: Text(title, style: context.text.titleSmall)),
            ],
          ),
          Text(help, style: context.text.bodySmall),
          const SizedBox(height: Space.xs),
          Wrap(
            spacing: Space.sm,
            runSpacing: Space.xs,
            children: [
              for (final code in codes)
                FilterChip(
                  label: Text(label(code)),
                  materialTapTargetSize: MaterialTapTargetSize.padded,
                  visualDensity: VisualDensity.standard,
                  showCheckmark: true,
                  selectedColor: context.colors.tertiaryContainer,
                  checkmarkColor: context.colors.onTertiaryContainer,
                  labelStyle: selection.contains(code)
                      ? TextStyle(color: context.colors.onTertiaryContainer)
                      : null,
                  shape: selection.contains(code)
                      ? SadaShapes.pill
                      : SadaShapes.small,
                  chipAnimationStyle: _chipMotion(context),
                  selected: selection.contains(code),
                  onSelected:
                      _busy ||
                          (selection.length >= limit &&
                              !selection.contains(code))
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
      ),
    ),
  );
}

class _OnboardingStepHeader extends StatelessWidget {
  const _OnboardingStepHeader({
    required this.step,
    required this.steps,
    required this.progress,
    required this.title,
    this.detail,
    this.compact = false,
    super.key,
  });

  final int step, steps;
  final String progress, title;
  final String? detail;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final (accent, icon) = switch (step) {
      0 => (SadaAccent.ocean, Icons.person_outline_rounded),
      1 => (SadaAccent.lavender, Icons.translate_rounded),
      _ => (SadaAccent.ocean, Icons.tune_rounded),
    };
    final tone = accent.colors(context.colors);
    return Semantics(
      header: true,
      liveRegion: true,
      label: detail == null
          ? '$progress. $title'
          : '$progress. $title. $detail',
      child: ExcludeSemantics(
        child: Material(
          color: tone.container,
          shape: SadaShapes.large,
          child: Padding(
            padding: EdgeInsets.all(compact ? Space.sm : Space.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: Space.sm,
              children: [
                Row(
                  spacing: Space.sm,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            progress,
                            style: context.text.labelMedium?.copyWith(
                              color: tone.onContainer,
                            ),
                          ),
                          Text(
                            title,
                            style:
                                (compact
                                        ? context.text.titleLarge
                                        : context.text.onboardingHeadline)
                                    ?.copyWith(color: tone.onContainer),
                          ),
                        ],
                      ),
                    ),
                    if (!compact)
                      SizedBox.square(
                        dimension: Space.xxl,
                        child: Icon(icon, color: tone.ink),
                      ),
                  ],
                ),
                LinearProgressIndicator(
                  key: const ValueKey('onboarding-progress'),
                  value: (step + 1) / steps,
                  minHeight: Space.xs,
                  color: tone.ink,
                  backgroundColor: tone.onContainer.withValues(alpha: .17),
                  borderRadius: BorderRadius.circular(SadaRadii.medium),
                  trackGap: 4,
                ),
                if (detail case final description?)
                  Text(
                    description,
                    style: context.text.bodySmall?.copyWith(
                      color: tone.onContainer,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Supporting pane on expanded windows only. A plain read-only list of the
/// remaining steps, so it cannot bypass required-field validation.
class _OnboardingStepOverview extends StatelessWidget {
  const _OnboardingStepOverview({required this.titles, required this.current});
  final List<String> titles;
  final int current;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    // The accessible current step and total are already in the header.
    child: Card.filled(
      key: const ValueKey('onboarding-step-overview'),
      semanticContainer: false,
      margin: EdgeInsets.zero,
      color: context.colors.surfaceContainerLow,
      shape: SadaShapes.large,
      child: Column(
        children: [
          for (final (index, title) in titles.indexed)
            ListTile(
              minTileHeight: 48,
              contentPadding: const EdgeInsets.symmetric(horizontal: Space.md),
              leading: Icon(
                index < current
                    ? Icons.check_circle_outline
                    : index == current
                    ? Icons.radio_button_checked
                    : Icons.radio_button_unchecked,
                color: index <= current
                    ? context.colors.primary
                    : context.colors.onSurfaceVariant,
              ),
              title: Text(
                title,
                style: context.text.bodyMedium?.copyWith(
                  fontWeight: index == current ? FontWeight.w600 : null,
                ),
              ),
            ),
        ],
      ),
    ),
  );
}
