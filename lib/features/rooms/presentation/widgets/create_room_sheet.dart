import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadafm_mobile/design_system/language_picker.dart';
import 'package:sadafm_mobile/design_system/request_feedback.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/discovery/models/daily_conversation_prompt.dart';
import 'package:sadafm_mobile/features/profile/models/member_profile.dart';
import 'package:sadafm_mobile/features/profile/presentation/providers/member_profile_provider.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/live_voice_provider.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/conversation_starter_suggestion.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/leave_live_room.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/language_exchange_choices.dart';
import 'package:sadafm_mobile/l10n/language_labels.dart';

const _defaultRoomTopic = 'Just chatting';
const _defaultStageSeats = 8;
const _minimumStageSeats = 2;
const _maximumStageSeats = 12;

Future<String?> showCreateRoomSheet(
  BuildContext context, {
  String? initialTitle,
  String? initialLanguage,
  String? initialNativeLanguage,
  String? initialTopic,
  int? initialMaxStageSeats,
  bool allowRoomSwitch = false,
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
      initialNativeLanguage: initialNativeLanguage,
      initialTopic: initialTopic,
      initialMaxStageSeats: initialMaxStageSeats,
      allowRoomSwitch: allowRoomSwitch,
    ),
  );
}

class CreateRoomSheet extends ConsumerStatefulWidget {
  const CreateRoomSheet({
    this.initialTitle,
    this.initialLanguage,
    this.initialNativeLanguage,
    this.initialTopic,
    this.initialMaxStageSeats,
    this.allowRoomSwitch = false,
    super.key,
  });

  final String? initialTitle;
  final String? initialLanguage;
  final String? initialNativeLanguage;
  final String? initialTopic;
  final int? initialMaxStageSeats;
  final bool allowRoomSwitch;

  @override
  ConsumerState<CreateRoomSheet> createState() => _CreateRoomSheetState();
}

class _CreateRoomSheetState extends ConsumerState<CreateRoomSheet> {
  static const _maximumTitleLength = 80;
  static const _maximumTopicLength = 255;

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _topic;
  bool _submitting = false;
  bool _settingsExpanded = false;
  int _topicRotation = 0;
  int _maxStageSeats = _defaultStageSeats;
  String? _practiceLanguage;
  String? _speakerLanguage;
  String? _submissionError;

  @override
  void initState() {
    super.initState();
    _title = TextEditingController(text: widget.initialTitle ?? '');
    _topic = TextEditingController(
      text: widget.initialTopic ?? _defaultRoomTopic,
    );
    _maxStageSeats = _validSeatCount(widget.initialMaxStageSeats)
        ? widget.initialMaxStageSeats!
        : _defaultStageSeats;
  }

