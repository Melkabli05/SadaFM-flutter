import 'package:flag/flag.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/language_picker.dart'
    show normalizeLanguageSearch;
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/profile/models/profile_country_catalog.dart';

class OnboardingCountryPicker extends StatelessWidget {
  const OnboardingCountryPicker({
    required this.countryCode,
    required this.enabled,
    required this.onChanged,
    super.key,
  });

  final String? countryCode;
  final bool enabled;
  final ValueChanged<String?> onChanged;

  Future<void> _open(BuildContext context) async {
    final wide = MediaQuery.sizeOf(context).width >= SadaBreakpoints.medium;
    final result = wide
        ? await showDialog<String>(
            context: context,
            builder: (context) => Dialog(
              child: SizedBox(
                width: SadaBreakpoints.modalMaxWidth,
                height: MediaQuery.sizeOf(context).height * .78,
                child: _CountryOptions(countryCode: countryCode),
              ),
            ),
          )
        : await showModalBottomSheet<String>(
            context: context,
            isScrollControlled: true,
            useSafeArea: true,
            showDragHandle: true,
            builder: (context) => LayoutBuilder(
              builder: (context, bounds) {
                final keyboard = MediaQuery.viewInsetsOf(context).bottom;
                final height = (bounds.maxHeight - keyboard).clamp(
                  0.0,
                  bounds.maxHeight,
                );
                return Padding(
                  padding: EdgeInsets.only(bottom: keyboard),
                  child: SizedBox(
                    height: height * .9,
                    child: SafeArea(
                      top: false,
                      child: _CountryOptions(countryCode: countryCode),
                    ),
                  ),
                );
              },
            ),
          );
    if (!context.mounted || result == null) return;
    onChanged(result.isEmpty ? null : result);
  }

  @override
  Widget build(BuildContext context) {
    final selected = profileCountries
        .where((entry) => entry.$1 == countryCode)
        .firstOrNull;
    final label = selected == null
        ? context.l.onboardingNoCountry
        : profileCountryName(
            selected,
            Localizations.localeOf(context).languageCode,
          );
    return OutlinedButton(
      key: const ValueKey('onboarding-country'),
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, 52),
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: Space.md,
          vertical: Space.sm,
        ),
      ),
      onPressed: enabled ? () => _open(context) : null,
      child: Row(
        children: [
          _CountryMark(code: selected?.$1),
          const SizedBox(width: Space.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.l.onboardingCountry,
                  style: context.text.labelMedium?.copyWith(
                    color: context.colors.onSurfaceVariant,
                  ),
                ),
                Text(label, style: context.text.bodyMedium),
              ],
            ),
          ),
          const Icon(Icons.expand_more),
        ],
      ),
    );
  }
}

class _CountryOptions extends StatefulWidget {
  const _CountryOptions({required this.countryCode});

  final String? countryCode;

  @override
  State<_CountryOptions> createState() => _CountryOptionsState();
}

class _CountryOptionsState extends State<_CountryOptions> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final language = Localizations.localeOf(context).languageCode;
    final query = normalizeLanguageSearch(_search.text);
    final countries =
        profileCountries.where((entry) {
          return [
            entry.$1,
            entry.$2,
            entry.$3,
            entry.$4,
          ].any((term) => normalizeLanguageSearch(term).contains(query));
        }).toList()..sort(
          (a, b) => profileCountryName(
            a,
            language,
          ).compareTo(profileCountryName(b, language)),
        );
    final selectedIndex = countries.indexWhere(
      (entry) => entry.$1 == widget.countryCode,
    );
    if (query.isEmpty && selectedIndex > 0) {
      countries.insert(0, countries.removeAt(selectedIndex));
    }
    final showUnset = query.isEmpty;
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        Space.lg,
        Space.xs,
        Space.lg,
        Space.sm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    context.l.onboardingChooseCountry,
                    style: context.text.sheetTitle,
                  ),
                ),
              ),
              IconButton(
                tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
          TextField(
            key: const ValueKey('onboarding-country-search'),
            controller: _search,
            onChanged: (_) => setState(() {}),
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: context.l.onboardingSearchCountries,
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _search.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: context.l.clearSearch,
                      onPressed: () => setState(_search.clear),
                      icon: const Icon(Icons.clear),
                    ),
            ),
          ),
          const SizedBox(height: Space.sm),
          Expanded(
            child: countries.isEmpty && !showUnset
                ? Center(
                    child: Text(
                      context.l.onboardingCountriesNotFound,
                      textAlign: TextAlign.center,
                    ),
                  )
                : ListView.builder(
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    itemCount: countries.length + (showUnset ? 1 : 0),
                    itemBuilder: (context, index) {
                      final country = showUnset && index == 0
                          ? null
                          : countries[index - (showUnset ? 1 : 0)];
                      final code = country?.$1;
                      final selected = code == widget.countryCode;
                      return Semantics(
                        selected: selected,
                        child: ListTile(
                          key: ValueKey(
                            'onboarding-country-option-${code ?? 'unset'}',
                          ),
                          selected: selected,
                          selectedTileColor: context.colors.primaryContainer,
                          iconColor: context.colors.onSurfaceVariant,
                          selectedColor: context.colors.onPrimaryContainer,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(Space.md),
                          ),
                          minTileHeight: 48,
                          leading: _CountryMark(code: code),
                          trailing: selected ? const Icon(Icons.check) : null,
                          title: Text(
                            country == null
                                ? context.l.onboardingNoCountry
                                : profileCountryName(country, language),
                          ),
                          onTap: () => Navigator.pop(context, code ?? ''),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _CountryMark extends StatelessWidget {
  const _CountryMark({required this.code});

  final String? code;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: code == null
        ? const Icon(Icons.public_off_outlined)
        : Flag.fromString(
            code!.toLowerCase(),
            width: 28,
            height: 20,
            fit: BoxFit.fill,
            borderRadius: Space.xs,
            replacement: const Icon(Icons.public_outlined),
          ),
  );
}
