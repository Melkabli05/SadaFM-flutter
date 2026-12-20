import 'dart:math' as math;

import 'package:flutter/services.dart';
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
const _roomTopicOptions = [
  'Just chatting',
  'Daily life',
  'Travel & culture',
  'Food & cooking',
  'Movies & books',
  'Music & hobbies',
  'Pronunciation',
  'Grammar & vocabulary',
  'Work & study',
  'News & ideas',
];
(IconData, SadaAccent) _topicStyle(String topic) => switch (topic) {
  'Just chatting' => (Icons.chat_bubble_outline, SadaAccent.ocean),
  'Daily life' => (Icons.wb_sunny_outlined, SadaAccent.amber),
  'Travel & culture' => (Icons.flight_takeoff_outlined, SadaAccent.dailyBlue),
  'Food & cooking' => (Icons.restaurant_outlined, SadaAccent.coral),
  'Movies & books' => (Icons.menu_book_outlined, SadaAccent.lavender),
  'Music & hobbies' => (Icons.music_note_outlined, SadaAccent.rose),
  'Pronunciation' => (Icons.record_voice_over_outlined, SadaAccent.positive),
  'Grammar & vocabulary' => (Icons.translate_outlined, SadaAccent.periwinkle),
  'Work & study' => (Icons.school_outlined, SadaAccent.ocean),
  'News & ideas' => (Icons.lightbulb_outline, SadaAccent.amber),
  _ => (Icons.forum_outlined, SadaAccent.ocean),
};
const _defaultStageSeats = 8;
const _minimumStageSeats = 2;
const _maximumStageSeats = 12;

typedef PreviewRoomCreation = ({
  MemberProfile profile,
  String? activeRoomId,
  String? activeTitle,
  String? Function({
    required String title,
    required String topic,
    required String practiceLanguage,
    required String speakerLanguage,
    required int maxStageSeats,
  })
  open,
});

Future<String?> showCreateRoomSheet(
  BuildContext context, {
  String? initialTitle,
  String? initialLanguage,
  String? initialNativeLanguage,
  String? initialTopic,
  int? initialMaxStageSeats,
  bool allowRoomSwitch = false,
  PreviewRoomCreation? preview,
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
      preview: preview,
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
    this.preview,
    super.key,
  });

  final String? initialTitle;
  final String? initialLanguage;
  final String? initialNativeLanguage;
  final String? initialTopic;
  final int? initialMaxStageSeats;
  final bool allowRoomSwitch;
  final PreviewRoomCreation? preview;

  @override
  ConsumerState<CreateRoomSheet> createState() => _CreateRoomSheetState();
}

class _CreateRoomSheetState extends ConsumerState<CreateRoomSheet> {
  static const _maximumTitleLength = 80;

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title;
  late String _selectedTopic;
  bool _submitting = false;
  bool _settingsExpanded = false;
  bool _suggestionsExpanded = false;
  int _topicRotation = 0;
  int _swapRevision = 0;
  int _maxStageSeats = _defaultStageSeats;
  String? _practiceLanguage;
  String? _speakerLanguage;
  String? _submissionError;

