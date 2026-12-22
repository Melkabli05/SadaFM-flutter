import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/chats/models/message.dart';
import 'package:sadafm_mobile/features/chats/presentation/widgets/chat_composer_input.dart';

enum _ComposerMode { text, recording, preview }

/// Compact Material You pill composer using SadaFM semantic accents:
/// - **Ocean**: writing & voice-note preview
/// - **Lavender**: inline language corrections
/// - **Coral**: active voice recording (paired with label + timer)
///
/// All interactive targets stay >= 48×48dp and respect Reduced Motion.
class MessageComposer extends StatefulWidget {
  const MessageComposer({
    required this.draft,
    required this.replying,
    required this.onCancelReply,
    required this.onSend,
    this.editing,
    this.correcting,
    this.onCancelMode,
    this.onAttach,
    this.maxLines = 4,
    super.key,
  });

  final TextEditingController draft;
  final ChatMessage? replying;
  final ChatMessage? editing;
  final ChatMessage? correcting;
  final VoidCallback onCancelReply;
  final VoidCallback onSend;
  final VoidCallback? onCancelMode;
  final VoidCallback? onAttach;
  final int maxLines;

  @override
  State<MessageComposer> createState() => _MessageComposerState();
}

class _MessageComposerState extends State<MessageComposer> {
  final _focusNode = FocusNode(debugLabel: 'Chat composer');
  Timer? _recordTimer;
  Timer? _playTimer;

  _ComposerMode _mode = _ComposerMode.text;
  int _elapsedSec = 0;
  int _playSec = 0;
  bool _isPlaying = false;
  double _speed = 1.0;

  @override
  void dispose() {
    _recordTimer?.cancel();
    _playTimer?.cancel();
    _focusNode.dispose();
    super.dispose();
  }