  @override
  void dispose() {
    _title.dispose();
    _topic.dispose();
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
        curve: SadaMotion.spatialCurve,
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
    final practiceLanguage = _practiceLanguageFor(profile);
    final speakerLanguage = _speakerLanguageFor(profile);
    final suggestion = _suggestionFor(profile, practiceLanguage);
    final roomId = voice.roomId;
    final isBusy = _submitting || voice.busy;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _header(context),
        if (widget.allowRoomSwitch && roomId != null)
          ListTile(
            contentPadding: const EdgeInsetsDirectional.symmetric(
              horizontal: Space.lg,
            ),
            leading: const Icon(Icons.graphic_eq),
            title: Text(
              voice.joined?.room.title ?? context.l.returnRoom,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: Text(
              voice.micOn
                  ? context.l.micOn
                  : voice.reconnecting
                  ? context.l.reconnecting
                  : context.l.micOff,
            ),
            trailing: voice.micOn
                ? IconButton(
                    tooltip: context.l.mute,
                    icon: const Icon(Icons.mic),
                    onPressed: () => voice.microphone(false),
                  )
                : null,
          ),
        Flexible(
          fit: FlexFit.loose,
          child: Form(
            key: _formKey,
            child: SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsetsDirectional.fromSTEB(
                Space.lg,
                Space.xs,
                Space.lg,
                Space.md,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextFormField(
                    key: const ValueKey('create-room-title'),
                    controller: _title,
                    enabled: !isBusy,
                    maxLength: _maximumTitleLength,
                    maxLines: 2,
                    minLines: 1,
                    textCapitalization: TextCapitalization.sentences,
                    textInputAction: TextInputAction.done,
                    onChanged: (_) => setState(() => _submissionError = null),
                    onFieldSubmitted: (_) => _startRoom(
                      profile.id,
                      practiceLanguage,
                      speakerLanguage,
                    ),
                    validator: _validateTitle,
                    buildCounter: _titleCounter,
                    decoration: InputDecoration(
                      labelText: context.l.roomTopicTitle,
                      hintText: context.l.roomTopicHint,
                    ),
                  ),
                  const SizedBox(height: Space.md),
                  Text(
                    context.l.languageExchange,
                    style: context.text.titleSmall,
                  ),
                  const SizedBox(height: Space.xs),
                  LanguageExchangeChoices(
                    practiceLanguage: practiceLanguage,
                    speakerLanguage: speakerLanguage,
                    onChoosePractice: isBusy
                        ? null
                        : () => _openLanguagePicker(
                            profile,
                            practiceLanguage,
                            context.l.practiceLanguageRole,
                            _setPracticeLanguage,
                          ),
                    onChooseSpeaker: isBusy
                        ? null
                        : () => _openLanguagePicker(
                            profile,
                            speakerLanguage,
                            context.l.speakerLanguageRole,
                            _setSpeakerLanguage,
                          ),
                    onSwap: isBusy
                        ? null
                        : () =>
                              _swapLanguages(practiceLanguage, speakerLanguage),
                  ),
                  if (suggestion != null) ...[
                    const SizedBox(height: Space.md),
                    ConversationStarterSuggestion(
                      title: context.l.needTopic,
                      conversationTitle: suggestion.topic,
                      isCurrentRoomTitle:
                          _title.text.trim() == suggestion.topic,
                      selectedLabel: context.l.conversationStarterUsedAsTitle,
                      useAsTitleLabel: context.l.useAsRoomTitle,
                      showAnotherLabel: context.l.showAnotherTopic,
                      onUseAsTitle: isBusy
                          ? null
                          : () => _useSuggestion(suggestion.topic),
                      onShowAnother: isBusy
                          ? null
                          : () => setState(() => _topicRotation++),
                    ),
                  ],
                  const SizedBox(height: Space.md),
                  _roomSettings(context, enabled: !isBusy),
                  if (_submissionError != null) ...[
                    const SizedBox(height: Space.sm),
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
                      widget.allowRoomSwitch
                          ? context.l.createRoomSwitchDetails
                          : context.l.alreadyInRoom,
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
        _footer(
          context,
          profile.id,
          practiceLanguage,
          speakerLanguage,
          voice,
          roomId,
          isBusy,
        ),
      ],
    );
  }

  Widget _roomSettings(BuildContext context, {required bool enabled}) {
    final topic = _topic.text.trim().isEmpty
        ? _defaultRoomTopic
        : _topic.text.trim();
    final summaryTopic = topic.runes.length > 26
        ? '${String.fromCharCodes(topic.runes.take(25))}…'
        : topic;
    final summary = context.l.roomCreationSettingsSummary(
      summaryTopic,
      _maxStageSeats,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          button: true,
          expanded: _settingsExpanded,
          label: '${context.l.roomSettings}, $summary',
          onTap: enabled
              ? () => setState(() => _settingsExpanded = !_settingsExpanded)
              : null,
          child: ExcludeSemantics(
            child: Material(
              color: context.colors.surfaceContainerHigh,
              shape: SadaShapes.large,
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                key: const ValueKey('create-room-settings-toggle'),
                onTap: enabled
                    ? () =>
                          setState(() => _settingsExpanded = !_settingsExpanded)
                    : null,
                child: Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(
                    Space.md,
                    Space.sm,
                    Space.sm,
                    Space.sm,
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.tune),
                      const SizedBox(width: Space.sm),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              context.l.roomSettings,
                              style: context.text.titleSmall,
                            ),
                            const SizedBox(height: Space.xs),
                            Text(
                              summary,
                              style: context.text.bodySmall?.copyWith(
                                color: context.colors.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        _settingsExpanded
                            ? Icons.expand_less
                            : Icons.expand_more,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        if (_settingsExpanded) ...[
          const SizedBox(height: Space.sm),
          TextFormField(
            key: const ValueKey('create-room-topic'),
            controller: _topic,
            enabled: enabled,
            maxLength: _maximumTopicLength,
            maxLines: 2,
            minLines: 1,
            textCapitalization: TextCapitalization.sentences,
            onChanged: (_) => setState(() {}),
            buildCounter: _topicCounter,
            decoration: InputDecoration(
              labelText: context.l.createRoomTopic,
              hintText: _defaultRoomTopic,
            ),
          ),
          const SizedBox(height: Space.xs),
          DropdownButtonFormField<int>(
            key: const ValueKey('create-room-stage-seats'),
            initialValue: _maxStageSeats,
            decoration: InputDecoration(labelText: context.l.stageSeats),
            items: [
              for (
                var seats = _minimumStageSeats;
                seats <= _maximumStageSeats;
                seats++
              )
                DropdownMenuItem(value: seats, child: Text('$seats')),
            ],
            onChanged: !enabled
                ? null
                : (value) {
                    if (value != null) setState(() => _maxStageSeats = value);
                  },
          ),
        ],
      ],
    );
  }

  Widget _header(BuildContext context) => Padding(
    padding: const EdgeInsetsDirectional.fromSTEB(
      Space.lg,
      Space.xs,
      Space.sm,
      0,
    ),
    child: Row(
      children: [
        Expanded(
          child: Text(context.l.startARoom, style: context.text.titleLarge),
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
    String myId,
    String practiceLanguage,
    String speakerLanguage,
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
        child: roomId != null && !widget.allowRoomSwitch
            ? FilledButton.tonal(
                onPressed: () => Navigator.pop(context, roomId),
                child: Text(context.l.returnRoom),
              )
            : FilledButton.icon(
                onPressed: isBusy
                    ? null
                    : () => _startRoom(myId, practiceLanguage, speakerLanguage),
                icon: const Icon(Icons.mic_none),
                label: isBusy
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
                    : Text(
                        roomId == null
                            ? context.l.startRoomAction
                            : context.l.createRoomSwitchAction,
                      ),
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

  Widget? _titleCounter(
    BuildContext context, {
    required int currentLength,
    required bool isFocused,
    required int? maxLength,
  }) => currentLength < _maximumTitleLength - 16
      ? const SizedBox.shrink()
      : Align(
          alignment: AlignmentDirectional.centerEnd,
          child: Text(
            context.l.roomTitleCount(currentLength, _maximumTitleLength),
            style: context.text.labelSmall,
          ),
        );

  Widget? _topicCounter(
    BuildContext context, {
    required int currentLength,
    required bool isFocused,
    required int? maxLength,
  }) => currentLength < _maximumTopicLength - 20
      ? const SizedBox.shrink()
      : Align(
          alignment: AlignmentDirectional.centerEnd,
          child: Text(
            context.l.roomTitleCount(currentLength, _maximumTopicLength),
            style: context.text.labelSmall,
          ),
        );

  String? _validateTitle(String? value) {
    final title = value?.trim() ?? '';
    if (title.isEmpty) return context.l.startRoomTitleRequired;
    return null;
  }

  String _practiceLanguageFor(MemberProfile profile) {
    final selected =
        _practiceLanguage ?? _supportedCode(widget.initialLanguage);
    if (selected != null) return selected;
    final learning = profile.learning
        .map(_supportedCode)
        .whereType<String>()
        .firstOrNull;
    if (learning != null) return learning;
    final speaker = _supportedCode(profile.nativeLanguage) ?? 'en';
    return speaker == 'es' ? 'en' : 'es';
  }

  String _speakerLanguageFor(MemberProfile profile) =>
      _speakerLanguage ??
      _supportedCode(widget.initialNativeLanguage) ??
      _supportedCode(profile.nativeLanguage) ??
      'en';

  String? _supportedCode(String? code) {
    if (code == null) return null;
    final normalized = baseLanguageCode(code);
    return languageByCode.containsKey(normalized) ? normalized : null;
  }

  DailyConversationPrompt? _suggestionFor(
    MemberProfile profile,
    String practiceLanguage,
  ) {
    final suggestions = DailyConversationPrompt.suggestionsForLanguage(
      practiceLanguage,
      interests: profile.details.interests,
      learningObjectives: profile.details.learningObjectives,
      rotation: _topicRotation,
      count: 1,
    );
    if (suggestions.isEmpty ||
        suggestions.first.topicLanguage != baseLanguageCode(practiceLanguage)) {
      return null;
    }
    return suggestions.first;
  }

  Future<void> _openLanguagePicker(
    MemberProfile profile,
    String selectedLanguage,
    String title,
    ValueChanged<String> onSelected,
  ) async {
    FocusScope.of(context).unfocus();
    await showLanguagePicker(
      context,
      title: title,
      selectedLanguage: selectedLanguage,
      preferredLanguages: [
        ...profile.learning,
        profile.nativeLanguage,
        ...profile.nativeLanguages,
      ],
      onSelected: (value) {
        if (value != null && mounted) {
          setState(() {
            onSelected(value);
            _submissionError = null;
          });
        }
      },
    );
  }

  void _setPracticeLanguage(String code) => _practiceLanguage = code;

  void _setSpeakerLanguage(String code) => _speakerLanguage = code;

  void _swapLanguages(String practiceLanguage, String speakerLanguage) {
    setState(() {
      _practiceLanguage = speakerLanguage;
      _speakerLanguage = practiceLanguage;
      _submissionError = null;
    });
  }

  void _useSuggestion(String topic) {
    _title.value = TextEditingValue(
      text: topic,
      selection: TextSelection.collapsed(offset: topic.length),
    );
    setState(() => _submissionError = null);
  }

  Future<void> _startRoom(
    String myId,
    String practiceLanguage,
    String speakerLanguage,
  ) async {
    if (_submitting || !(_formKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    final voice = ref.read(liveVoiceProvider);
    final activeRoomId = voice.roomId;
    if (activeRoomId != null && !widget.allowRoomSwitch) {
      setState(() => _submissionError = context.l.alreadyInRoom);
      return;
    }
    if (voice.busy) return;
    setState(() {
      _submitting = true;
      _submissionError = null;
    });
    try {
      if (activeRoomId != null) {
        final agreed = await confirmAction(
          context,
          context.l.leaveConfirm,
          description: context.l.createRoomSwitchDetails,
          isDestructive: true,
          action: context.l.createRoomSwitchAction,
        );
        if (!agreed || !mounted || voice.roomId != activeRoomId) return;
        final left = await leaveLiveRoom(context, voice, myId);
        if (!mounted || !left) return;
      }
      final id = await voice.create(
        title: _title.text.trim(),
        topic: _topic.text.trim().isEmpty
            ? _defaultRoomTopic
            : _topic.text.trim(),
        targetLanguage: practiceLanguage,
        nativeLanguage: speakerLanguage,
        maxStageSeats: _maxStageSeats,
      );
      if (mounted && id != null) Navigator.pop(context, id);
      if (mounted && id == null && voice.roomId == null) {
        setState(() => _submissionError = context.l.roomStartFailed);
      }
    } catch (_) {
      if (mounted) setState(() => _submissionError = context.l.roomStartFailed);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  bool _validSeatCount(int? value) =>
      value != null &&
      value >= _minimumStageSeats &&
      value <= _maximumStageSeats;
}
