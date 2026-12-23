import 'dart:math' as math;

import 'package:flag/flag.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:sadafm_mobile/design_system/content_sheet.dart';
import 'package:sadafm_mobile/design_system/text_selection_menu.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/l10n/language_labels.dart';

const _allLanguagesResult = '__all_languages__';

Future<void> showLanguagePicker(
  BuildContext context, {
  String? title,
  required String? selectedLanguage,
  required ValueChanged<String?> onSelected,
  Iterable<String> preferredLanguages = const [],
  Iterable<String>? allowedLanguages,
  bool allowAll = false,
}) async {
  FocusManager.instance.primaryFocus?.unfocus();
  final preferences = preferredLanguages.toList(growable: false);
  final allowed = allowedLanguages
      ?.map(baseLanguageCode)
      .toList(growable: false);
  final size = MediaQuery.sizeOf(context);
  final compact = size.width < SadaBreakpoints.medium;
  final fullScreen =
      compact &&
      (size.height < 500 || SadaLayout.stacksForLargeText(context, at: 22));
  final String? result;
  if (compact && !kIsWeb && Theme.of(context).platform == TargetPlatform.iOS) {
    result = await showSadaContentSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(sheetContext).bottom,
        ),
        child: SafeArea(
          top: false,
          child: LanguagePickerContent(
            title: title,
            selectedLanguage: selectedLanguage,
            preferredLanguages: preferences,
            allowedLanguages: allowed,
            allowAll: allowAll,
            onSelected: (value) => Navigator.pop(sheetContext, value),
            onClose: () => Navigator.pop(sheetContext),
          ),
        ),
      ),
    );
  } else if (fullScreen) {
    result = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (_) => LanguagePickerScreen(
          title: title,
          selectedLanguage: selectedLanguage,
          preferredLanguages: preferences,
          allowedLanguages: allowed,
          allowAll: allowAll,
        ),
      ),
    );
  } else if (compact) {
    result = await showModalBottomSheet<String>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      showDragHandle: true,
      sheetAnimationStyle: SadaMotion.controlSheet(context),
      shape: SadaShapes.sheet,
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(sheetContext).bottom,
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            key: const ValueKey('language-picker-bottom-sheet'),
            width: double.infinity,
            height: math.min(680, size.height * .84),
            child: LanguagePickerContent(
              title: title,
              selectedLanguage: selectedLanguage,
              preferredLanguages: preferences,
              allowedLanguages: allowed,
              allowAll: allowAll,
              onSelected: (value) => Navigator.pop(sheetContext, value),
              onClose: () => Navigator.pop(sheetContext),
            ),
          ),
        ),
      ),
    );
  } else {
    result = await showDialog<String>(
      context: context,
      builder: (dialogContext) => Dialog(
        child: SizedBox(
          width: SadaBreakpoints.modalMaxWidth,
          height: math.min(
            680.0,
            MediaQuery.sizeOf(dialogContext).height * .82,
          ),
          child: LanguagePickerContent(
            title: title,
            selectedLanguage: selectedLanguage,
            preferredLanguages: preferences,
            allowedLanguages: allowed,
            allowAll: allowAll,
            showHeader: true,
            onSelected: (value) => Navigator.pop(dialogContext, value),
            onClose: () => Navigator.pop(dialogContext),
          ),
        ),
      ),
    );
  }
  if (result == null) return;
  onSelected(result == _allLanguagesResult ? null : result);
}

class LanguagePickerScreen extends StatelessWidget {
  const LanguagePickerScreen({
    this.title,
    required this.selectedLanguage,
    required this.preferredLanguages,
    this.allowedLanguages,
    required this.allowAll,
    super.key,
  });

  final String? title;
  final String? selectedLanguage;
  final List<String> preferredLanguages;
  final List<String>? allowedLanguages;
  final bool allowAll;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(title ?? context.l.chooseLanguage)),
    body: LanguagePickerContent(
      title: title,
      selectedLanguage: selectedLanguage,
      preferredLanguages: preferredLanguages,
      allowedLanguages: allowedLanguages,
      allowAll: allowAll,
      showHeader: false,
      onSelected: (value) => Navigator.pop(context, value),
      onClose: () => Navigator.pop(context),
    ),
  );
}

class LanguagePickerContent extends StatefulWidget {
  const LanguagePickerContent({
    required this.selectedLanguage,
    required this.preferredLanguages,
    this.allowedLanguages,
    required this.allowAll,
    required this.onSelected,
    required this.onClose,
    this.title,
    this.showHeader = true,
    super.key,
  });

  final String? selectedLanguage;
  final List<String> preferredLanguages;
  final List<String>? allowedLanguages;
  final bool allowAll;
  final ValueChanged<String> onSelected;
  final VoidCallback onClose;
  final String? title;
  final bool showHeader;

  @override
  State<LanguagePickerContent> createState() => _LanguagePickerContentState();
}

