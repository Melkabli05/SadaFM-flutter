import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/chats/models/message.dart';
import 'package:sadafm_mobile/features/chats/presentation/widgets/chat_composer_input.dart';
import 'package:sadafm_mobile/features/chats/presentation/widgets/chat_reaction_overlay.dart';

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

  @override
  State<MessageComposer> createState() => _MessageComposerState();
}

class _MessageComposerState extends State<MessageComposer>
    with SingleTickerProviderStateMixin {
  final _focusNode = FocusNode(debugLabel: 'Chat composer');
  late final AnimationController _waveCtrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );
  Timer? _recordTimer;
  Timer? _playTimer;

  bool _focused = false;
  bool _sendPressed = false;
  _ComposerMode _mode = _ComposerMode.text;
  int _elapsedSec = 0;
  int _playSec = 0;
  bool _isPlaying = false;
  double _speed = 1.0;

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_onFocusChanged);
  }

  void _onFocusChanged() {
    if (_focused != _focusNode.hasFocus) {
      setState(() => _focused = _focusNode.hasFocus);
    }
  }

  @override
  void dispose() {
    _recordTimer?.cancel();
    _playTimer?.cancel();
    _waveCtrl.dispose();
    _focusNode.removeListener(_onFocusChanged);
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
    if (!SadaMotion.shouldReduceMotion(context)) {
      _waveCtrl.repeat();
    }
    _recordTimer?.cancel();
    _recordTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _elapsedSec++);
    });
  }

  void _stopRecording() {
    HapticFeedback.lightImpact();
    _recordTimer?.cancel();
    _waveCtrl.stop();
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
    _waveCtrl.stop();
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

  bool _draftWrapsOnNarrow(String text, double fieldWidth, TextStyle? style) {
    if (fieldWidth >= 260 || text.isEmpty) return false;
    if (text.contains('\n')) return true;
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: Directionality.of(context),
      maxLines: 1,
    )..layout(maxWidth: math.max(40, fieldWidth - 80));
    final wraps = painter.didExceedMaxLines;
    painter.dispose();
    return wraps;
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
        widget.editing?.text ?? widget.correcting?.text ?? widget.replying?.text;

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
                onCancel:
                    (widget.editing != null || widget.correcting != null)
                    ? widget.onCancelMode
                    : widget.onCancelReply,
              ),
            AnimatedContainer(
              duration: reduceMotion
                  ? Duration.zero
                  : SadaMotion.duration(context, SadaMotion.standard),
              curve: chatDefaultSpatialCurve,
              decoration: ShapeDecoration(
                color: accent.container,
                shape: const StadiumBorder(),
              ),
              padding: const EdgeInsets.all(5),
              child: AnimatedSwitcher(
                duration: reduceMotion
                    ? Duration.zero
                    : SadaMotion.duration(context, SadaMotion.standard),
                child: switch (_mode) {
                  _ComposerMode.text => _buildTextPill(
                    context,
                    accent,
                    reduceMotion,
                  ),
                  _ComposerMode.recording => _buildRecordingPill(
                    context,
                    accent,
                    reduceMotion,
                  ),
                  _ComposerMode.preview => _buildPreviewPill(
                    context,
                    accent,
                  ),
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTextPill(
    BuildContext context,
    ({Color ink, Color container, Color onContainer}) accent,
    bool reduceMotion,
  ) {
    final colors = context.colors;
    final onInk = _activeAccent == SadaAccent.lavender
        ? colors.onTertiary
        : colors.onPrimary;
    final canShowGif =
        widget.onAttach != null &&
        widget.editing == null &&
        widget.correcting == null;

    return LayoutBuilder(
      key: const ValueKey('composer-text'),
      builder: (context, constraints) => ValueListenableBuilder<TextEditingValue>(
        valueListenable: widget.draft,
        builder: (_, value, _) {
          final hasText = value.text.trim().isNotEmpty;
          final length = value.text.characters.length;
          final showCounter = length > chatTextLimit * 0.8;
          final fieldWidth = math.max(0.0, constraints.maxWidth - 54);
          final dropGifBelow =
              canShowGif &&
              _draftWrapsOnNarrow(
                value.text,
                fieldWidth,
                context.text.bodyLarge,
              );

          final gifButton = TextButton(
            onPressed: widget.onAttach,
            style: TextButton.styleFrom(
              minimumSize: const Size(48, 48),
              padding: const EdgeInsets.symmetric(horizontal: Space.sm),
              foregroundColor: accent.ink,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Text(
              context.l.gif,
              style: context.text.labelLarge?.copyWith(
                color: accent.ink,
                fontWeight: FontWeight.w600,
              ),
            ),
          );

          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                spacing: 6,
                children: [
                  Expanded(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: colors.surfaceContainerLowest,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                          color: _focused
                              ? accent.ink
                              : colors.outlineVariant.withValues(alpha: 0.45),
                          width: _focused ? 1.5 : 1,
                        ),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Expanded(
                                child: TextField(
                                  key: const ValueKey('dm-composer'),
                                  controller: widget.draft,
                                  focusNode: _focusNode,
                                  minLines: 1,
                                  maxLines: 5,
                                  maxLength: chatTextLimit,
                                  textCapitalization:
                                      TextCapitalization.sentences,
                                  textInputAction: TextInputAction.newline,
                                  decoration: InputDecoration(
                                    hintText: widget.correcting != null
                                        ? context.l.dmCorrection
                                        : widget.editing != null
                                        ? context.l.dmEdit
                                        : context.l.write,
                                    counterText: '',
                                    isDense: true,
                                    filled: false,
                                    border: InputBorder.none,
                                    enabledBorder: InputBorder.none,
                                    focusedBorder: InputBorder.none,
                                    contentPadding: EdgeInsets.fromLTRB(
                                      Space.md,
                                      12,
                                      dropGifBelow ? Space.md : Space.xs,
                                      dropGifBelow ? 4 : 12,
                                    ),
                                  ),
                                ),
                              ),
                              if (canShowGif && !dropGifBelow) gifButton,
                            ],
                          ),
                          if (canShowGif && dropGifBelow)
                            Align(
                              alignment: AlignmentDirectional.centerEnd,
                              child: gifButton,
                            ),
                        ],
                      ),
                    ),
                  ),
                  // Single round 48×48 action button that never moves.
                  Listener(
                    onPointerDown: (_) => setState(() => _sendPressed = true),
                    onPointerUp: (_) {
                      if (_sendPressed) setState(() => _sendPressed = false);
                    },
                    onPointerCancel: (_) {
                      if (_sendPressed) setState(() => _sendPressed = false);
                    },
                    child: AnimatedScale(
                      scale: _sendPressed && !reduceMotion ? 0.92 : 1,
                      duration: reduceMotion
                          ? Duration.zero
                          : const Duration(milliseconds: 140),
                      curve: chatFastSpatialCurve,
                      child: IconButton.filled(
                        key: const ValueKey('dm-send'),
                        tooltip: hasText
                            ? context.l.send
                            : context.l.dmVoiceNote,
                        style: IconButton.styleFrom(
                          minimumSize: const Size(48, 48),
                          shape: const CircleBorder(),
                          backgroundColor: accent.ink,
                          foregroundColor: onInk,
                        ),
                        icon: Icon(
                          hasText
                              ? (widget.editing != null
                                    ? Icons.check
                                    : Icons.arrow_upward_rounded)
                              : Icons.mic_none_rounded,
                          size: 22,
                        ),
                        onPressed: () {
                          if (hasText) {
                            HapticFeedback.lightImpact();
                            widget.onSend();
                          } else {
                            _startRecording();
                          }
                        },
                      ),
                    ),
                  ),
                ],
              ),
              if (showCounter)
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: Padding(
                    padding: const EdgeInsets.only(right: Space.md, top: 2),
                    child: Text(
                      '$length / $chatTextLimit',
                      style: context.text.labelSmall?.copyWith(
                        color: length >= chatTextLimit
                            ? colors.error
                            : accent.onContainer,
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildRecordingPill(
    BuildContext context,
    ({Color ink, Color container, Color onContainer}) accent,
    bool reduceMotion,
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
            foregroundColor: accent.onContainer,
          ),
          icon: const Icon(Icons.close, size: 22),
          onPressed: _cancelVoice,
        ),
        Expanded(
          child: DecoratedBox(
            decoration: ShapeDecoration(
              color: colors.surfaceContainerLowest,
              shape: const StadiumBorder(),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: Space.md,
                vertical: 11,
              ),
              child: Row(
                spacing: Space.xs,
                children: [
                  Text(
                    'Recording',
                    style: context.text.bodyMedium?.copyWith(
                      color: colors.onSurfaceVariant,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  if (reduceMotion)
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: accent.ink,
                        shape: BoxShape.circle,
                      ),
                      child: const SizedBox.square(dimension: 9),
                    )
                  else
                    AnimatedBuilder(
                      animation: _waveCtrl,
                      builder: (_, _) => Opacity(
                        opacity:
                            0.45 +
                            0.55 *
                                (0.5 +
                                    0.5 * math.sin(_waveCtrl.value * 2 * math.pi)),
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: accent.ink,
                            shape: BoxShape.circle,
                          ),
                          child: const SizedBox.square(dimension: 9),
                        ),
                      ),
                    ),
                  Expanded(
                    child: AnimatedBuilder(
                      animation: _waveCtrl,
                      builder: (_, _) => _WaveformBars(
                        barCount: 9,
                        activeColor: colors.primary,
                        idleColor: colors.primary.withValues(alpha: 0.3),
                        phase: reduceMotion ? 0.5 : _waveCtrl.value,
                        animated: !reduceMotion,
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

    return Row(
      key: const ValueKey('composer-preview'),
      spacing: 4,
      children: [
        IconButton(
          tooltip: context.l.dmDiscard,
          style: IconButton.styleFrom(
            minimumSize: const Size(48, 48),
            foregroundColor: accent.onContainer,
          ),
          icon: const Icon(Icons.delete_outline, size: 22),
          onPressed: _cancelVoice,
        ),
        Expanded(
          child: DecoratedBox(
            decoration: ShapeDecoration(
              color: colors.surfaceContainerLowest,
              shape: const StadiumBorder(),
            ),
            child: Row(
              spacing: 4,
              children: [
                IconButton.filledTonal(
                  tooltip: _isPlaying
                      ? context.l.dmStopPlayback
                      : context.l.dmPlayVoice,
                  style: IconButton.styleFrom(
                    minimumSize: const Size(48, 48),
                    backgroundColor: accent.container,
                    foregroundColor: accent.onContainer,
                  ),
                  icon: Icon(
                    _isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                    size: 22,
                  ),
                  onPressed: _togglePlayback,
                ),
                Expanded(
                  child: _WaveformBars(
                    barCount: 8,
                    activeColor: accent.ink,
                    idleColor: colors.onSurfaceVariant.withValues(alpha: 0.45),
                    phase: progress,
                    animated: false,
                  ),
                ),
                Text(
                  _formatDuration(_isPlaying ? _playSec : _elapsedSec),
                  style: context.text.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                TextButton(
                  onPressed: _cycleSpeed,
                  style: TextButton.styleFrom(
                    minimumSize: const Size(48, 48),
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    foregroundColor: colors.onSurfaceVariant,
                  ),
                  child: Text(
                    speedLabel,
                    style: context.text.labelMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        IconButton.filled(
          key: const ValueKey('dm-send'),
          tooltip: context.l.send,
          style: IconButton.styleFrom(
            minimumSize: const Size(48, 48),
            shape: const CircleBorder(),
            backgroundColor: accent.ink,
            foregroundColor: colors.onPrimary,
          ),
          icon: const Icon(Icons.arrow_upward_rounded, size: 22),
          onPressed: _sendVoicePreview,
        ),
      ],
    );
  }
}

class _WaveformBars extends StatelessWidget {
  const _WaveformBars({
    required this.barCount,
    required this.activeColor,
    required this.idleColor,
    required this.phase,
    required this.animated,
  });

  final int barCount;
  final Color activeColor;
  final Color idleColor;
  final double phase;
  final bool animated;

  @override
  Widget build(BuildContext context) {
    final activeIndex = animated
        ? (phase * barCount).floor() % barCount
        : (phase * (barCount - 1)).round();
    return SizedBox(
      height: 26,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          for (var i = 0; i < barCount; i++)
            Builder(
              builder: (_) {
                if (animated) {
                  final pulse = i == activeIndex
                      ? 22.0
                      : (i == (activeIndex - 1 + barCount) % barCount
                            ? 10.0
                            : 3.0);
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 120),
                    width: i == activeIndex ? 10 : 7,
                    height: pulse,
                    decoration: BoxDecoration(
                      color: activeColor,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  );
                }
                final isDot = i == activeIndex;
                return DecoratedBox(
                  decoration: BoxDecoration(
                    color: idleColor,
                    shape: isDot ? BoxShape.circle : BoxShape.rectangle,
                    borderRadius: isDot ? null : BorderRadius.circular(999),
                  ),
                  child: SizedBox(
                    width: isDot ? 9 : 7,
                    height: isDot ? 9 : 2.5,
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}
