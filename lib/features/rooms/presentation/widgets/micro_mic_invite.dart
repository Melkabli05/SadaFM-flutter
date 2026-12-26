import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart'
    show CupertinoActionSheet, CupertinoActionSheetAction;
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/design_system/loading_indicator.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/live_voice_provider.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_context_header.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_cupertino_dock_button.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_session_sheet.dart';

class MicroMicInvitePrompt extends StatefulWidget {
  const MicroMicInvitePrompt({
    required this.voice,
    this.compact = false,
    super.key,
  });

  final LiveVoice voice;
  final bool compact;

  @override
  State<MicroMicInvitePrompt> createState() => _MicroMicInvitePromptState();
}

class _MicroMicInvitePromptState extends State<MicroMicInvitePrompt> {
  MicroMicInvite? _invite;
  String? _roomId;
  Timer? _noticeTimer;
  bool _expired = false;
  Object? _availability;

  Object _visibleState(LiveVoice voice) => (
    voice.connected,
    voice.fresh,
    voice.busy,
    voice.joined?.role,
    voice.joined?.hasSeat,
    _inviterName(voice, voice.microMicInvite?.inviterId),
  );

  @override
  void initState() {
    super.initState();
    _attach();
  }

  void _attach() {
    _invite = widget.voice.microMicInvite;
    _roomId = widget.voice.roomId;
    _availability = _visibleState(widget.voice);
    widget.voice.addListener(_onVoiceChanged);
  }

  @override
  void didUpdateWidget(covariant MicroMicInvitePrompt oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.voice != widget.voice) {
      oldWidget.voice.removeListener(_onVoiceChanged);
      _noticeTimer?.cancel();
      _expired = false;
      _attach();
    }
  }

  void _onVoiceChanged() {
    final voice = widget.voice;
    final next = voice.microMicInvite;
    final sameRoom = voice.roomId == _roomId;
    final availability = _visibleState(voice);
    if (sameRoom && next == _invite && availability == _availability) return;
    _availability = availability;
    final expired =
        sameRoom &&
        next == null &&
        _invite != null &&
        !_invite!.expiresAt.isAfter(DateTime.now()) &&
        voice.joined?.role == 'LISTENER';
    final clearNotice =
        next != null || !sameRoom || voice.joined?.role != 'LISTENER';
    if (clearNotice || expired) _noticeTimer?.cancel();
    setState(() {
      _invite = next;
      _roomId = voice.roomId;
      if (expired) {
        _expired = true;
      } else if (clearNotice) {
        _expired = false;
      }
    });
    if (expired) {
      _noticeTimer = Timer(const Duration(seconds: 5), () {
        if (mounted) setState(() => _expired = false);
      });
    }
  }

  @override
  void dispose() {
    widget.voice.removeListener(_onVoiceChanged);
    _noticeTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final invite = _invite;
    if (invite != null) {
      return _InviteCard(
        key: ValueKey(invite.id),
        voice: widget.voice,
        invite: invite,
        compact: widget.compact,
      );
    }
    if (_expired) {
      return Semantics(
        liveRegion: true,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: Space.xs),
          child: Text(
            context.l.microMicInvitationExpired,
            style: context.text.bodySmall,
          ),
        ),
      );
    }
    return const SizedBox.shrink();
  }
}

class _InviteCard extends StatefulWidget {
  const _InviteCard({
    required this.voice,
    required this.invite,
    required this.compact,
    super.key,
  });

  final LiveVoice voice;
  final MicroMicInvite invite;
  final bool compact;

  @override
  State<_InviteCard> createState() => _InviteCardState();
}

class _InviteCardState extends State<_InviteCard> {
  Timer? _countdown;
  bool? _responding;

  Future<void> _respond(bool accept) async {
    if (_responding != null ||
        !widget.voice.canRespondToMicroMicInvite(
          accept,
          expectedInviteId: widget.invite.id,
        )) {
      return;
    }
    setState(() => _responding = accept);
    try {
      await widget.voice.respondToMicroMicInvite(
        accept,
        expectedInviteId: widget.invite.id,
      );
    } finally {
      if (mounted) setState(() => _responding = null);
    }
  }

