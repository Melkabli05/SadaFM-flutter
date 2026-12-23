import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoSheetRoute;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:sadafm_mobile/design_system/content_sheet.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/language_picker.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';

typedef LanguageOption = ({String code, String label});
typedef PeopleFiltersSelection = ({
  String? spokenLanguage,
  String? learningLanguage,
});

/// Native single-selection filter, shared by the inline and modal People UI.
ChoiceChip peopleLanguageChoice(
  BuildContext context, {
  Key? key,
  required String label,
  required bool selected,
  required ValueChanged<bool> onSelected,
  Color? backgroundColor,
  SadaAccent accent = SadaAccent.ocean,
}) {
  final colors = context.colors;
  final tone = accent.colors(colors);
  return ChoiceChip(
    key: key,
    label: Text(label),
    labelStyle: context.text.labelLarge?.copyWith(
      color: selected ? tone.onContainer : colors.onSurface,
    ),
    selected: selected,
    selectedColor: tone.container,
    backgroundColor: backgroundColor,
    checkmarkColor: tone.onContainer,
    showCheckmark: true,
    materialTapTargetSize: MaterialTapTargetSize.padded,
    visualDensity: VisualDensity.standard,
    shape: selected ? SadaShapes.pill : SadaShapes.small,
    chipAnimationStyle: SadaMotion.shouldReduceMotion(context)
        ? ChipAnimationStyle(
            enableAnimation: AnimationStyle.noAnimation,
            selectAnimation: AnimationStyle.noAnimation,
            avatarDrawerAnimation: AnimationStyle.noAnimation,
          )
        : null,
    onSelected: onSelected,
  );
}

/// Use the same adaptive native editor for live and fixture directories.
Future<PeopleFiltersSelection?> showPeopleFilters(
  BuildContext context, {
  required List<LanguageOption> spokenOptions,
  required List<LanguageOption> learningOptions,
  required String? spokenLanguage,
  required String? learningLanguage,
}) async {
  FocusManager.instance.primaryFocus?.unfocus();
  final size = MediaQuery.sizeOf(context);
  if (size.width < SadaBreakpoints.medium &&
      !kIsWeb &&
      Theme.of(context).platform == TargetPlatform.iOS) {
    return showSadaContentSheet<PeopleFiltersSelection>(
      context: context,
      isScrollControlled: true,
      builder: (_) => MemberDirectoryFilterSheet(
        spokenOptions: spokenOptions,
        learningOptions: learningOptions,
        spokenLanguage: spokenLanguage,
        learningLanguage: learningLanguage,
      ),
    );
  }
  return size.width < SadaBreakpoints.medium
      ? showModalBottomSheet<PeopleFiltersSelection>(
          context: context,
          useRootNavigator: true,
          useSafeArea: true,
          isScrollControlled: true,
          sheetAnimationStyle: SadaMotion.controlSheet(context),
          backgroundColor: context.colors.surface,
          shape: SadaShapes.sheet,
          constraints: BoxConstraints(
            maxHeight: size.height * .92,
            maxWidth: SadaBreakpoints.modalMaxWidth,
          ),
          builder: (_) => MemberDirectoryFilterSheet(
            spokenOptions: spokenOptions,
            learningOptions: learningOptions,
            spokenLanguage: spokenLanguage,
            learningLanguage: learningLanguage,
          ),
        )
      : showDialog<PeopleFiltersSelection>(
          context: context,
          builder: (_) => Dialog(
            backgroundColor: context.colors.surface,
            shape: SadaShapes.extraLarge,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: 440,
                maxHeight: size.height * .82,
              ),
              child: MemberDirectoryFilterSheet(
                spokenOptions: spokenOptions,
                learningOptions: learningOptions,
                spokenLanguage: spokenLanguage,
                learningLanguage: learningLanguage,
                inDialog: true,
              ),
            ),
          ),
        );
}

class MemberDirectoryFilterSheet extends StatefulWidget {
  const MemberDirectoryFilterSheet({
    required this.spokenOptions,
    required this.learningOptions,
    required this.spokenLanguage,
    required this.learningLanguage,
    this.inDialog = false,
    super.key,
  });

