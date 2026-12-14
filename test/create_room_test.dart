import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/core/network/api_client.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/features/discovery/models/daily_conversation_prompt.dart';
import 'package:sadafm_mobile/features/profile/models/member_profile.dart';
import 'package:sadafm_mobile/features/profile/models/profile_details.dart';
import 'package:sadafm_mobile/features/profile/presentation/providers/member_profile_provider.dart';
import 'package:sadafm_mobile/features/rooms/data/room_api.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/live_voice_provider.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/create_room_sheet.dart';
import 'package:sadafm_mobile/l10n/app_localizations.dart';

final _profile = MemberProfile(
  'member-1',
  'Sam',
  'sam',
  'ar',
  const ['fr'],
  '',
  null,
  nativeLanguages: const ['ar', 'en'],
  details: const ProfileDetails(interests: ['TECHNOLOGY']),
);

class _ProfileController extends MemberProfileController {
  @override
  Future<MemberProfile?> build() async => _profile;
}

class _Voice extends LiveVoice {
  _Voice()
    : super(RoomApi(_api(MockClient((_) async => http.Response('{}', 200)))));

  int attempts = 0;
  bool fail = false;
  Completer<String?>? pending;
  final calls = <(String, String, String)>[];

  @override
  Future<String?> create(
    String title,
    String targetLanguage,
    String nativeLanguage,
  ) async {
    attempts++;
    calls.add((title, targetLanguage, nativeLanguage));
    busy = true;
    notifyListeners();
    try {
      final completion = pending;
      if (completion != null) {
        roomId = await completion.future;
        return roomId;
      }
      if (fail) throw StateError('offline');
      roomId = 'room-created';
      return roomId;
    } finally {
      busy = false;
      notifyListeners();
    }
  }
}

ApiClient _api(http.Client client) => ApiClient(
  origin: Uri.https('rooms.test'),
  client: client,
  accessToken: () async => 'token',
);

class _Launcher extends StatefulWidget {
  const _Launcher({
    required this.voice,
    this.initialTitle,
    this.initialLanguage,
  });

  final _Voice voice;
  final String? initialTitle;
  final String? initialLanguage;

  @override
  State<_Launcher> createState() => _LauncherState();
}

class _LauncherState extends State<_Launcher> {
  String? result;

  Future<void> open() async {
    final value = await showCreateRoomSheet(
      context,
      initialTitle: widget.initialTitle,
      initialLanguage: widget.initialLanguage,
    );
    if (mounted) setState(() => result = value);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FilledButton(onPressed: open, child: const Text('Open room form')),
          if (result != null) Text('result:$result'),
        ],
      ),
    ),
  );
}

Widget _app(
  _Voice voice, {
  String? initialTitle,
  String? initialLanguage,
  Locale locale = const Locale('en'),
  double textScale = 1,
  ThemeData? theme,
}) => ProviderScope(
  overrides: [
    memberProfileProvider.overrideWith(_ProfileController.new),
    liveVoiceProvider.overrideWithValue(voice),
  ],
  child: MaterialApp(
    locale: locale,
    theme: theme ?? SadaTheme.light,
    darkTheme: SadaTheme.dark,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context)
          .copyWith(textScaler: TextScaler.linear(textScale)),
      child: child!,
    ),
    home: _Launcher(
      voice: voice,
      initialTitle: initialTitle,
      initialLanguage: initialLanguage,
    ),
  ),
);