  Future<void> _openDetails() async {
    final voice = widget.voice;
    final id = voice.roomId;
    final inviteId = widget.invite.id;
    final cupertino = usesCupertinoRoomControls(context);
    final answer = await showRoomSessionSheet<bool>(
      context: context,
      voice: voice,
      cupertinoBarrierLabel: cupertino ? context.l.close : null,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) =>
          _LiveMicroMicDetails(voice: voice, inviteId: inviteId),
    );
    if (!mounted ||
        answer == null ||
        voice.roomId != id ||
        voice.joined?.role != 'LISTENER' ||
        voice.microMicInvite?.id != inviteId) {
      return;
    }
    await _respond(answer);
  }

  int get _seconds => widget.invite.secondsRemaining(DateTime.now());

  void _startCountdown() {
    _countdown?.cancel();
    if (_seconds == 0) return;
    _countdown = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_seconds == 0) timer.cancel();
      if (mounted) setState(() {});
    });
  }

  @override
  void initState() {
    super.initState();
    _startCountdown();
  }

  @override
  void didUpdateWidget(covariant _InviteCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.invite.expiresAt != widget.invite.expiresAt) {
      _startCountdown();
    }
  }

  @override
  void dispose() {
    _countdown?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final voice = widget.voice;
    final invite = widget.invite;
    final canRespond = _responding == null && _seconds > 0;
    return MicroMicInvitationCard(
      seconds: _seconds,
      inviter: _inviterName(voice, invite.inviterId),
      note: invite.note,
      availabilityMessage: _seconds > 0
          ? _availabilityMessage(context, voice)
          : null,
      compact: widget.compact,
      joining: _responding == true,
      passing: _responding == false,
      onDetails: canRespond && voice.joined?.role == 'LISTENER'
          ? _openDetails
          : null,
      onAccept:
          canRespond &&
              voice.canRespondToMicroMicInvite(
                true,
                expectedInviteId: invite.id,
              )
          ? () => _respond(true)
          : null,
      onPass:
          canRespond &&
              voice.canRespondToMicroMicInvite(
                false,
                expectedInviteId: invite.id,
              )
          ? () => _respond(false)
          : null,
    );
  }
}

String? _inviterName(LiveVoice voice, String? id) {
  if (id == null) return null;
  final room = voice.joined;
  return room?.speakers
          .where((speaker) => speaker.id == id)
          .firstOrNull
          ?.name ??
      (room?.hostId == id ? room?.room.host : null);
}

String? _availabilityMessage(BuildContext context, LiveVoice voice) {
  if (!voice.connected || !voice.fresh) return context.l.reconnecting;
  if (voice.joined?.hasSeat == false) return context.l.stageAtCapacity;
  return null;
}

/// The details route has its own visible clock; it never relies on unrelated
/// LiveVoice events or keeps accepting an invitation after expiry/replacement.
class _LiveMicroMicDetails extends StatefulWidget {
  const _LiveMicroMicDetails({required this.voice, required this.inviteId});
  final LiveVoice voice;
  final String inviteId;

  @override
  State<_LiveMicroMicDetails> createState() => _LiveMicroMicDetailsState();
}

class _LiveMicroMicDetailsState extends State<_LiveMicroMicDetails> {
  Timer? _countdown;

  @override
  void initState() {
    super.initState();
    _countdown = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _countdown?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.voice,
    builder: (context, _) {
      final voice = widget.voice;
      final invite = voice.microMicInvite;
      final current =
          invite?.id == widget.inviteId && voice.joined?.role == 'LISTENER';
      final seconds = current ? invite!.secondsRemaining(DateTime.now()) : null;
      if ((seconds ?? 0) <= 0) _countdown?.cancel();
      return microMicInviteDetails(
        context,
        seconds: seconds,
        inviter: current ? _inviterName(voice, invite!.inviterId) : null,
        note: current ? invite!.note : null,
        availabilityMessage: (seconds ?? 0) > 0
            ? _availabilityMessage(context, voice)
            : null,
        canAccept: voice.canRespondToMicroMicInvite(
          true,
          expectedInviteId: widget.inviteId,
        ),
        canPass: voice.canRespondToMicroMicInvite(
          false,
          expectedInviteId: widget.inviteId,
        ),
      );
    },
  );
}

