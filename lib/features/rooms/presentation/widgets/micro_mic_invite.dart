import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart'
    show CupertinoActionSheet, CupertinoActionSheetAction;
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/live_voice_provider.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_context_header.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_cupertino_dock_button.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_session_sheet.dart';

class MicroMicInvitePrompt extends StatefulWidget {
  const MicroMicInvitePrompt({required this.voice, super.key});

  final LiveVoice voice;

  @override
  State<MicroMicInvitePrompt> createState() => _MicroMicInvitePromptState();
}

class _MicroMicInvitePromptState extends State<MicroMicInvitePrompt> {
  MicroMicInvite? _invite;
  String? _roomId;
  Timer? _noticeTimer;
  bool _expired = false;

  @override
  void initState() {
    super.initState();
    _attach();
  }

  void _attach() {
    _invite = widget.voice.microMicInvite;
    _roomId = widget.voice.roomId;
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
    final expired =
        sameRoom &&
        next == null &&
        _invite != null &&
        !_invite!.expiresAt.isAfter(DateTime.now()) &&
        voice.joined?.role == 'LISTENER';
    if (next != null || !sameRoom || expired) _noticeTimer?.cancel();
    if (next != null || _invite != null || !sameRoom) {
      setState(() {
        _invite = next;
        _roomId = voice.roomId;
        _expired = expired;
      });
    }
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
  const _InviteCard({required this.voice, required this.invite, super.key});

  final LiveVoice voice;
  final MicroMicInvite invite;

  @override
  State<_InviteCard> createState() => _InviteCardState();
}

class _InviteCardState extends State<_InviteCard> {
  Timer? _countdown;
  bool? _responding;

  Future<void> _respond(bool accept) async {
    if (_responding != null || _seconds == 0) return;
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

  Future<void> _openDetails(String? inviter) async {
    final voice = widget.voice;
    final id = voice.roomId;
    final invitation = widget.invite;
    final inviteId = invitation.id;
    final cupertino = usesCupertinoRoomControls(context);
    final answer = await showRoomSessionSheet<bool>(
      context: context,
      voice: voice,
      cupertinoBarrierLabel: cupertino ? context.l.close : null,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) => ListenableBuilder(
        listenable: voice,
        builder: (context, _) {
          final seconds = invitation.expiresAt
              .difference(DateTime.now())
              .inSeconds
              .clamp(0, 3600);
          final current =
              voice.microMicInvite?.id == inviteId &&
              voice.joined?.role == 'LISTENER' &&
              invitation.expiresAt.isAfter(DateTime.now());
          final canRespond =
              current && voice.connected && voice.fresh && !voice.busy;
          return microMicInviteDetails(
            context,
            seconds: current ? seconds : null,
            inviter: inviter,
            note: invitation.note,
            canAccept: canRespond,
            canPass: canRespond,
          );
        },
      ),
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

  int get _seconds =>
      (widget.invite.expiresAt.difference(DateTime.now()).inMilliseconds / 1000)
          .ceil()
          .clamp(0, 3600);

  @override
  void initState() {
    super.initState();
    _countdown = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_seconds == 0) timer.cancel();
      if (mounted) setState(() {});
    });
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
    final enabled =
        voice.connected &&
        voice.fresh &&
        !voice.busy &&
        _responding == null &&
        _seconds > 0;
    final inviter = voice.joined?.speakers
        .where((speaker) => speaker.id == invite.inviterId)
        .firstOrNull
        ?.name;
    return MicroMicInvitationCard(
      seconds: _seconds,
      inviter: inviter,
      note: invite.note,
      joining: _responding == true,
      onDetails: enabled && voice.joined?.role == 'LISTENER'
          ? () => _openDetails(inviter)
          : null,
      onAccept: enabled ? () => _respond(true) : null,
      onPass: enabled ? () => _respond(false) : null,
    );
  }
}

/// Keeps the tapped details identical to the inline invitation's actions.
Widget microMicInviteDetails(
  BuildContext context, {
  required int? seconds,
  required bool canAccept,
  required bool canPass,
  String? inviter,
  String? note,
}) {
  final l = context.l;
  final current = seconds != null && seconds > 0;
  final title = current ? l.microMicInviteTitle : l.microMicInvitationExpired;
  final description = [
    if (current && inviter != null) l.microMicInviteFrom(inviter),
    if (current) l.microMicInviteExpiresIn(seconds),
    if (current && note != null) note,
  ].join('\n');
  if (usesCupertinoRoomControls(context)) {
    return roomCupertinoSheetTheme(
      context,
      heading: title,
      child: CupertinoActionSheet(
        title: Text(title),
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
      child: current
          ? MicroMicInvitationCard(
              seconds: seconds,
              inviter: inviter,
              note: note,
              onAccept: canAccept ? () => Navigator.pop(context, true) : null,
              onPass: canPass ? () => Navigator.pop(context, false) : null,
            )
          : Text(title),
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
    this.compact = false,
    super.key,
  });

  final int seconds;
  final String? inviter, note;
  final bool joining, compact;
  final VoidCallback? onAccept, onPass, onDetails;

  @override
  Widget build(BuildContext context) {
    final tone = SadaAccent.coral.colors(context.colors);
    final countdown = seconds == 0
        ? context.l.microMicInvitationExpired
        : context.l.microMicInviteExpiresIn(seconds);
    if (compact) {
      return Material(
        color: tone.container,
        shape: SadaShapes.large,
        child: Padding(
          padding: const EdgeInsetsDirectional.only(
            start: Space.sm,
            end: Space.xxs,
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  countdown,
                  style: context.text.labelMedium?.copyWith(
                    color: tone.onContainer,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              IconButton(
                tooltip: context.l.microMicPassAction,
                onPressed: onPass,
                icon: const Icon(Icons.close),
                style: IconButton.styleFrom(minimumSize: const Size.square(48)),
              ),
              IconButton.filled(
                tooltip: context.l.microMicAcceptAction,
                onPressed: onAccept,
                icon: const Icon(Icons.mic_none_outlined),
                style: IconButton.styleFrom(minimumSize: const Size.square(48)),
              ),
            ],
          ),
        ),
      );
    }
    return Material(
      color: tone.container,
      borderRadius: BorderRadius.circular(SadaRadii.surface),
      child: Padding(
        padding: const EdgeInsets.all(Space.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              liveRegion: true,
              child: Text(
                context.l.microMicInviteTitle,
                style: context.text.titleSmall?.copyWith(
                  color: tone.onContainer,
                ),
              ),
            ),
            if (inviter case final name?)
              Text(
                context.l.microMicInviteFrom(name),
                style: context.text.bodySmall?.copyWith(
                  color: tone.onContainer,
                ),
              ),
            Text(
              countdown,
              style: context.text.labelMedium?.copyWith(
                color: tone.onContainer,
              ),
            ),
            if (note case final text?) ...[
              const SizedBox(height: Space.xs),
              Text(
                text,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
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
                    tooltip:
                        '${context.l.microMicInviteTitle} ${context.l.moreActions}',
                    onPressed: onDetails,
                    icon: const Icon(Icons.info_outline),
                    style: IconButton.styleFrom(
                      minimumSize: const Size.square(48),
                    ),
                  ),
                TextButton(
                  onPressed: onPass,
                  child: Text(context.l.passMicroMicInvite),
                ),
                FilledButton.tonal(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(48, 48),
                    backgroundColor: context.colors.primary,
                    foregroundColor: context.colors.onPrimary,
                  ).copyWith(shape: SadaShapes.press(context)),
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