void main() {
  testWidgets('banner context pre-fills title and language without autofocus', (
    tester,
  ) async {
    final voice = _Voice();
    addTearDown(voice.dispose);

    await tester.pumpWidget(
      _app(
        voice,
        initialTitle: 'What song can you listen to on repeat?',
        initialLanguage: 'fr',
      ),
    );
    await tester.tap(find.text('Open room form'));
    await tester.pumpAndSettle();

    final titleField = tester.widget<TextFormField>(find.byType(TextFormField));
    expect(
      titleField.controller!.text,
      'What song can you listen to on repeat?',
    );
    expect(
      tester.widget<TextField>(find.byType(TextField).first).autofocus,
      isFalse,
    );
    expect(
      tester
          .widgetList<ChoiceChip>(find.byType(ChoiceChip))
          .where((chip) => (chip.label as Text).data == 'French')
          .single
          .selected,
      isTrue,
    );
    expect(voice.attempts, 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'suggestions populate the title and failures preserve it for retry',
    (tester) async {
      final voice = _Voice()..fail = true;
      addTearDown(voice.dispose);

      await tester.pumpWidget(_app(voice));
      await tester.tap(find.text('Open room form'));
      await tester.pumpAndSettle();
      final topic = DailyConversationPrompt.suggestionsForLanguage(
        'fr',
        interests: _profile.details.interests,
        learningObjectives: _profile.details.learningObjectives,
      ).first.topic;
      await tester.tap(find.text(topic));
      await tester.pumpAndSettle();

      final titleField = find.byType(TextFormField);
      expect(tester.widget<TextFormField>(titleField).controller!.text, topic);
      final startButton = find.widgetWithText(FilledButton, 'Start room');
      await tester.ensureVisible(startButton);
      await tester.tap(startButton);
      await tester.pumpAndSettle();

      expect(find.text("Couldn't start your room. Try again."), findsOneWidget);
      expect(tester.widget<TextFormField>(titleField).controller!.text, topic);
      expect(voice.attempts, 1);

      voice.fail = false;
      await tester.tap(find.text('Start room'));
      await tester.pumpAndSettle();
      expect(find.text('result:room-created'), findsOneWidget);
      expect(voice.calls, [(topic, 'fr', 'ar'), (topic, 'fr', 'ar')]);
    },
  );

  testWidgets('searchable language picker sets the room language', (
    tester,
  ) async {
    final voice = _Voice();
    addTearDown(voice.dispose);

    await tester.pumpWidget(_app(voice));
    await tester.tap(find.text('Open room form'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('More languages'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'Deutsch');
    await tester.pumpAndSettle();
    final germanLanguage = find.widgetWithText(ListTile, 'Deutsch');
    expect(germanLanguage, findsOneWidget);
    await tester.tap(germanLanguage);
    await tester.pumpAndSettle();
    expect(find.text('Search languages'), findsNothing);
    expect(
      tester
          .widgetList<ChoiceChip>(find.byType(ChoiceChip))
          .where((chip) => (chip.label as Text).data == 'Deutsch')
          .single
          .selected,
      isTrue,
    );
    await tester.enterText(find.byType(TextFormField), 'German conversation');
    await tester.tap(find.widgetWithText(FilledButton, 'Start room'));
    await tester.pumpAndSettle();

    expect(voice.calls.single, ('German conversation', 'de', 'ar'));
    expect(find.text('result:room-created'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('required title validation is contextual and makes no request', (
    tester,
  ) async {
    final voice = _Voice();
    addTearDown(voice.dispose);

    await tester.pumpWidget(_app(voice));
    await tester.tap(find.text('Open room form'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start room'));
    await tester.pumpAndSettle();

    expect(find.text('Add a room title.'), findsOneWidget);
    expect(voice.attempts, 0);
  });

  testWidgets('an existing room is never replaced and can be reopened', (
    tester,
  ) async {
    final voice = _Voice()..roomId = 'active-room';
    addTearDown(voice.dispose);

    await tester.pumpWidget(_app(voice));
    await tester.tap(find.text('Open room form'));
    await tester.pumpAndSettle();
    expect(find.text("You're already in a room."), findsOneWidget);
    await tester.tap(find.text('Return to room'));
    await tester.pumpAndSettle();

    expect(find.text('result:active-room'), findsOneWidget);
    expect(voice.attempts, 0);
  });

  testWidgets('room form fits 320 dp in Arabic with enlarged text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 780);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final voice = _Voice();
    addTearDown(voice.dispose);

    await tester.pumpWidget(
      _app(
        voice,
        locale: const Locale('ar'),
        textScale: 1.7,
        theme: SadaTheme.highContrastDark,
      ),
    );
    await tester.tap(find.text('Open room form'));
    await tester.pumpAndSettle();

    expect(find.text('ابدأ الغرفة'), findsOneWidget);
    expect(tester.takeException(), isNull);
    final semantics = tester.ensureSemantics();
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(textContrastGuideline));
    semantics.dispose();
  });

  testWidgets('keyboard insets keep the primary action reachable', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetViewInsets);
    final voice = _Voice();
    addTearDown(voice.dispose);

    await tester.pumpWidget(_app(voice));
    await tester.tap(find.text('Open room form'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), 'Keyboard conversation');
    tester.view.viewInsets = const FakeViewPadding(bottom: 320);
    await tester.pumpAndSettle();

    final startButton = find.widgetWithText(FilledButton, 'Start room');
    expect(tester.getRect(startButton).bottom, lessThanOrEqualTo(480));
    await tester.tap(startButton);
    await tester.pumpAndSettle();

    expect(find.text('result:room-created'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the creating state prevents a second submission', (
    tester,
  ) async {
    final voice = _Voice()..pending = Completer<String?>();
    addTearDown(voice.dispose);

    await tester.pumpWidget(_app(voice));
    await tester.tap(find.text('Open room form'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), 'One conversation');
    await tester.tap(find.text('Start room'));
    await tester.pump();

    expect(voice.attempts, 1);
    expect(find.text('Starting room…'), findsOneWidget);
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton).last).onPressed,
      isNull,
    );

    voice.pending!.complete('room-created');
    await tester.pumpAndSettle();
    expect(find.text('result:room-created'), findsOneWidget);
    expect(voice.attempts, 1);
  });

  test(
    'room creation request remains limited to the supported contract',
    () async {
      late http.Request request;
      final client = MockClient((value) async {
        request = value;
        return http.Response('{}', 201);
      });
      final api = RoomApi(_api(client));

      await api.create('Conversation', 'fr', 'ar');

      expect(request.method, 'POST');
      expect(request.url.path, '/api/v1/voice-rooms');
      expect(jsonDecode(request.body), {
        'title': 'Conversation',
        'targetLanguage': 'fr',
        'nativeLanguage': 'ar',
      });
      client.close();
    },
  );
}
