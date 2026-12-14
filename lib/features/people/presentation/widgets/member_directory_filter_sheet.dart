import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';

typedef LanguageOption = ({String code, String label});
typedef PeopleFiltersSelection = ({
  String? spokenLanguage,
  String? learningLanguage,
});

class MemberDirectoryFilterSheet extends StatefulWidget {
  const MemberDirectoryFilterSheet({
    required this.spokenOptions,
    required this.learningOptions,
    required this.spokenLanguage,
    required this.learningLanguage,
    super.key,
  });

  final List<LanguageOption> spokenOptions;
  final List<LanguageOption> learningOptions;
  final String? spokenLanguage;
  final String? learningLanguage;

  @override
  State<MemberDirectoryFilterSheet> createState() =>
      _MemberDirectoryFilterSheetState();
}

class _MemberDirectoryFilterSheetState
    extends State<MemberDirectoryFilterSheet> {
  late String? _spokenLanguage = widget.spokenLanguage;
  late String? _learningLanguage = widget.learningLanguage;

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Padding(
      padding: const EdgeInsets.fromLTRB(
        Space.page,
        Space.md,
        Space.page,
        Space.page,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(context.l.filterPartners, style: context.text.titleLarge),
          const SizedBox(height: Space.lg),
          _LanguageDropdown(
            label: context.l.theySpeak,
            value: _spokenLanguage,
            options: widget.spokenOptions,
            onChanged: (value) => setState(() => _spokenLanguage = value),
          ),
          const SizedBox(height: Space.md),
          _LanguageDropdown(
            label: context.l.theyAreLearning,
            value: _learningLanguage,
            options: widget.learningOptions,
            onChanged: (value) => setState(() => _learningLanguage = value),
          ),
          const SizedBox(height: Space.xl),
          Row(
            children: [
              TextButton(
                onPressed: () => setState(() {
                  _spokenLanguage = null;
                  _learningLanguage = null;
                }),
                child: Text(context.l.clearFilters),
              ),
              const Spacer(),
              FilledButton(
                onPressed: () =>
                    Navigator.pop<PeopleFiltersSelection>(context, (
                      spokenLanguage: _spokenLanguage,
                      learningLanguage: _learningLanguage,
                    )),
                child: Text(context.l.apply),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}

class _LanguageDropdown extends StatelessWidget {
  const _LanguageDropdown({
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
  });

  final String label;
  final String? value;
  final List<LanguageOption> options;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) => DropdownButtonFormField<String>(
    initialValue: value ?? '',
    isExpanded: true,
    decoration: InputDecoration(labelText: label),
    items: [
      DropdownMenuItem<String>(value: '', child: Text(context.l.anyLanguage)),
      for (final option in options)
        DropdownMenuItem<String>(value: option.code, child: Text(option.label)),
    ],
    onChanged: (value) =>
        onChanged(value == null || value.isEmpty ? null : value),
  );
}
