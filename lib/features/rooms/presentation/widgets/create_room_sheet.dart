import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadafm_mobile/design_system/language_picker_sheet.dart';
import 'package:sadafm_mobile/design_system/request_feedback.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/discovery/models/daily_conversation_prompt.dart';
import 'package:sadafm_mobile/features/profile/models/member_profile.dart';
import 'package:sadafm_mobile/features/profile/presentation/providers/member_profile_provider.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/live_voice_provider.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/conversation_topic_suggestions.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_language_choices.dart';
import 'package:sadafm_mobile/l10n/language_labels.dart';

Future<String?> showCreateRoomSheet(
  BuildContext context, {
  String? initialTitle,
  String? initialLanguage,
}) {
  final size = MediaQuery.sizeOf(context);
  final fullScreen =
      size.height < 560 || SadaLayout.stacksForLargeText(context, at: 20);
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: !fullScreen,
    backgroundColor: context.colors.surface,
    shape: fullScreen ? const RoundedRectangleBorder() : SadaShapes.sheet,
    constraints: BoxConstraints(
      maxWidth: SadaBreakpoints.modalMaxWidth,
      maxHeight: size.height * (fullScreen ? 1 : .92),
    ),
    builder: (_) => CreateRoomSheet(
      initialTitle: initialTitle,
      initialLanguage: initialLanguage,
    ),
  );
}

class CreateRoomSheet extends ConsumerStatefulWidget {
  const CreateRoomSheet({this.initialTitle, this.initialLanguage, super.key});

  final String? initialTitle;
  final String? initialLanguage;

  @override
  ConsumerState<CreateRoomSheet> createState() => _CreateRoomSheetState();
}

class _CreateRoomSheetState extends ConsumerState<CreateRoomSheet> {
  static const _maximumTitleLength = 80;

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title;
  bool _submitting = false;
  int _topicRotation = 0;
  String? _selectedLanguage;
  String? _submissionError;

  @override
  void initState() {
    super.initState();
    _title = TextEditingController(text: widget.initialTitle ?? '');
    _selectedLanguage = widget.initialLanguage;
  }

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(memberProfileProvider);
    final voice = ref.watch(liveVoiceProvider);
    return ListenableBuilder(
      listenable: voice,
      builder: (context, _) => AnimatedPadding(
        duration: SadaMotion.duration(context, SadaMotion.fast),
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final windowHeight = MediaQuery.sizeOf(context).height;
            final availableHeight = constraints.hasBoundedHeight
                ? constraints.maxHeight
                : windowHeight * .92;
            return ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: math.max(0.0, availableHeight),
              ),
              child: profile.when(
                data: (value) => value == null
                    ? _profileUnavailable(context)
                    : _buildForm(context, value, voice),
                error: (error, _) => _profileError(context, error),
                loading: () => _loading(context),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildForm(
    BuildContext context,
    MemberProfile profile,
    LiveVoice voice,
  ) {
    final languages = _quickLanguages(profile);
    final language = _effectiveLanguage(profile, languages);
    final suggestions = DailyConversationPrompt.suggestionsForLanguage(
      language,
      interests: profile.details.interests,
      learningObjectives: profile.details.learningObjectives,
      rotation: _topicRotation,
    );
    final roomId = voice.roomId;
    final isBusy = _submitting || voice.busy;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _header(context),
        Flexible(
          fit: FlexFit.loose,
          child: Form(
            key: _formKey,
            child: SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsetsDirectional.fromSTEB(
                Space.lg,
                Space.sm,
                Space.lg,
                Space.md,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    context.l.startRoomPrompt,
                    style: context.text.titleMedium,
                  ),
                  const SizedBox(height: Space.sm),
                  TextFormField(
                    controller: _title,
                    enabled: !isBusy,
                    maxLength: _maximumTitleLength,
                    maxLines: 2,
                    minLines: 1,
                    textCapitalization: TextCapitalization.sentences,
                    textInputAction: TextInputAction.done,
                    onChanged: (_) => setState(() => _submissionError = null),
                    onFieldSubmitted: (_) => _startRoom(profile, language),
                    validator: _validateTitle,
                    buildCounter:
                        (
                          context, {
                          required currentLength,
                          required isFocused,
                          required maxLength,
                        }) => currentLength < _maximumTitleLength - 16
                        ? const SizedBox.shrink()
                        : Align(
                            alignment: AlignmentDirectional.centerEnd,
                            child: Text(
                              context.l.roomTitleCount(
                                currentLength,
                                _maximumTitleLength,
                              ),
                              style: context.text.labelSmall,
                            ),
                          ),
                    decoration: InputDecoration(
                      labelText: context.l.roomTopicTitle,
                      hintText: context.l.roomTopicHint,
                      alignLabelWithHint: true,
                    ),
                  ),
                  const SizedBox(height: Space.md),
                  RoomLanguageChoices(
                    languages: languages,
                    selectedLanguage: language,
                    onSelected: isBusy
                        ? (_) {}
                        : (value) => setState(() {
                            _selectedLanguage = value;
                            _submissionError = null;
                          }),
                    onMore: isBusy
                        ? () {}
                        : () => _openLanguagePicker(language),
                  ),
                  const SizedBox(height: Space.md),
                  ConversationTopicSuggestions(
                    title: context.l.needTopic,
                    topics: [for (final prompt in suggestions) prompt.topic],
                    showAnotherLabel: context.l.showAnotherTopic,
                    useTopicLabel: context.l.useThisTopic,
                    onSelected: isBusy ? (_) {} : _useSuggestion,
                    onShowAnother: isBusy
                        ? () {}
                        : () => setState(() => _topicRotation++),
                  ),
                  if (_submissionError != null) ...[
                    const SizedBox(height: Space.xs),
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        _submissionError!,
                        style: TextStyle(color: context.colors.error),
                      ),
                    ),
                  ],
                  if (roomId != null) ...[
                    const SizedBox(height: Space.xs),
                    Text(
                      context.l.alreadyInRoom,
                      style: context.text.bodySmall?.copyWith(
                        color: context.colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
        _footer(context, profile, language, voice, roomId, isBusy),
      ],
    );
  }

  Widget _header(BuildContext context) => Padding(
    padding: const EdgeInsetsDirectional.fromSTEB(
      Space.lg,
      Space.sm,
      Space.sm,
      Space.xs,
    ),
    child: Row(
      children: [
        Expanded(
          child: Text(context.l.createRoom, style: context.text.titleLarge),
        ),
        IconButton(
          tooltip: context.l.close,
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.close),
        ),
      ],
    ),
  );

  Widget _footer(
    BuildContext context,
    MemberProfile profile,
    String language,
    LiveVoice voice,
    String? roomId,
    bool isBusy,
  ) => Padding(
    padding: const EdgeInsetsDirectional.fromSTEB(
      Space.lg,
      Space.xs,
      Space.lg,
      Space.sm,
    ),
    child: SafeArea(
      top: false,
      child: SizedBox(
        width: double.infinity,
        child: roomId != null
            ? FilledButton.tonal(
                onPressed: () => Navigator.pop(context, roomId),
                child: Text(context.l.returnRoom),
              )
            : FilledButton(
                onPressed: isBusy ? null : () => _startRoom(profile, language),
                child: isBusy
                    ? Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                          const SizedBox(width: Space.sm),
                          Text(context.l.startingRoom),
                        ],
                      )
                    : Text(context.l.startRoomAction),
              ),
      ),
    ),
  );