  final List<LanguageOption> spokenOptions;
  final List<LanguageOption> learningOptions;
  final String? spokenLanguage;
  final String? learningLanguage;
  final bool inDialog;

  @override
  State<MemberDirectoryFilterSheet> createState() =>
      _MemberDirectoryFilterSheetState();
}

enum _LanguageRole { spoken, learning }

class _MemberDirectoryFilterSheetState
    extends State<MemberDirectoryFilterSheet> {
  static const _visibleOptions = 5;
  late String? _spokenLanguage = widget.spokenLanguage;
  late String? _learningLanguage = widget.learningLanguage;
  _LanguageRole? _picking;

  void _select(_LanguageRole role, String? language) {
    setState(() {
      if (role == _LanguageRole.spoken) {
        _spokenLanguage = language;
      } else {
        _learningLanguage = language;
      }
      _picking = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final picking = _picking;
    return PopScope<PeopleFiltersSelection>(
      canPop: picking == null,
      onPopInvokedWithResult: (popped, _) {
        if (!popped && _picking != null) setState(() => _picking = null);
      },
      child: AnimatedPadding(
        duration: SadaMotion.duration(context, SadaMotion.fast),
        curve: SadaMotion.spatialCurve,
        padding: EdgeInsets.only(
          bottom: !widget.inDialog
              ? MediaQuery.viewInsetsOf(context).bottom
              : 0,
        ),
        child: SafeArea(
          top: false,
          child: picking == null
              ? _buildFilters(context)
              : _buildLanguagePicker(context, picking),
        ),
      ),
    );
  }

  Widget _buildFilters(BuildContext context) {
    final appleSheet = ModalRoute.of(context) is CupertinoSheetRoute;
    // Leave enough scroll viewport for a full language chip at accessibility
    // sizes on short phones. Only the primary action needs to stay pinned.
    final shortLargeText =
        MediaQuery.sizeOf(context).height < 560 &&
        SadaLayout.stacksForLargeText(context, at: 16);
    final reset = TextButton(
      onPressed: _spokenLanguage == null && _learningLanguage == null
          ? null
          : () => setState(() {
              _spokenLanguage = null;
              _learningLanguage = null;
            }),
      child: Text(context.l.resetPeopleFilters),
    );
    return Column(
      mainAxisSize: appleSheet ? MainAxisSize.max : MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsetsDirectional.fromSTEB(
            Space.page,
            widget.inDialog || appleSheet ? Space.md : 0,
            Space.sm,
            Space.sm,
          ),
          child: Row(
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    context.l.peopleFilters,
                    style: context.text.dialogTitle,
                  ),
                ),
              ),
              if (ModalRoute.of(context) is! CupertinoSheetRoute)
                IconButton(
                  tooltip: context.l.close,
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                ),
            ],
          ),
        ),
        Flexible(
          fit: appleSheet ? FlexFit.tight : FlexFit.loose,
          child: SingleChildScrollView(
            controller: sadaSheetScrollController(context),
            padding: const EdgeInsets.symmetric(horizontal: Space.page),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _group(context, _LanguageRole.spoken),
                const SizedBox(height: Space.sm),
                _group(context, _LanguageRole.learning),
                if (shortLargeText) reset,
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            Space.page,
            Space.md,
            Space.page,
            Space.page,
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final reduce = SadaMotion.shouldReduceMotion(context);
              final apply = FilledButton.icon(
                style: FilledButton.styleFrom(
                  minimumSize: const Size(48, 56),
                  sizeVariant: ButtonSizeVariant.medium,
                  shapeVariant: ButtonShapeVariant.round,
                  animationDuration: reduce ? Duration.zero : null,
                  shape: reduce ? SadaShapes.pill : null,
                ),
                icon: const Icon(Icons.check_rounded),
                onPressed: () =>
                    Navigator.pop<PeopleFiltersSelection>(context, (
                      spokenLanguage: _spokenLanguage,
                      learningLanguage: _learningLanguage,
                    )),
                label: Text(
                  context.l.applyPeopleFilters,
                  textAlign: TextAlign.center,
                ),
              );
              if (shortLargeText) return apply;
              if (constraints.maxWidth < 240 ||
                  SadaLayout.stacksForLargeText(context, at: 16)) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    reset,
                    const SizedBox(height: Space.xs),
                    apply,
                  ],
                );
              }
              return Row(
                children: [
                  reset,
                  const SizedBox(width: Space.sm),
                  Expanded(child: apply),
                ],
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _group(BuildContext context, _LanguageRole role) {
    final spoken = role == _LanguageRole.spoken;
    final options = spoken ? widget.spokenOptions : widget.learningOptions;
    final selection = spoken ? _spokenLanguage : _learningLanguage;
    final title = spoken ? context.l.theySpeak : context.l.theyAreLearning;
    final colors = context.colors;
    final roleAccent = spoken ? SadaAccent.ocean : SadaAccent.lavender;
    final accent = roleAccent.colors(colors);
    // Keep the panel quieter than its selected role-specific choice so the shape
    // and tonal selection remain visible in both themes.
    final panel = Color.alphaBlend(
      accent.container.withValues(alpha: .36),
      colors.surface,
    );
    Widget choice(String? code, String label) => peopleLanguageChoice(
      context,
      key: ValueKey('people-filter-${role.name}-${code ?? "all"}'),
      label: label,
      selected: selection == code,
      backgroundColor: colors.surfaceContainerLowest,
      accent: roleAccent,
      onSelected: (_) => _select(role, code),
    );

    return Semantics(
      container: true,
      explicitChildNodes: true,
      child: Card.filled(
        key: ValueKey('people-filter-group-${role.name}'),
        color: panel,
        shape: SadaShapes.large,
        child: Padding(
          padding: const EdgeInsets.all(Space.sm),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  ExcludeSemantics(
                    child: Icon(
                      spoken ? Icons.graphic_eq : Icons.school_outlined,
                      color: accent.onContainer,
                    ),
                  ),
                  const SizedBox(width: Space.sm),
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        title,
                        style: context.text.titleMedium?.copyWith(
                          color: accent.onContainer,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: Space.xs),
              Wrap(
                spacing: Space.xs,
                children: [
                  choice(null, context.l.anyLanguage),
                  for (final (index, option) in options.indexed)
                    if (index < _visibleOptions || option.code == selection)
                      choice(option.code, option.label),
                  if (options.length > _visibleOptions)
                    TextButton.icon(
                      onPressed: () => setState(() => _picking = role),
                      icon: const Icon(Icons.search),
                      label: Text(context.l.searchLanguages),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLanguagePicker(BuildContext context, _LanguageRole role) {
    final spoken = role == _LanguageRole.spoken;
    final options = spoken ? widget.spokenOptions : widget.learningOptions;
    final codes = options.map((option) => option.code).toList(growable: false);
    final appleSheet = ModalRoute.of(context) is CupertinoSheetRoute;
    final picker = LanguagePickerContent(
      showHeader: !appleSheet,
      key: ValueKey(role),
      title: spoken ? context.l.theySpeak : context.l.theyAreLearning,
      selectedLanguage: spoken ? _spokenLanguage : _learningLanguage,
      preferredLanguages: codes,
      allowedLanguages: codes,
      allowAll: false,
      onSelected: (code) => _select(role, code),
      onClose: () => setState(() => _picking = null),
    );
    if (!appleSheet) return picker;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            onPressed: () => setState(() => _picking = null),
            icon: const BackButtonIcon(),
            label: Text(context.l.peopleFilters),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: Space.page,
            vertical: Space.xs,
          ),
          child: Semantics(
            header: true,
            child: Text(
              spoken ? context.l.theySpeak : context.l.theyAreLearning,
              style: context.text.sectionTitle,
            ),
          ),
        ),
        Expanded(child: picker),
      ],
    );
  }
}
