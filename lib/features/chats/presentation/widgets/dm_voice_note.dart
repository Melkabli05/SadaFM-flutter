import 'dart:async';

import 'package:sadafm_mobile/design_system/loading_indicator.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/chats/models/dm_models.dart';
import 'package:sadafm_mobile/features/chats/presentation/providers/dm_audio_provider.dart';
import 'package:sadafm_mobile/features/chats/presentation/providers/dm_providers.dart';

String _duration(int? ms) {
  final seconds = (ms ?? 0) ~/ 1000;
  return '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
}

class DmVoiceMessage extends ConsumerStatefulWidget {
  const DmVoiceMessage(this.message, {super.key});
  final DmMessage message;

  @override
  ConsumerState<DmVoiceMessage> createState() => _VoiceMessageState();
}

class _VoiceMessageState extends ConsumerState<DmVoiceMessage> {
  DmAudioController? _audio;
  bool _failed = false;

  @override
  void dispose() {
    final audio = _audio;
    final id = widget.message.id;
    scheduleMicrotask(() => audio?.cancelPlayback(id: id));
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final message = widget.message;
    if (!message.hasVoiceNote || !ref.watch(dmAudioSupportedProvider)) {
      return Text(context.l.dmVoiceUnavailable);
    }
    final audio = ref.watch(dmAudioProvider);
    _audio = audio;
    if (ModalRoute.isCurrentOf(context) == false &&
        audio.playingId == message.id) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        audio.cancelPlayback(id: message.id);
      });
    }
    return ListenableBuilder(
      listenable: audio,
      builder: (context, _) {
        final playing = audio.playingId == message.id;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                IconButton.filledTonal(
                  key: ValueKey('dm-play-${message.id}'),
                  tooltip: playing
                      ? context.l.dmStopPlayback
                      : context.l.dmPlayVoice,
                  onPressed: !audio.available
                      ? null
                      : () async {
                          setState(() => _failed = false);
                          await audio.play(
                            message.id,
                            () => ref
                                .read(dmApiProvider)
                                .voicePlayback(message.id),
                          );
                          if (mounted && audio.error != null) {
                            setState(() => _failed = true);
                          }
                        },
                  icon: playing && audio.loadingPlayback
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: SadaLoadingIndicator(strokeWidth: 2),
                        )
                      : Icon(
                          playing
                              ? Icons.stop_rounded
                              : Icons.play_arrow_rounded,
                        ),
                ),
                const SizedBox(width: Space.sm),
                Expanded(
                  child: Text(
                    '${context.l.dmVoiceNote} · ${_duration(message.voiceDurationMs)}',
                  ),
                ),
              ],
            ),
            if (_failed)
              Semantics(
                liveRegion: true,
                child: Text(
                  context.l.dmVoicePlaybackFailed,
                  style: context.text.bodySmall?.copyWith(
                    color: context.colors.error,
                  ),
                ),
              ),
            if (!audio.available)
              Text(context.l.dmVoiceRoomActive, style: context.text.bodySmall),
          ],
        );
      },
    );
  }
}

/// A user explicitly starts, stops, previews, then confirms the recording.
/// Nothing is sent to the service before the final Send action.
class DmVoiceCaptureSheet extends ConsumerStatefulWidget {
  const DmVoiceCaptureSheet({super.key});

  @override
  ConsumerState<DmVoiceCaptureSheet> createState() => _CaptureState();
}

class _CaptureState extends ConsumerState<DmVoiceCaptureSheet> {
  DmAudioController? _audio;
  DmVoiceNote? _note;
  final _clock = Stopwatch();
  Timer? _timer;

  Future<void> _start(DmAudioController audio) async {
    final started = await audio.startRecording();
    if (!mounted || !started) return;
    _clock.reset();
    _clock.start();
    _timer = Timer.periodic(const Duration(milliseconds: 250), (_) {
      if (!audio.recording) {
        _timer?.cancel();
        _clock.stop();
      } else if (_clock.elapsedMilliseconds >= 118000 &&
          !audio.changingRecording) {
        unawaited(_stop(audio));
      }
      if (mounted) setState(() {});
    });
    setState(() {});
  }