  Widget _loading(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      _header(context),
      const Padding(
        padding: EdgeInsets.all(Space.xxl),
        child: CircularProgressIndicator(),
      ),
    ],
  );

  Widget _profileUnavailable(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      _header(context),
      Padding(
        padding: const EdgeInsets.all(Space.lg),
        child: RequestFeedback(
          StateError(context.l.profileUnavailable),
          () => ref.invalidate(memberProfileProvider),
        ),
      ),
    ],
  );

  Widget _profileError(BuildContext context, Object error) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      _header(context),
      Padding(
        padding: const EdgeInsets.all(Space.lg),
        child: RequestFeedback(
          error,
          () => ref.invalidate(memberProfileProvider),
        ),
      ),
    ],
  );

  String? _validateTitle(String? value) {
    final title = value?.trim() ?? '';
    if (title.isEmpty) return context.l.startRoomTitleRequired;
    if (title.length > _maximumTitleLength) {
      return context.l.startRoomTitleTooLong;
    }
    return null;
  }

  List<String> _quickLanguages(MemberProfile profile) {
    final preferred = <String>[
      ?_selectedLanguage,
      ?widget.initialLanguage,
      ...profile.learning,
      ...profile.nativeLanguages,
      profile.nativeLanguage,
    ];
    final supported = <String>{...languageCodes, ...preferred};
    return [
      for (final code in preferred.toSet())
        if (supported.contains(code)) code,
    ];
  }

  String _effectiveLanguage(MemberProfile profile, List<String> languages) {
    if (_selectedLanguage != null && languages.contains(_selectedLanguage)) {
      return _selectedLanguage!;
    }
    if (profile.learning.isNotEmpty &&
        languages.contains(profile.learning.first)) {
      return profile.learning.first;
    }
    if (languages.contains(profile.nativeLanguage)) {
      return profile.nativeLanguage;
    }
    return languages.first;
  }

  Future<void> _openLanguagePicker(String selectedLanguage) =>
      showLanguagePickerSheet(
        context,
        selectedLanguage: selectedLanguage,
        onSelected: (value) {
          if (value != null && mounted) {
            setState(() {
              _selectedLanguage = value;
              _submissionError = null;
            });
          }
        },
      );

  void _useSuggestion(String topic) {
    _title.value = TextEditingValue(
      text: topic,
      selection: TextSelection.collapsed(offset: topic.length),
    );
    setState(() => _submissionError = null);
  }

  Future<void> _startRoom(MemberProfile profile, String language) async {
    if (_submitting) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    final voice = ref.read(liveVoiceProvider);
    if (voice.roomId != null) {
      setState(() => _submissionError = context.l.alreadyInRoom);
      return;
    }
    if (voice.busy) {
      return;
    }
    setState(() {
      _submitting = true;
      _submissionError = null;
    });
    try {
      final id = await voice.create(
        _title.text.trim(),
        language,
        profile.nativeLanguage,
      );
      if (mounted && id != null) {
        Navigator.pop(context, id);
      }
      if (mounted && id == null && voice.roomId == null) {
        setState(() => _submissionError = context.l.roomStartFailed);
      }
    } catch (_) {
      if (mounted) setState(() => _submissionError = context.l.roomStartFailed);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }
}
