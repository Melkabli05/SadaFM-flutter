import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/language_picker.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';

typedef LanguageOption = ({String code, String label});
typedef PeopleFiltersSelection = ({
  String? spokenLanguage,
  String? learningLanguage,
});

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
  return size.width < SadaBreakpoints.medium
      ? showModalBottomSheet<PeopleFiltersSelection>(
          context: context,
          useSafeArea: true,
          isScrollControlled: true,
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
                resizeForKeyboard: false,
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
    this.resizeForKeyboard = true,
    super.key,
  });

  final List<LanguageOption> spokenOptions;
  final List<LanguageOption> learningOptions;
  final String? spokenLanguage;
  final String? learningLanguage;
  final bool resizeForKeyboard;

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
          bottom: widget.resizeForKeyboard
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

  Widget _buildFilters(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(
          Space.page,
          Space.md,
          Space.sm,
          Space.xs,
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                context.l.peopleFilters,
                style: context.text.dialogTitle,
              ),
            ),
            IconButton(
              tooltip: context.l.close,
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.close),
            ),
          ],
        ),
      ),
      Flexible(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: Space.page),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _group(context, _LanguageRole.spoken),
              const SizedBox(height: Space.md),
              Divider(color: context.colors.outlineVariant),
              const SizedBox(height: Space.md),
              _group(context, _LanguageRole.learning),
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
            final reset = OutlinedButton(
              onPressed: _spokenLanguage == null && _learningLanguage == null
                  ? null
                  : () => setState(() {
                      _spokenLanguage = null;
                      _learningLanguage = null;
                    }),
              child: Text(context.l.resetPeopleFilters),
            );
            final apply = FilledButton(
              onPressed: () => Navigator.pop<PeopleFiltersSelection>(context, (
                spokenLanguage: _spokenLanguage,
                learningLanguage: _learningLanguage,
              )),
              child: Text(
                context.l.applyPeopleFilters,
                textAlign: TextAlign.center,
              ),
            );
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

  Widget _group(BuildContext context, _LanguageRole role) {
    final spoken = role == _LanguageRole.spoken;
    final options = spoken ? widget.spokenOptions : widget.learningOptions;
    final selection = spoken ? _spokenLanguage : _learningLanguage;
    final title = spoken ? context.l.theySpeak : context.l.theyAreLearning;
    final colors = context.colors;
    final ink = colors.onPrimaryContainer;
    final active = colors.primaryContainer;

    Widget choice(String? code, String label) => ChoiceChip(
      key: ValueKey('people-filter-${role.name}-${code ?? "all"}'),
      label: Text(label),
      labelStyle: TextStyle(color: selection == code ? ink : colors.onSurface),
      selected: selection == code,
      selectedColor: active,
      backgroundColor: colors.surfaceContainer,
      checkmarkColor: ink,
      showCheckmark: true,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      visualDensity: VisualDensity.standard,
      side: BorderSide.none,
      shape: selection == code ? SadaShapes.large : SadaShapes.pill,
      onSelected: (_) => _select(role, code),
    );

    return Semantics(
      container: true,
      explicitChildNodes: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                spoken ? Icons.graphic_eq : Icons.school_outlined,
                color: spoken ? colors.primary : colors.tertiary,
              ),
              const SizedBox(width: Space.sm),
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(title, style: context.text.titleMedium),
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
    );
  }

  Widget _buildLanguagePicker(BuildContext context, _LanguageRole role) {
    final spoken = role == _LanguageRole.spoken;
    final options = spoken ? widget.spokenOptions : widget.learningOptions;
    final codes = options.map((option) => option.code).toList(growable: false);
    return LanguagePickerContent(
      key: ValueKey(role),
      title: spoken ? context.l.theySpeak : context.l.theyAreLearning,
      selectedLanguage: spoken ? _spokenLanguage : _learningLanguage,
      preferredLanguages: codes,
      allowedLanguages: codes,
      allowAll: false,
      onSelected: (code) => _select(role, code),
      onClose: () => setState(() => _picking = null),
    );
  }
}
