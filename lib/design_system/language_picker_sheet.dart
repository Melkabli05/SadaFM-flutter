import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/l10n/language_labels.dart';

const _allLanguagesResult = '__all_languages__';

Future<void> showLanguagePickerSheet(
  BuildContext context, {
  required String? selectedLanguage,
  required ValueChanged<String?> onSelected,
  bool allowAll = false,
}) async {
  final selection = await showModalBottomSheet<String>(
    context: context,
    useSafeArea: true,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: context.colors.surface,
    constraints: const BoxConstraints(maxWidth: SadaBreakpoints.modalMaxWidth),
    builder: (_) => _LanguagePickerSheet(
      selectedLanguage: selectedLanguage,
      allowAll: allowAll,
    ),
  );
  if (selection == _allLanguagesResult) {
    onSelected(null);
  } else if (selection != null) {
    onSelected(selection);
  }
}

class _LanguagePickerSheet extends StatefulWidget {
  const _LanguagePickerSheet({
    required this.selectedLanguage,
    required this.allowAll,
  });

  final String? selectedLanguage;
  final bool allowAll;

  @override
  State<_LanguagePickerSheet> createState() => _LanguagePickerSheetState();
}

class _LanguagePickerSheetState extends State<_LanguagePickerSheet> {
  String query = '';

  @override
  Widget build(BuildContext context) {
    final normalizedQuery = query.trim().toLowerCase();
    final languages = [
      for (final code in languageCodes)
        if (languageLabel(
              context,
              code,
            ).toLowerCase().contains(normalizedQuery) ||
            code.contains(normalizedQuery))
          (code: code, label: languageLabel(context, code)),
    ]..sort((left, right) => left.label.compareTo(right.label));
    final options = [
      if (widget.allowAll) (code: null, label: context.l.allLanguages),
      ...languages,
    ];
    final availableHeight =
        MediaQuery.sizeOf(context).height -
        MediaQuery.viewInsetsOf(context).bottom;
    final sheetHeight = math.min(640.0, availableHeight * .78);

    return SafeArea(
      top: false,
      child: AnimatedPadding(
        duration: SadaMotion.duration(context, SadaMotion.fast),
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SizedBox(
          height: sheetHeight,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(
                  Space.page,
                  Space.sm,
                  Space.page,
                  Space.xs,
                ),
                child: Text(
                  context.l.chooseLanguage,
                  style: context.text.titleLarge,
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: Space.page),
                child: TextField(
                  onChanged: (value) => setState(() => query = value),
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.search),
                    hintText: context.l.searchLanguages,
                  ),
                ),
              ),
              Expanded(
                child: options.isEmpty
                    ? Center(child: Text(context.l.noLanguagesFound))
                    : ListView.builder(
                        itemCount: options.length,
                        itemBuilder: (context, index) {
                          final option = options[index];
                          final selected =
                              option.code == widget.selectedLanguage;
                          return ListTile(
                            selected: selected,
                            title: Text(option.label),
                            trailing: selected
                                ? Icon(
                                    Icons.check,
                                    color: context.colors.primary,
                                  )
                                : null,
                            onTap: () => Navigator.pop(
                              context,
                              option.code ?? _allLanguagesResult,
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