/// Keeps the tapped details identical to the inline invitation's actions.
Widget microMicInviteDetails(
  BuildContext context, {
  required int? seconds,
  required bool canAccept,
  required bool canPass,
  String? inviter,
  String? note,
  String? availabilityMessage,
}) {
  final l = context.l;
  final current = seconds != null && seconds > 0;
  final title = current ? l.microMicInviteTitle : l.microMicInvitationExpired;
  final description = [
    if (current)
      [
        if (inviter != null) l.microMicInviteFrom(inviter),
        l.microMicInviteExpiresIn(seconds),
      ].join(' · '),
    if (current) l.roomStageInviteMuted,
    if (current && note != null) note,
    if (current && availabilityMessage != null) availabilityMessage,
  ].join('\n');
  if (usesCupertinoRoomControls(context)) {
    return roomCupertinoSheetTheme(
      context,
      heading: title,
      child: CupertinoActionSheet(
        title: Semantics(liveRegion: !current, child: Text(title)),
        message: description.isEmpty ? null : Text(description),
        actions: [
          if (current && canAccept)
            CupertinoActionSheetAction(
              isDefaultAction: true,
              onPressed: () => Navigator.pop(context, true),
              child: Text(l.acceptMicroMicInvite),
            ),
          if (current && canPass)
            CupertinoActionSheetAction(
              onPressed: () => Navigator.pop(context, false),
              child: Text(l.passMicroMicInvite),
            ),
        ],
        cancelButton: CupertinoActionSheetAction(
          onPressed: () => Navigator.pop(context),
          child: Text(l.close),
        ),
      ),
    );
  }
  return SafeArea(
    top: false,
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(Space.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        spacing: Space.sm,
        children: [
          if (current)
            MicroMicInvitationCard(
              seconds: seconds,
              inviter: inviter,
              note: note,
              availabilityMessage: availabilityMessage,
              onAccept: canAccept ? () => Navigator.pop(context, true) : null,
              onPass: canPass ? () => Navigator.pop(context, false) : null,
            )
          else
            Semantics(liveRegion: true, child: Text(title)),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(l.close),
            ),
          ),
        ],
      ),
    ),
  );
}

/// Shared visuals; the live prompt and preview supply their own authority.
class MicroMicInvitationCard extends StatelessWidget {
  const MicroMicInvitationCard({
    required this.seconds,
    required this.onAccept,
    required this.onPass,
    this.inviter,
    this.note,
    this.onDetails,
    this.joining = false,
    this.passing = false,
    this.availabilityMessage,
    this.compact = false,
    super.key,
  });

  final int seconds;
  final String? inviter, note, availabilityMessage;
  final bool joining, passing, compact;
  final VoidCallback? onAccept, onPass, onDetails;