class _LanguagePickerContentState extends State<LanguagePickerContent> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final preferredCodes = {
      for (final code in widget.preferredLanguages)
        if (languageOption(code) != null) baseLanguageCode(code),
    };
    final allowedCodes = widget.allowedLanguages?.toSet();
    final query = normalizeLanguageSearch(_search.text);
    final filtered = [
      for (final language in languageCatalog)
        if ((allowedCodes == null || allowedCodes.contains(language.code)) &&
            _matches(context, language.code, query))
          language.code,
    ];
    final preferred = <String>[];
    for (final code in [
      if (widget.selectedLanguage != null)
        baseLanguageCode(widget.selectedLanguage!),
      ...widget.preferredLanguages.map(baseLanguageCode),
      ...filtered,
    ]) {
      if (preferredCodes.contains(code) &&
          filtered.contains(code) &&
          !preferred.contains(code)) {
        preferred.add(code);
      }
    }
    final others = [
      for (final code in filtered)
        if (!preferredCodes.contains(code)) code,
    ];
    final entries = _entries(context, query, preferred, others);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.showHeader)
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(
              Space.page,
              Space.md,
              Space.sm,
              Space.xs,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    widget.title ?? context.l.chooseLanguage,
                    style: context.text.dialogTitle,
                  ),
                ),
                if (sadaSheetScrollController(context) == null)
                  IconButton(
                    tooltip: context.l.close,
                    onPressed: widget.onClose,
                    icon: const Icon(Icons.close),
                  ),
              ],
            ),
          ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Space.page),
          child: InputDecorationTheme(
            filled: false,
            constraints: const BoxConstraints(),
            child: SearchBar(
              key: const ValueKey('language-picker-search'),
              controller: _search,
              contextMenuBuilder: sadaTextSelectionMenu,
              textInputAction: TextInputAction.search,
              onChanged: (_) => setState(() {}),
              hintText: context.l.searchLanguages,
              leading: const Icon(Icons.search),
              trailing: [
                if (_search.text.isNotEmpty)
                  IconButton(
                    tooltip: context.l.clearSearch,
                    onPressed: () => setState(_search.clear),
                    icon: const Icon(Icons.clear),
                  ),
              ],
            ),
          ),
        ),
        Expanded(
          child: entries.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(Space.page),
                    child: Text(context.l.noLanguagesFound),
                  ),
                )
              : ListView.builder(
                  key: const ValueKey('language-picker-list'),
                  controller: sadaSheetScrollController(context),
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsetsDirectional.fromSTEB(
                    Space.sm,
                    Space.sm,
                    Space.sm,
                    Space.lg,
                  ),
                  itemCount: entries.length,
                  itemBuilder: (context, index) =>
                      _entry(context, entries[index]),
                ),
        ),
      ],
    );
  }

  List<_LanguagePickerEntry> _entries(
    BuildContext context,
    String query,
    List<String> preferred,
    List<String> others,
  ) {
    final entries = <_LanguagePickerEntry>[];
    if (widget.allowAll) {
      entries.add(
        _LanguagePickerEntry.action(
          code: _allLanguagesResult,
          label: context.l.allLanguages,
          selected: widget.selectedLanguage == null,
        ),
      );
    }
    if (query.isNotEmpty) {
      if (preferred.isNotEmpty || others.isNotEmpty) {
        entries.add(_LanguagePickerEntry.header(context.l.searchResults));
        entries.addAll([
          for (final code in [...preferred, ...others])
            _languageEntry(context, code),
        ]);
      }
      return entries;
    }
    if (preferred.isNotEmpty) {
      entries.add(_LanguagePickerEntry.header(context.l.yourLanguages));
      entries.addAll([
        for (final code in preferred) _languageEntry(context, code),
      ]);
    }
    if (others.isNotEmpty) {
      entries.add(_LanguagePickerEntry.header(context.l.allLanguages));
      entries.addAll([
        for (final code in others) _languageEntry(context, code),
      ]);
    }
    return entries;
  }

  _LanguagePickerEntry _languageEntry(BuildContext context, String code) {
    final label = languageLabel(context, code);
    final nativeName = languageNativeLabel(code);
    return _LanguagePickerEntry.language(
      code: code,
      label: label,
      nativeName: nativeName.toLowerCase() == label.toLowerCase()
          ? null
          : nativeName,
      rtl: languageOption(code)?.rtl ?? false,
      selected: baseLanguageCode(widget.selectedLanguage ?? '') == code,
    );
  }

  Widget _entry(BuildContext context, _LanguagePickerEntry entry) {
    if (entry.isHeader) {
      return Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(
          Space.md,
          Space.md,
          Space.md,
          Space.xs,
        ),
        child: Semantics(
          header: true,
          child: Text(entry.label, style: context.text.labelLarge),
        ),
      );
    }
    if (entry.isAction) {
      return ListTile(
        selected: entry.selected,
        selectedTileColor: context.colors.primaryContainer,
        leading: const ExcludeSemantics(child: Icon(Icons.language)),
        title: Text(entry.label),
        trailing: entry.selected
            ? ExcludeSemantics(
                child: Icon(Icons.check, color: context.colors.primary),
              )
            : null,
        onTap: () => widget.onSelected(entry.code!),
      );
    }

    final code = entry.code!;
    final selected = entry.selected;
    final flagCountryCode = languageFlagCountryCodeFor(code);
    return ListTile(
      key: ValueKey('language-option-$code'),
      minVerticalPadding: Space.xs,
      titleAlignment: ListTileTitleAlignment.center,
      selected: selected,
      selectedTileColor: context.colors.primaryContainer,
      leading: SizedBox(
        width: 40,
        height: 40,
        child: ExcludeSemantics(
          child: Center(
            child: flagCountryCode == null
                ? Icon(Icons.language, color: context.colors.onSurfaceVariant)
                : Flag.fromString(
                    flagCountryCode.toLowerCase(),
                    width: 32,
                    height: 24,
                    fit: BoxFit.fill,
                    borderRadius: Space.xs,
                    replacement: const Icon(Icons.language),
                  ),
          ),
        ),
      ),
      title: Text(entry.label),
      subtitle: entry.nativeName == null
          ? null
          : Text(
              entry.nativeName!,
              textDirection: entry.rtl ? TextDirection.rtl : null,
            ),
      trailing: selected
          ? ExcludeSemantics(
              child: Icon(Icons.check, color: context.colors.primary),
            )
          : null,
      onTap: () => widget.onSelected(code),
    );
  }

  bool _matches(BuildContext context, String code, String query) {
    if (query.isEmpty) return true;
    final option = languageOption(code)!;
    final terms = [
      code,
      languageLabel(context, code),
      option.name,
      option.nativeName,
      ...languageSearchAliases[code] ?? const <String>[],
    ];
    return terms.any((term) => normalizeLanguageSearch(term).contains(query));
  }
}

