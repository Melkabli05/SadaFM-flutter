import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/request_feedback.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/profile/presentation/providers/member_profile_provider.dart';
import 'package:sadafm_mobile/features/profile/presentation/providers/profile_languages.dart';
import 'package:sadafm_mobile/l10n/language_labels.dart';

class LanguageMatrixSection extends ConsumerStatefulWidget {
  const LanguageMatrixSection({
    required this.userId,
    this.editable = false,
    super.key,
  });

  final String userId;
  final bool editable;

  @override
  ConsumerState<LanguageMatrixSection> createState() =>
      _LanguageMatrixSectionState();
}

class _LanguageMatrixSectionState extends ConsumerState<LanguageMatrixSection> {
  static const _removeAction = 'remove-language';
  static const _levels = ['BEGINNER', 'INTERMEDIATE', 'ADVANCED', 'FLUENT'];
  final Set<String> pending = {};

  Future<void> _addLanguage() async {
    final matrix = ref
        .read(profileLanguagesProvider(widget.userId))
        .asData
        ?.value;
    if (matrix == null) return;
    final existing = {
      ...matrix.nativeLanguages,
      for (final entry in matrix.learningLanguages) entry.languageCode,
    };
    final available = languageCodes.where((code) => !existing.contains(code));
    final code = await showModalBottomSheet<String>(
      context: context,
      useSafeArea: true,
      builder: (context) => ListView(
        shrinkWrap: true,
        children: [
          for (final language in available)
            ListTile(
              title: Text(languageLabel(context, language)),
              onTap: () => Navigator.pop(context, language),
            ),
        ],
      ),
    );
    if (code == null || !mounted) return;
    await _mutate(
      code,
      () => ref.read(memberProfileProvider.notifier).addLearning(code),
    );
  }

  Future<void> _updateLevel(String code, String level) => _mutate(
    code,
    () => ref
        .read(memberProfileProvider.notifier)
        .addLearning(code, proficiencyLevel: level),
  );

  Future<void> _removeLanguage(String code) => _mutate(
    code,
    () => ref.read(memberProfileProvider.notifier).removeLearning(code),
  );

  Future<void> _mutate(String code, Future<void> Function() action) async {
    if (pending.contains(code)) return;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => pending.add(code));
    Object? failure;
    try {
      await action();
    } catch (error) {
      failure = error;
    } finally {
      if (mounted) {
        ref.invalidate(profileLanguagesProvider(widget.userId));
        setState(() => pending.remove(code));
      }
    }
    if (failure != null && mounted) {
      messenger.showSnackBar(
        SnackBar(content: Text(requestMessage(context, failure))),
      );
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(context.l.languages, style: context.text.titleLarge),
      ref
          .watch(profileLanguagesProvider(widget.userId))
          .when(
            loading: () => const LinearProgressIndicator(),
            error: (error, _) => RequestFeedback(
              error,
              () => ref.invalidate(profileLanguagesProvider(widget.userId)),
            ),
            data: (matrix) => Column(
              children: [
                for (final code in matrix.nativeLanguages)
                  ListTile(
                    leading: CircleAvatar(
                      backgroundColor: context.colors.primaryContainer,
                      foregroundColor: context.colors.onPrimaryContainer,
                      child: const Icon(Icons.record_voice_over_outlined),
                    ),
                    title: Text(languageLabel(context, code)),
                    subtitle: Text(context.l.native),
                  ),
                if (matrix.learningLanguages.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(context.l.noLearningLanguages),
                    ),
                  ),
                for (final entry in matrix.learningLanguages)
                  ListTile(
                    leading: CircleAvatar(
                      backgroundColor: context.colors.tertiaryContainer,
                      foregroundColor: context.colors.onTertiaryContainer,
                      child: const Icon(Icons.translate),
                    ),
                    title: Text(languageLabel(context, entry.languageCode)),
                    subtitle: Text(
                      '${context.l.learning} · ${levelLabel(context, entry.proficiencyLevel)}',
                    ),
                    trailing: widget.editable
                        ? pending.contains(entry.languageCode)
                              ? const SizedBox.square(
                                  dimension: 24,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : PopupMenuButton<String>(
                                  tooltip: context.l.manageLanguage,
                                  onSelected:
                                      pending.contains(entry.languageCode)
                                      ? null
                                      : (value) {
                                          if (value == _removeAction) {
                                            _removeLanguage(entry.languageCode);
                                          } else if (value !=
                                              entry.proficiencyLevel) {
                                            _updateLevel(
                                              entry.languageCode,
                                              value,
                                            );
                                          }
                                        },
                                  itemBuilder: (context) => [
                                    for (final level in _levels)
                                      PopupMenuItem(
                                        value: level,
                                        child: Text(levelLabel(context, level)),
                                      ),
                                    const PopupMenuDivider(),
                                    PopupMenuItem(
                                      value: _removeAction,
                                      child: Text(context.l.removeLanguage),
                                    ),
                                  ],
                                )
                        : null,
                  ),
                if (widget.editable &&
                    languageCodes.any(
                      (code) =>
                          !matrix.nativeLanguages.contains(code) &&
                          !matrix.learningLanguages.any(
                            (entry) => entry.languageCode == code,
                          ),
                    ))
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: TextButton.icon(
                      onPressed: pending.isEmpty ? _addLanguage : null,
                      icon: const Icon(Icons.add),
                      label: Text(context.l.addLanguage),
                    ),
                  ),
              ],
            ),
          ),
    ],
  );
}