  Future<void> _stop(DmAudioController audio) async {
    _timer?.cancel();
    _clock.stop();
    final note = await audio.stopRecording();
    if (mounted) setState(() => _note = note);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _clock.stop();
    final audio = _audio;
    scheduleMicrotask(() => audio?.cancel());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final audio = ref.watch(dmAudioProvider);
    _audio = audio;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(Space.lg),
        child: ListenableBuilder(
          listenable: audio,
          builder: (context, _) {
            final note = _note;
            final playing = audio.playingId == 'preview';
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(context.l.dmVoiceNote, style: context.text.sheetTitle),
                const SizedBox(height: Space.sm),
                if (!audio.available)
                  Text(context.l.dmVoiceRoomActive)
                else if (note == null) ...[
                  Card.filled(
                    margin: EdgeInsets.zero,
                    color: audio.recording
                        ? context.colors.secondaryContainer
                        : context.colors.surfaceContainer,
                    shape: SadaShapes.large,
                    child: Padding(
                      padding: const EdgeInsets.all(Space.lg),
                      child: Column(
                        spacing: Space.sm,
                        children: [
                          ExcludeSemantics(
                            child: DecoratedBox(
                              decoration: ShapeDecoration(
                                color: audio.recording
                                    ? context.colors.secondary
                                    : context.colors.primaryContainer,
                                shape: SadaShapes.voiceGlyph,
                              ),
                              child: Padding(
                                padding: const EdgeInsets.all(Space.md),
                                child: Icon(
                                  audio.recording ? Icons.mic : Icons.mic_none,
                                  size: 32,
                                  color: audio.recording
                                      ? context.colors.onSecondary
                                      : context.colors.onPrimaryContainer,
                                ),
                              ),
                            ),
                          ),
                          if (audio.recording) ...[
                            Text(
                              _duration(_clock.elapsedMilliseconds),
                              style: context.text.headlineMedium?.copyWith(
                                color: context.colors.onSecondaryContainer,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                            LinearProgressIndicator(
                              value: (_clock.elapsedMilliseconds / 118000)
                                  .clamp(0.0, 1.0),
                              minHeight: 8,
                              trackGap: 4,
                              borderRadius: BorderRadius.circular(
                                SadaRadii.small,
                              ),
                              color: context.colors.secondary,
                              backgroundColor:
                                  context.colors.surfaceContainerHighest,
                              semanticsLabel: context.l.dmVoiceNote,
                            ),
                          ] else
                            Text(
                              context.l.dmVoiceRecordHint,
                              style: context.text.bodyMedium,
                              textAlign: TextAlign.center,
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: Space.md),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(48, 56),
                      sizeVariant: ButtonSizeVariant.medium,
                      shapeVariant: ButtonShapeVariant.round,
                      backgroundColor: audio.recording
                          ? context.colors.secondary
                          : context.colors.primary,
                      foregroundColor: audio.recording
                          ? context.colors.onSecondary
                          : context.colors.onPrimary,
                      animationDuration: SadaMotion.shouldReduceMotion(context)
                          ? Duration.zero
                          : null,
                      shape: SadaMotion.shouldReduceMotion(context)
                          ? SadaShapes.pill
                          : null,
                    ),
                    onPressed: audio.changingRecording
                        ? null
                        : audio.recording
                        ? () => _stop(audio)
                        : () => _start(audio),
                    icon: Icon(audio.recording ? Icons.stop : Icons.mic_none),
                    label: Text(
                      audio.recording
                          ? context.l.dmStopRecording
                          : context.l.dmStartRecording,
                    ),
                  ),
                ] else ...[
                  FilledButton.tonalIcon(
                    onPressed: () =>
                        audio.play('preview', () async => note.bytes),
                    icon: Icon(playing ? Icons.stop : Icons.play_arrow),
                    label: Text(
                      '${playing ? context.l.dmStopPlayback : context.l.dmPlayVoice} · ${_duration(note.durationMs)}',
                    ),
                  ),
                  const SizedBox(height: Space.md),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(48, 56),
                      sizeVariant: ButtonSizeVariant.medium,
                      shapeVariant: ButtonShapeVariant.round,
                      animationDuration: SadaMotion.shouldReduceMotion(context)
                          ? Duration.zero
                          : null,
                      shape: SadaMotion.shouldReduceMotion(context)
                          ? SadaShapes.pill
                          : null,
                    ),
                    onPressed: () {
                      audio.cancelPlayback();
                      Navigator.pop(context, note);
                    },
                    icon: const Icon(Icons.send),
                    label: Text(context.l.send),
                  ),
                  TextButton(
                    onPressed: () {
                      audio.cancelPlayback();
                      setState(() => _note = null);
                    },
                    child: Text(context.l.dmRecordAgain),
                  ),
                ],
                if (audio.error case final error?)
                  Padding(
                    padding: const EdgeInsets.all(Space.sm),
                    child: Semantics(
                      liveRegion: true,
                      child: Text(
                        error is PlatformException &&
                                error.code == 'microphone_denied'
                            ? context.l.dmMicrophoneDenied
                            : context.l.dmVoicePlaybackFailed,
                        style: context.text.bodySmall?.copyWith(
                          color: context.colors.error,
                        ),
                      ),
                    ),
                  ),
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(context.l.cancel),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