  @override
  Widget build(BuildContext context) {
    final tone = SadaAccent.coral.colors(context.colors);
    final l = context.l;
    if (seconds <= 0) {
      return Semantics(
        liveRegion: true,
        child: Text(
          l.microMicInvitationExpired,
          key: const ValueKey('room-micro-mic-invite-expired'),
          style: context.text.bodySmall,
        ),
      );
    }
    final countdown = l.microMicInviteExpiresIn(seconds);
    final mutedNotice = l.roomStageInviteMuted;
    if (compact) {
      final details = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Semantics(
            liveRegion: true,
            header: true,
            label: [
              l.microMicInviteTitle,
              if (inviter case final name?) l.microMicInviteFrom(name),
              mutedNotice,
            ].join('. '),
            child: ExcludeSemantics(
              child: Text(
                l.microMicInviteTitle,
                style: context.text.labelMedium?.copyWith(
                  color: tone.onContainer,
                ),
              ),
            ),
          ),
          Text(
            countdown,
            key: const ValueKey('room-micro-mic-invite-countdown'),
            style: context.text.bodySmall?.copyWith(color: tone.onContainer),
          ),
          if (availabilityMessage != null)
            Semantics(
              liveRegion: true,
              child: Text(
                availabilityMessage!,
                style: context.text.bodySmall?.copyWith(
                  color: tone.onContainer,
                ),
              ),
            ),
        ],
      );
      final buttonStyle = IconButton.styleFrom(
        minimumSize: const Size.square(48),
        fixedSize: const Size.square(48),
        visualDensity: VisualDensity.standard,
        animationDuration: SadaMotion.duration(context, SadaMotion.fast),
      );
      final actions = [
        if (onDetails != null)
          IconButton(
            key: const ValueKey('room-micro-mic-invite-details'),
            tooltip: l.microMicInviteDetails,
            onPressed: onDetails,
            icon: const Icon(Icons.info_outline),
            style: buttonStyle,
          ),
        IconButton(
          key: const ValueKey('room-micro-mic-pass'),
          tooltip: l.microMicPassAction,
          onPressed: onPass,
          icon: passing
              ? const SadaLoadingIndicator(strokeWidth: 2)
              : const Icon(Icons.close),
          style: buttonStyle,
        ),
        IconButton.filled(
          key: const ValueKey('room-micro-mic-accept'),
          tooltip: joining ? l.joining : l.microMicAcceptAction,
          onPressed: onAccept,
          icon: joining
              ? const SadaLoadingIndicator(strokeWidth: 2)
              : const Icon(Icons.mic_none_outlined),
          style: buttonStyle,
        ),
      ];
      return Material(
        color: tone.container,
        shape: SadaShapes.large,
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(
            Space.sm,
            Space.xs,
            Space.xxs,
            Space.xs,
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              // Reflow only when the controls would crowd localized text.
              // Keep the normal keyboard-open layout on one compact row.
              final textWidth =
                  112 * MediaQuery.textScalerOf(context).scale(12) / 12;
              if (constraints.maxWidth < textWidth + actions.length * 48) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    details,
                    Wrap(alignment: WrapAlignment.end, children: actions),
                  ],
                );
              }
              return Row(
                children: [
                  Expanded(child: details),
                  ...actions,
                ],
              );
            },
          ),
        ),
      );
    }
    return Card.filled(
      margin: EdgeInsets.zero,
      color: tone.container,
      shape: SadaShapes.surface,
      child: Padding(
        padding: const EdgeInsets.all(Space.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              liveRegion: true,
              header: true,
              child: Text(
                context.l.microMicInviteTitle,
                style: context.text.titleSmall?.copyWith(
                  color: tone.onContainer,
                ),
              ),
            ),
            Text(
              [
                if (inviter case final name?)
                  context.l.microMicInviteFrom(name),
                countdown,
              ].join(' · '),
              style: context.text.labelMedium?.copyWith(
                color: tone.onContainer,
              ),
            ),
            Text(
              mutedNotice,
              style: context.text.bodySmall?.copyWith(color: tone.onContainer),
            ),
            if (availabilityMessage != null)
              Semantics(
                liveRegion: true,
                child: Text(
                  availabilityMessage!,
                  style: context.text.bodySmall?.copyWith(
                    color: tone.onContainer,
                  ),
                ),
              ),
            if (note case final text?) ...[
              const SizedBox(height: Space.xs),
              Text(
                text,
                maxLines: onDetails != null ? 2 : null,
                overflow: onDetails != null ? TextOverflow.ellipsis : null,
                style: context.text.bodySmall?.copyWith(
                  color: tone.onContainer,
                ),
              ),
            ],
            const SizedBox(height: Space.xs),
            Wrap(
              alignment: WrapAlignment.end,
              spacing: 8,
              runSpacing: 8,
              children: [
                if (onDetails != null)
                  IconButton(
                    key: const ValueKey('room-micro-mic-invite-details'),
                    tooltip: context.l.microMicInviteDetails,
                    onPressed: onDetails,
                    icon: const Icon(Icons.info_outline),
                    style: IconButton.styleFrom(
                      minimumSize: const Size.square(48),
                    ),
                  ),
                TextButton(
                  style: TextButton.styleFrom(
                    minimumSize: const Size(48, 48),
                    visualDensity: VisualDensity.standard,
                  ),
                  onPressed: onPass,
                  child: passing
                      ? const SadaLoadingIndicator(strokeWidth: 2)
                      : Text(context.l.passMicroMicInvite),
                ),
                FilledButton(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(48, 48),
                    sizeVariant: ButtonSizeVariant.small,
                    shapeVariant: ButtonShapeVariant.round,
                    animationDuration: SadaMotion.duration(
                      context,
                      SadaMotion.fast,
                    ),
                  ),
                  onPressed: onAccept,
                  child: Text(
                    joining
                        ? context.l.joining
                        : context.l.acceptMicroMicInvite,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
