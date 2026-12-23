import 'package:sadafm_mobile/features/chats/presentation/widgets/chat_room_share_card.dart';

import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadafm_mobile/features/chats/models/dm_models.dart';
import 'package:sadafm_mobile/features/chats/presentation/providers/dm_audio_provider.dart';
import 'package:sadafm_mobile/features/chats/presentation/widgets/dm_voice_note.dart';
import 'package:cupertino_ui/cupertino_ui.dart'
    show CupertinoAlertDialog, CupertinoDialogAction, CupertinoTextField;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/features/chats/presentation/widgets/chat_composer_input.dart';
import 'package:sadafm_mobile/l10n/app_localizations.dart';

void main() {
  testWidgets(
    'incoming request uses native buttons at 320dp, Arabic and 200%',
    (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      var accepted = 0;
      var declined = 0;
      await tester.pumpWidget(
        MaterialApp(
          theme: SadaTheme.highContrastDark,
          locale: const Locale('ar'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(2)),
            child: child!,
          ),
          home: Scaffold(
            body: Center(
              child: ChatRequestDecision(
                onAccept: () => accepted++,
                onDecline: () => declined++,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final accept = find.byType(FilledButton);
      final decline = find.byType(OutlinedButton);
      expect(tester.getSize(accept).height, greaterThanOrEqualTo(48));
      expect(tester.getSize(decline).height, greaterThanOrEqualTo(48));
      expect(
        tester.getTopLeft(accept).dy,
        lessThan(tester.getTopLeft(decline).dy),
      );
      await tester.tap(accept);
      await tester.tap(decline);
      expect(accepted, 1);
      expect(declined, 1);
    },
  );

  testWidgets(
    'request decisions disable while busy; recovery remains separate',
    (tester) async {
      var retried = 0;
      await tester.pumpWidget(
        MaterialApp(
          theme: SadaTheme.light,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Column(
              children: [
                const ChatRequestDecision(onAccept: null, onDecline: null),
                ChatRecoveryNotice(
                  message: 'Connection lost',
                  actionLabel: 'Retry',
                  onAction: () => retried++,
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNull,
      );
      expect(
        tester.widget<OutlinedButton>(find.byType(OutlinedButton)).onPressed,
        isNull,
      );
      await tester.tap(find.text('Retry'));
      expect(retried, 1);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'a confirmed invitation is Coral and Join cannot escape unknown or ended states',
    (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      var joins = 0;
      var checks = 0;
      Future<void> render(bool? live) => tester.pumpWidget(
        MaterialApp(
          theme: SadaTheme.highContrastLight,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(2),
              disableAnimations: true,
            ),
            child: child!,
          ),
          home: Scaffold(
            body: Center(
              child: ChatRoomInvitationCard(
                title: 'Language practice',
                metadata: 'English',
                live: live,
                onJoin: () => joins++,
                onCheck: () => checks++,
              ),
            ),
          ),
        ),
      );
      await render(null);
      expect(find.text('Join room'), findsNothing);
      await tester.tap(find.text('Check room'));
      expect(checks, 1);
      await render(true);
      await tester.pumpAndSettle();
      expect(
        tester.widget<Card>(find.byType(Card)).color,
        SadaTheme.highContrastLight.colorScheme.secondaryContainer,
      );
      final join = find.widgetWithText(FilledButton, 'Join room');
      expect(tester.getSize(join).height, greaterThanOrEqualTo(56));
      await tester.tap(join);
      expect(joins, 1);
      await render(false);
      expect(find.text('Join room'), findsNothing);
      expect(find.text('Check room'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'recording uses actual progress, review and explicit Send at 320dp / RTL',
    (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final audio = _CaptureFixture();
      addTearDown(audio.dispose);
      DmVoiceNote? sent;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [dmAudioProvider.overrideWithValue(audio)],
          child: MaterialApp(
            theme: SadaTheme.highContrastDark,
            locale: const Locale('ar'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: TextScaler.linear(2),
                disableAnimations: true,
              ),
              child: child!,
            ),
            home: Scaffold(
              body: Builder(
                builder: (context) => TextButton(
                  onPressed: () async {
                    sent = await showModalBottomSheet<DmVoiceNote>(
                      context: context,
                      isScrollControlled: true,
                      builder: (_) => const DmVoiceCaptureSheet(),
                    );
                  },
                  child: const Text('Open recorder'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open recorder'));
      await tester.pumpAndSettle();
      final l = AppLocalizations.of(
        tester.element(find.byType(DmVoiceCaptureSheet)),
      )!;
      await tester.ensureVisible(find.text(l.dmStartRecording));
      await tester.tap(find.text(l.dmStartRecording));
      await tester.pump(const Duration(seconds: 1));
      expect(audio.recording, isTrue);
      final progress = tester.widget<LinearProgressIndicator>(
        find.byType(LinearProgressIndicator),
      );
      expect(progress.value, isNotNull);
      expect(progress.color, SadaTheme.highContrastDark.colorScheme.secondary);
      expect(progress.trackGap, 4);
      expect(sent, isNull);
      await tester.ensureVisible(find.text(l.dmStopRecording));
      await tester.tap(find.text(l.dmStopRecording));
      await tester.pumpAndSettle();
      expect(sent, isNull);
      expect(audio.recording, isFalse);
      await tester.ensureVisible(find.text(l.send));
      await tester.tap(find.text(l.send));
      await tester.pumpAndSettle();
      expect(sent?.durationMs, 1000);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('native report dialog validates blank input and closes safely', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    String? result;
    await tester.pumpWidget(
      MaterialApp(
        theme: SadaTheme.build(Brightness.dark, platform: TargetPlatform.iOS),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(1.7)),
          child: child!,
        ),
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async {
                result = await showAdaptiveDialog<String>(
                  context: context,
                  builder: (_) => const ChatTextDialog(
                    title: 'Report message',
                    fieldLabel: 'Reason',
                    actionLabel: 'Send',
                    initial: '',
                    maxLength: 64,
                  ),
                );
              },
              child: const Text('Open report'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open report'));
    await tester.pumpAndSettle();
    tester.view.viewInsets = const FakeViewPadding(bottom: 230);
    await tester.pumpAndSettle();
    expect(find.byType(CupertinoAlertDialog), findsOneWidget);
    final send = find.widgetWithText(CupertinoDialogAction, 'Send');
    expect(tester.widget<CupertinoDialogAction>(send).onPressed, isNull);
    await tester.enterText(find.byType(CupertinoTextField), '   ');
    await tester.pump();
    expect(tester.widget<CupertinoDialogAction>(send).onPressed, isNull);
    await tester.enterText(find.byType(CupertinoTextField), 'Spam');
    await tester.pumpAndSettle();
    expect(tester.getRect(send).bottom, lessThanOrEqualTo(410));
    await tester.tap(find.text('Send'));
    tester.view.resetViewInsets();
    await tester.pumpAndSettle();
    expect(result, 'Spam');
    expect(tester.takeException(), isNull);
  });
}

class _CaptureFixture extends DmAudioController {
  _CaptureFixture() : super(permitted: () => true);

  @override
  Future<bool> startRecording() async {
    recording = true;
    availabilityChanged();
    return true;
  }

  @override
  Future<DmVoiceNote?> stopRecording() async {
    recording = false;
    availabilityChanged();
    return DmVoiceNote(Uint8List.fromList([1, 2, 3]), 1000);
  }
}