  String _formatDuration(int totalSeconds) {
    final m = totalSeconds ~/ 60;
    final s = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  void _startRecording() {
    HapticFeedback.mediumImpact();
    _focusNode.unfocus();
    setState(() {
      _mode = _ComposerMode.recording;
      _elapsedSec = 0;
      _playSec = 0;
      _isPlaying = false;
    });
    _recordTimer?.cancel();
    _recordTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _elapsedSec++);
    });
  }

  void _stopRecording() {
    HapticFeedback.lightImpact();
    _recordTimer?.cancel();
    setState(() {
      _mode = _ComposerMode.preview;
      if (_elapsedSec == 0) _elapsedSec = 1;
      _playSec = 0;
      _isPlaying = false;
    });
  }

  void _cancelVoice() {
    HapticFeedback.selectionClick();
    _recordTimer?.cancel();
    _playTimer?.cancel();
    setState(() {
      _mode = _ComposerMode.text;
      _elapsedSec = 0;
      _playSec = 0;
      _isPlaying = false;
      _speed = 1.0;
    });
  }

  void _togglePlayback() {
    HapticFeedback.selectionClick();
    if (_isPlaying) {
      _playTimer?.cancel();
      setState(() => _isPlaying = false);
      return;
    }
    setState(() {
      _isPlaying = true;
      if (_playSec >= _elapsedSec) _playSec = 0;
    });
    _playTimer?.cancel();
    _playTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      if (_playSec + 1 >= _elapsedSec) {
        _playTimer?.cancel();
        setState(() {
          _playSec = 0;
          _isPlaying = false;
        });
      } else {
        setState(() => _playSec++);
      }
    });
  }

  void _cycleSpeed() {
    HapticFeedback.selectionClick();
    setState(() {
      _speed = _speed == 1.0
          ? 1.5
          : _speed == 1.5
          ? 2.0
          : 1.0;
    });
  }

  void _sendVoicePreview() {
    HapticFeedback.lightImpact();
    final label = '🎙️ Voice note · ${_formatDuration(_elapsedSec)}';
    _cancelVoice();
    widget.draft.text = label;
    widget.onSend();
  }

  SadaAccent get _activeAccent {
    if (_mode == _ComposerMode.recording) return SadaAccent.coral;
    if (widget.correcting != null) return SadaAccent.lavender;
    return SadaAccent.ocean;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final reduceMotion = SadaMotion.shouldReduceMotion(context);
    final accent = _activeAccent.colors(colors);
    final bannerTitle = widget.editing != null
        ? context.l.dmEdit
        : widget.correcting != null
        ? context.l.dmCorrection
        : widget.replying != null
        ? context.l.reply
        : null;
    final bannerPreview =
        widget.editing?.text ??
        widget.correcting?.text ??
        widget.replying?.text;

    return Material(
      color: colors.surface,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          Space.sm,
          Space.xs,
          Space.sm,
          Space.sm,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (bannerTitle != null && bannerPreview != null)
              ChatReplyBanner(
                title: bannerTitle,
                preview: bannerPreview,
                correction: widget.correcting != null,
                onCancel: (widget.editing != null || widget.correcting != null)
                    ? widget.onCancelMode
                    : widget.onCancelReply,
              ),
            AnimatedSwitcher(
              duration: reduceMotion
                  ? Duration.zero
                  : SadaMotion.duration(context, SadaMotion.standard),
              child: switch (_mode) {
                _ComposerMode.text => _buildTextPill(context),
                _ComposerMode.recording => _buildRecordingPill(context, accent),
                _ComposerMode.preview => _buildPreviewPill(context, accent),
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTextPill(BuildContext context) {
    final canAttach =
        widget.onAttach != null &&
        widget.editing == null &&
        widget.correcting == null;
    return ValueListenableBuilder<TextEditingValue>(
      key: const ValueKey('composer-text'),
      valueListenable: widget.draft,
      builder: (context, value, _) {
        final hasText = value.text.trim().isNotEmpty;
        final length = value.text.characters.length;
        final editing = widget.editing != null;
        final correcting = widget.correcting != null;
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ChatComposerInput(
              controller: widget.draft,
              focusNode: _focusNode,
              hint: correcting
                  ? context.l.dmCorrection
                  : editing
                  ? context.l.dmEdit
                  : context.l.write,
              maxLength: chatTextLimit,
              maxLines: widget.maxLines,
              accent: _activeAccent,
              sendIcon: editing ? Icons.check : Icons.arrow_upward_rounded,
              attachment: canAttach && !hasText
                  ? IconButton(
                      tooltip: context.l.moreActions,
                      icon: const Icon(Icons.add),
                      onPressed: widget.onAttach,
                    )
                  : null,
              idleAction: !hasText && !editing && !correcting
                  ? IconButton.filled(
                      key: const ValueKey('dm-send'),
                      tooltip: context.l.dmVoiceNote,
                      icon: const Icon(Icons.mic_none_rounded),
                      style: IconButton.styleFrom(
                        minimumSize: const Size.square(Space.xxxxl),
                      ).copyWith(shape: SadaShapes.press(context)),
                      onPressed: _startRecording,
                    )
                  : null,
              onSend: hasText ? widget.onSend : null,
            ),
            if (length > chatTextLimit * .8)
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: Text(
                  '$length / $chatTextLimit',
                  style: context.text.labelSmall,
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _buildRecordingPill(
    BuildContext context,
    ({Color ink, Color container, Color onContainer}) accent,
  ) {
    final colors = context.colors;
    return Row(
      key: const ValueKey('composer-recording'),
      spacing: 4,
      children: [
        IconButton(
          tooltip: context.l.cancel,
          style: IconButton.styleFrom(
            minimumSize: const Size(48, 48),
            foregroundColor: colors.onSurfaceVariant,
          ),
          icon: const Icon(Icons.close, size: 22),
          onPressed: _cancelVoice,
        ),
        Expanded(
          child: DecoratedBox(
            decoration: ShapeDecoration(
              color: accent.container,
              shape: SadaShapes.large,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: Space.md,
                vertical: 11,
              ),
              child: Row(
                spacing: Space.xs,
                children: [
                  Expanded(
                    child: Text(
                      context.l.dmVoiceNote,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: context.text.bodyMedium?.copyWith(
                        color: accent.onContainer,
                      ),
                    ),
                  ),
                  Text(
                    _formatDuration(_elapsedSec),
                    style: context.text.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        IconButton.filled(
          tooltip: context.l.dmStopRecording,
          style: IconButton.styleFrom(
            minimumSize: const Size(48, 48),
            shape: const CircleBorder(),
            backgroundColor: accent.ink,
            foregroundColor: colors.onSecondary,
          ),
          icon: const Icon(Icons.stop_rounded, size: 22),
          onPressed: _stopRecording,
        ),
      ],
    );
  }

  Widget _buildPreviewPill(
    BuildContext context,
    ({Color ink, Color container, Color onContainer}) accent,
  ) {
    final colors = context.colors;
    final progress = _elapsedSec > 0
        ? (_playSec / _elapsedSec).clamp(0.0, 1.0)
        : 0.0;
    final speedLabel = _speed == _speed.roundToDouble()
        ? '${_speed.toInt()}×'
        : '$_speed×';

    final play = IconButton.filledTonal(
      tooltip: _isPlaying ? context.l.dmStopPlayback : context.l.dmPlayVoice,
      icon: Icon(_isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded),
      onPressed: _togglePlayback,
    );
    final duration = Text(
      _formatDuration(_isPlaying ? _playSec : _elapsedSec),
      style: context.text.bodySmall?.copyWith(
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );
    final speed = TextButton(
      onPressed: _cycleSpeed,
      style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
      child: Text(speedLabel),
    );
    final discard = IconButton(
      tooltip: context.l.dmDiscard,
      icon: const Icon(Icons.delete_outline),
      onPressed: _cancelVoice,
    );
    final send = IconButton.filled(
      key: const ValueKey('dm-send'),
      tooltip: context.l.send,
      icon: const Icon(Icons.arrow_upward_rounded),
      style: IconButton.styleFrom(minimumSize: const Size.square(48))
          .copyWith(shape: SadaShapes.press(context)),
      onPressed: _sendVoicePreview,
    );
    final indicator = LinearProgressIndicator(
      value: progress,
      color: accent.ink,
      backgroundColor: colors.surfaceContainerHigh,
    );
    return Card.filled(
      key: const ValueKey('composer-preview'),
      shape: SadaShapes.large,
      child: Padding(
        padding: const EdgeInsets.all(Space.xs),
        child: LayoutBuilder(
          builder: (context, bounds) {
            final stack =
                bounds.maxWidth < 340 ||
                SadaLayout.stacksForLargeText(context, at: 14);
            if (stack) {
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      play,
                      Expanded(child: indicator),
                      const SizedBox(width: Space.xs),
                      duration,
                    ],
                  ),
                  Row(children: [discard, const Spacer(), speed, send]),
                ],
              );
            }
            return Row(
              spacing: Space.xxs,
              children: [
                discard,
                play,
                Expanded(child: indicator),
                duration,
                speed,
                send,
              ],
            );
          },
        ),
      ),
    );
  }
}