  @override
  void initState() {
    super.initState();
    _title = TextEditingController(text: widget.initialTitle ?? '');
    final initial = widget.initialTopic?.trim();
    _selectedTopic = (initial != null && initial.isNotEmpty)
        ? initial
        : _defaultRoomTopic;
    _maxStageSeats = _validSeatCount(widget.initialMaxStageSeats)
        ? widget.initialMaxStageSeats!
        : _defaultStageSeats;
  }

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.preview case final preview?) {
      return _frame(context, _buildForm(context, preview.profile, null));
    }
    final profile = ref.watch(memberProfileProvider);
    final voice = ref.watch(liveVoiceProvider);
    return ListenableBuilder(
      listenable: voice,
      builder: (context, _) => _frame(
        context,
        profile.when(
          data: (value) => value == null
              ? _profileUnavailable(context)
              : _buildForm(context, value, voice),
          error: (error, _) => _profileError(context, error),
          loading: () => _loading(context),
        ),
      ),
    );
  }

  Widget _frame(BuildContext context, Widget child) => AnimatedPadding(
    duration: SadaMotion.duration(context, SadaMotion.fast),
    curve: SadaMotion.spatialCurve,
    padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
    child: LayoutBuilder(
      builder: (context, constraints) => ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: math.max(
            0.0,
            constraints.hasBoundedHeight
                ? constraints.maxHeight
                : MediaQuery.sizeOf(context).height * .92,
          ),
        ),
        child: child,
      ),
    ),
  );

  Widget _buildForm(
    BuildContext context,
    MemberProfile profile,
    LiveVoice? voice,
  ) {
    final practiceLanguage = _practiceLanguageFor(profile);
    final speakerLanguage = _speakerLanguageFor(profile);
    final suggestion = _suggestionFor(profile, practiceLanguage);
    final roomId = voice?.roomId ?? widget.preview?.activeRoomId;
    final isBusy = _submitting || (voice?.busy ?? false);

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
              voice?.joined?.room.title ??
                  widget.preview?.activeTitle ??
                  context.l.returnRoom,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: voice == null
                ? null
                : Text(
                    voice.micOn
                        ? context.l.micOn
                        : voice.reconnecting
                        ? context.l.reconnecting
                        : context.l.micOff,
                  ),
            trailing: voice != null && voice.micOn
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
                    decoration:
                        _roomInputDecoration(
                          context,
                          shape: SadaShapes.medium,
                          label: context.l.roomTopicTitle,
                          hint: context.l.roomTopicHint,
                        ).copyWith(
                          suffixIcon: suggestion == null
                              ? null
                              : IconButton(
                                  tooltip: context.l.needTopic,
                                  isSelected: _suggestionsExpanded,
                                  selectedIcon: const Icon(Icons.lightbulb),
                                  icon: const Icon(Icons.lightbulb_outline),
                                  onPressed: isBusy
                                      ? null
                                      : () => setState(
                                          () => _suggestionsExpanded =
                                              !_suggestionsExpanded,
                                        ),
                                ),
                        ),
                  ),
                  if (suggestion != null && _suggestionsExpanded) ...[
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
                  LanguageExchangeChoices(
                    practiceLanguage: practiceLanguage,
                    speakerLanguage: speakerLanguage,
                    swapRevision: _swapRevision,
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
    final topic = _selectedTopic;
    final topicOptions = _roomTopicOptions.contains(topic)
        ? _roomTopicOptions
        : [topic, ..._roomTopicOptions];
    final summaryTopic = topic.runes.length > 26
        ? '${String.fromCharCodes(topic.runes.take(25))}…'
        : topic;
    final summary = context.l.roomCreationSettingsSummary(
      summaryTopic,
      _maxStageSeats,
    );
    final colors = context.colors;
    return Material(
      color: colors.surfaceContainer,
      shape: SadaShapes.surface,
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            button: true,
            enabled: enabled,
            expanded: _settingsExpanded,
            label: _settingsExpanded
                ? context.l.roomSettings
                : '${context.l.roomSettings}, $summary',
            onTap: enabled ? _toggleRoomSettings : null,
            child: ExcludeSemantics(
              child: InkWell(
                key: const ValueKey('create-room-settings-toggle'),
                onTap: enabled ? _toggleRoomSettings : null,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: Space.xxxxl),
                  child: Padding(
                    padding: const EdgeInsets.all(Space.md),
                    child: Row(
                      children: [
                        Icon(Icons.tune, color: colors.primary),
                        const SizedBox(width: Space.sm),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                context.l.roomSettings,
                                style: context.text.titleSmall,
                              ),
                              if (!_settingsExpanded) ...[
                                const SizedBox(height: Space.xs),
                                Text(
                                  summary,
                                  style: context.text.bodySmall?.copyWith(
                                    color: colors.onSurfaceVariant,
                                  ),
                                ),
                              ],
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
          AnimatedSize(
            alignment: Alignment.topCenter,
            duration: SadaMotion.duration(context, SadaMotion.emphasized),
            curve: SadaMotion.spatialCurve,
            child: _settingsExpanded
                ? Padding(
                    padding: const EdgeInsets.fromLTRB(
                      Space.md,
                      0,
                      Space.md,
                      Space.md,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Divider(height: 1, color: colors.outlineVariant),
                        const SizedBox(height: Space.md),
                        ExcludeSemantics(
                          child: Text(
                            context.l.createRoomTopic,
                            style: context.text.titleSmall?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ),
                        const SizedBox(height: Space.sm),
                        Semantics(
                          label: context.l.createRoomTopic,
                          child: Wrap(
                            key: const ValueKey('create-room-topic'),
                            spacing: Space.xs,
                            runSpacing: Space.xs,
                            children: [
                              for (final option in topicOptions)
                                _ExpressiveTopicChip(
                                  key: ValueKey('create-room-topic-$option'),
                                  label: option,
                                  selected: option == _selectedTopic,
                                  enabled: enabled,
                                  onTap: () {
                                    HapticFeedback.selectionClick();
                                    setState(() => _selectedTopic = option);
                                  },
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(height: Space.md),
                        _stageSeats(context, enabled: enabled),
                      ],
                    ),
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }

  InputDecoration _roomInputDecoration(
    BuildContext context, {
    required RoundedRectangleBorder shape,
    required String hint,
    String? label,
  }) {
    final radius = shape.borderRadius.resolve(Directionality.of(context));
    OutlineInputBorder border(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide(color: color, width: width),
        );
    final colors = context.colors;
    return InputDecoration(
      filled: false,
      labelText: label,
      hintText: hint,
      enabledBorder: border(colors.outline),
      disabledBorder: border(colors.outlineVariant),
      focusedBorder: border(colors.primary, 2),
      errorBorder: border(colors.error),
      focusedErrorBorder: border(colors.error, 2),
    );
  }

  void _toggleRoomSettings() =>
      setState(() => _settingsExpanded = !_settingsExpanded);

  void _setStageSeats(int seats) {
    if (_submitting || !_validSeatCount(seats)) return;
    setState(() => _maxStageSeats = seats);
  }

  Widget _stageSeats(BuildContext context, {required bool enabled}) {
    final colors = context.colors;
    final count = _maxStageSeats;
    final buttonStyle = IconButton.styleFrom(
      backgroundColor: colors.primaryContainer,
      foregroundColor: colors.onPrimaryContainer,
      minimumSize: const Size.square(Space.xxxxl),
    );
    final stepper = Material(
      color: colors.surfaceContainerLowest,
      shape: SadaShapes.pill,
      child: Padding(
        padding: const EdgeInsets.all(Space.xs),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton.filledTonal(
              key: const ValueKey('create-room-seat-decrease'),
              tooltip: context.l.removeStageSeat,
              style: buttonStyle,
              onPressed: enabled && count > _minimumStageSeats
                  ? () => _setStageSeats(count - 1)
                  : null,
              icon: const Icon(Icons.remove),
            ),
            PopupMenuButton<int>(
              key: const ValueKey('create-room-stage-seats'),
              tooltip: context.l.chooseStageSeats(count),
              enabled: enabled,
              initialValue: count,
              onSelected: _setStageSeats,
              itemBuilder: (_) => [
                for (
                  var seats = _minimumStageSeats;
                  seats <= _maximumStageSeats;
                  seats++
                )
                  PopupMenuItem(value: seats, child: Text('$seats')),
              ],
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  minWidth: Space.xxxxl,
                  minHeight: Space.xxxxl,
                ),
                child: Align(
                  alignment: Alignment.center,
                  widthFactor: 1,
                  heightFactor: 1,
                  child: Text(
                    '$count',
                    style: context.text.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
            IconButton.filledTonal(
              key: const ValueKey('create-room-seat-increase'),
              tooltip: context.l.addStageSeat,
              style: buttonStyle,
              onPressed: enabled && count < _maximumStageSeats
                  ? () => _setStageSeats(count + 1)
                  : null,
              icon: const Icon(Icons.add),
            ),
          ],
        ),
      ),
    );
    final labels = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(context.l.roomStageSeats, style: context.text.titleSmall),
        Text(
          context.l.stageSeatsIncludingYou,
          style: context.text.bodySmall?.copyWith(
            color: colors.onSurfaceVariant,
          ),
        ),
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(
          builder: (context, constraints) =>
              constraints.maxWidth >= 248 &&
                  !SadaLayout.stacksForLargeText(context, at: 20)
              ? Row(
                  children: [
                    Expanded(child: labels),
                    const SizedBox(width: Space.sm),
                    stepper,
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    labels,
                    const SizedBox(height: Space.sm),
                    stepper,
                  ],
                ),
        ),
        const SizedBox(height: Space.sm),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: Space.xs,
          children: [
            for (final seats in const [4, 6, 8, 12])
              Semantics(
                selected: count == seats,
                child: TextButton(
                  key: ValueKey('create-room-seat-preset-$seats'),
                  style: TextButton.styleFrom(
                    minimumSize: const Size.square(Space.xxxxl),
                    padding: const EdgeInsets.symmetric(horizontal: Space.sm),
                    backgroundColor: count == seats
                        ? colors.primaryContainer
                        : null,
                    foregroundColor: count == seats
                        ? colors.onPrimaryContainer
                        : colors.onSurface,
                    shape: SadaShapes.pill,
                  ),
                  onPressed: enabled ? () => _setStageSeats(seats) : null,
                  child: Text(
                    '$seats',
                    semanticsLabel: context.l.stageSeatPreset(seats),
                  ),
                ),
              ),
          ],
        ),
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
          child: Text(context.l.startARoom, style: context.text.headlineSmall),
        ),
        IconButton.filledTonal(
          style: IconButton.styleFrom(
            backgroundColor: context.colors.surfaceContainer,
            foregroundColor: context.colors.onSurfaceVariant,
            minimumSize: const Size.square(Space.xxxxl),
          ),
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
    LiveVoice? voice,
    String? roomId,
    bool isBusy,
  ) {
    // A user decision may still be pending while the form is locked.
    final opening = (voice?.busy ?? false) || (_submitting && roomId == null);
    return Padding(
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
                  style: context.tonalActionStyle,
                  onPressed: () => Navigator.pop(context, roomId),
                  child: Text(context.l.returnRoom),
                )
              : FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: context.colors.inverseSurface,
                    foregroundColor: context.colors.onInverseSurface,
                    minimumSize: const Size(0, 56),
                    shape: SadaShapes.pill,
                  ),
                  onPressed: isBusy
                      ? null
                      : () =>
                            _startRoom(myId, practiceLanguage, speakerLanguage),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (opening)
                        SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: context.colors.onSurfaceVariant,
                          ),
                        )
                      else
                        const Icon(Icons.graphic_eq),
                      const SizedBox(width: Space.sm),
                      Flexible(
                        child: Text(
                          opening
                              ? context.l.startingRoom
                              : roomId == null
                              ? context.l.startRoomAction
                              : context.l.createRoomSwitchAction,
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ],
                  ),
                ),
        ),
      ),
    );
  }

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
      _swapRevision++;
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
    final preview = widget.preview;
    final voice = preview == null ? ref.read(liveVoiceProvider) : null;
    final activeRoomId = voice?.roomId ?? preview?.activeRoomId;
    if (activeRoomId != null && !widget.allowRoomSwitch) {
      setState(() => _submissionError = context.l.alreadyInRoom);
      return;
    }
    if (voice?.busy ?? false) return;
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
        if (!agreed || !mounted) return;
        if (voice != null) {
          if (voice.roomId != activeRoomId) return;
          final left = await leaveLiveRoom(context, voice, myId);
          if (!mounted || !left) return;
        }
      }
      final title = _title.text.trim();
      final topic = _selectedTopic;
      final id = preview != null
          ? preview.open(
              title: title,
              topic: topic,
              practiceLanguage: practiceLanguage,
              speakerLanguage: speakerLanguage,
              maxStageSeats: _maxStageSeats,
            )
          : await voice!.create(
              title: title,
              topic: topic,
              targetLanguage: practiceLanguage,
              nativeLanguage: speakerLanguage,
              maxStageSeats: _maxStageSeats,
            );
      if (mounted && id != null) Navigator.pop(context, id);
      if (mounted && id == null && voice?.roomId == null) {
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

class _ExpressiveTopicChip extends StatelessWidget {
  const _ExpressiveTopicChip({
    required this.label,
    required this.selected,
    required this.enabled,
    required this.onTap,
    super.key,
  });

  final String label;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final (icon, accent) = _topicStyle(label);
    final tone = accent.colors(colors);
    final reduceMotion = SadaMotion.shouldReduceMotion(context);
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(selected ? 999 : 14),
      side: BorderSide(
        color: selected
            ? tone.ink
            : colors.outlineVariant.withValues(alpha: 0.7),
        width: selected ? 1.5 : 1,
      ),
    );
    final duration = reduceMotion ? Duration.zero : SadaMotion.standard;
    final foreground = selected ? tone.onContainer : colors.onSurfaceVariant;
    final iconColor = selected ? tone.ink : tone.ink.withValues(alpha: 0.8);

    return Semantics(
      button: true,
      selected: selected,
      enabled: enabled,
      label: label,
      child: ExcludeSemantics(
        child: AnimatedScale(
          scale: selected && !reduceMotion ? 1.02 : 1.0,
          duration: duration,
          curve: SadaMotion.spatialCurve,
          child: AnimatedContainer(
            duration: duration,
            curve: SadaMotion.spatialCurve,
            decoration: ShapeDecoration(
              color: selected ? tone.container : colors.surfaceContainerLowest,
              shape: shape,
            ),
            child: Material(
              color: Colors.transparent,
              shape: shape,
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                customBorder: shape,
                onTap: enabled ? onTap : null,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: Space.xxxxl),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: Space.md,
                      vertical: Space.sm,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      spacing: Space.xs + 2,
                      children: [
                        Icon(
                          selected ? Icons.check_rounded : icon,
                          size: 18,
                          color: iconColor,
                        ),
                        Flexible(
                          child: Text(
                            label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: context.text.labelLarge?.copyWith(
                              color: foreground,
                              fontWeight: selected
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