const _foldGroups = <String, String>{
  'a': 'àáâãäåāăąǎǟǡǻȁȃȧạảấầẩẫậắằẳẵặ',
  'c': 'çćĉċč',
  'd': 'ďđð',
  'e': 'èéêëēĕėęěẽẹẻếềểễệ',
  'g': 'ĝğġģǧǵ',
  'h': 'ĥħ',
  'i': 'ìíîïĩīĭįıǐỉị',
  'j': 'ĵ',
  'k': 'ķ',
  'l': 'ĺļľŀł',
  'n': 'ñńņňŉŋ',
  'o': 'òóôõöōŏőǒǫǭȍȏơọỏốồổỗộớờởỡợ',
  'r': 'ŕŗř',
  's': 'śŝşšș',
  't': 'ţťŧț',
  'u': 'ùúûüũūŭůűųǔưụủứừửữự',
  'w': 'ŵẁẃẅ',
  'y': 'ýÿŷỳỵỷỹ',
  'z': 'źżž',
  'α': 'ά',
  'ε': 'έ',
  'η': 'ή',
  'ι': 'ίϊΐ',
  'ο': 'ό',
  'υ': 'ύϋΰ',
  'ω': 'ώ',
};

final _searchFold = <String, String>{
  for (final group in _foldGroups.entries)
    for (final rune in group.value.runes) String.fromCharCode(rune): group.key,
  'æ': 'ae',
  'œ': 'oe',
  'ß': 'ss',
  'ø': 'o',
  'þ': 'th',
};

String normalizeLanguageSearch(String value) {
  final folded = StringBuffer();
  for (final rune in value.trim().toLowerCase().runes) {
    final character = String.fromCharCode(rune);
    folded.write(_searchFold[character] ?? character);
  }
  return folded
      .toString()
      .replaceAll(RegExp(r'[\u0300-\u036f\u064b-\u065f\u0670]'), '')
      .replaceAll(RegExp('[أإآٱ]'), 'ا')
      .replaceAll('ى', 'ي')
      .replaceAll(RegExp("['’`\\-_,./()]+"), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}

class _LanguagePickerEntry {
  const _LanguagePickerEntry.header(this.label)
    : isHeader = true,
      isAction = false,
      code = null,
      nativeName = null,
      rtl = false,
      selected = false;

  const _LanguagePickerEntry.action({
    required this.code,
    required this.label,
    required this.selected,
  }) : isHeader = false,
       isAction = true,
       nativeName = null,
       rtl = false;

  const _LanguagePickerEntry.language({
    required this.code,
    required this.label,
    required this.nativeName,
    required this.rtl,
    required this.selected,
  }) : isHeader = false,
       isAction = false;

  final String label;
  final String? code;
  final String? nativeName;
  final bool rtl;
  final bool selected;
  final bool isHeader;
  final bool isAction;
}
