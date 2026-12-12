import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/core/network/api_client.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/features/rooms/data/room_api.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/live_voice_provider.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_audio_output_control.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_reactions.dart';
import 'package:sadafm_mobile/l10n/app_localizations.dart';

class _AudioOutput implements AudioOutputPreference {
  _AudioOutput({this.available = true});

  bool available;

  bool preferred = true;

  bool fail = false;
  Completer<void>? pending;
  int calls = 0;

  @override
  bool get canSwitch => available;

  @override
  bool get speakerPreferred => preferred;

  @override
  Future<void> setSpeakerPreferred(bool value) async {
    calls++;
    if (fail) throw StateError('Audio route failed');
    await pending?.future;
    preferred = value;
  }
}

LiveVoice _voice(_AudioOutput output) => LiveVoice(
  RoomApi(
    ApiClient(
      origin: Uri.parse('https://api.example.com'),
      client: MockClient((_) async => throw StateError('Unexpected request')),
      accessToken: () async => 'test',
    ),
  ),
  audioOutput: output,
);

void main() {
  test(
    'speaker preference updates voice state and notifies the room',
    () async {
      final output = _AudioOutput();
      final voice = _voice(output);
      addTearDown(voice.dispose);
      var notifications = 0;
      voice.addListener(() => notifications++);

      expect(await voice.setSpeakerOutputPreferred(false), isTrue);

      expect(output.calls, 1);
      expect(voice.speakerOutputPreferred, isFalse);
      expect(voice.audioOutputError, isNull);
      expect(notifications, 2);
    },
  );

  test(
    'unavailable routing does not call the platform audio manager',
    () async {
      final output = _AudioOutput(available: false);
      final voice = _voice(output);
      addTearDown(voice.dispose);

      expect(await voice.setSpeakerOutputPreferred(false), isFalse);
      expect(output.calls, 0);
      expect(voice.speakerOutputPreferred, isTrue);
    },
  );

  test('an audio error stays separate from room operation errors', () async {
    final output = _AudioOutput()..fail = true;
    final voice = _voice(output);
    addTearDown(voice.dispose);
    final roomError = StateError('Room action failed');
    voice.error = roomError;

    expect(await voice.setSpeakerOutputPreferred(false), isFalse);

    expect(voice.error, same(roomError));
    expect(voice.audioOutputError, isA<StateError>());
    expect(voice.speakerOutputPreferred, isTrue);
  });

  test(
    'a second output change is ignored while the first is pending',
    () async {
      final output = _AudioOutput()..pending = Completer<void>();
      final voice = _voice(output);
      addTearDown(voice.dispose);

      final firstChange = voice.setSpeakerOutputPreferred(false);
      expect(voice.audioOutputBusy, isTrue);
      expect(await voice.setSpeakerOutputPreferred(true), isFalse);
      expect(output.calls, 1);

      output.pending!.complete();
      expect(await firstChange, isTrue);
      expect(voice.audioOutputBusy, isFalse);
      expect(voice.speakerOutputPreferred, isFalse);
    },
  );

  testWidgets('audio control fits a narrow Arabic room toolbar', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    var pressed = false;
    final voice = _voice(_AudioOutput());
    addTearDown(voice.dispose);

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
        theme: SadaTheme.dark,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(1.7)),
            child: Scaffold(
              body: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    Expanded(child: RoomReactions(voice)),
                    const SizedBox(width: 4),
                    RoomAudioOutputControl(
                      available: true,
                      speakerPreferred: true,
                      busy: false,
                      onPressed: () => pressed = true,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );

    final control = find.byTooltip('استخدام سماعة الهاتف الداخلية');
    expect(control, findsOneWidget);
    expect(tester.getSize(control).width, greaterThanOrEqualTo(48));
    expect(tester.getSize(control).height, greaterThanOrEqualTo(48));
    await tester.tap(control);
    await tester.pump();
    expect(pressed, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('audio control remains available on a wide layout', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(900, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        theme: SadaTheme.light,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const Scaffold(
          body: Align(
            alignment: AlignmentDirectional.centerEnd,
            child: RoomAudioOutputControl(
              available: true,
              speakerPreferred: false,
              busy: false,
              onPressed: _noAction,
            ),
          ),
        ),
      ),
    );

    expect(find.byTooltip('Use speaker'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('audio control is hidden when platform routing is unavailable', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: RoomAudioOutputControl(
            available: false,
            speakerPreferred: true,
            busy: false,
            onPressed: () {},
          ),
        ),
      ),
    );

    expect(find.byType(IconButton), findsNothing);
  });
}

void _noAction() {}
