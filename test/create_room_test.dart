import 'dart:async';
import 'dart:convert';

import 'package:flag/flag.dart' as flag_package;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'dart:ui' show Tristate, SemanticsAction;

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/core/network/api_client.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/language_picker.dart';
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
  details: const ProfileDetails(
    interests: ['TECHNOLOGY'],
    learningObjectives: ['CONFIDENCE_SPEAKING'],
  ),
);

class _ProfileController extends MemberProfileController {
  @override
  Future<MemberProfile?> build() async => _profile;
}

class _Voice extends LiveVoice {
  _Voice()
    : super(RoomApi(_api(MockClient((_) async => http.Response('{}', 200)))));

  int attempts = 0;
  int departures = 0;

  @override
  Future<void> leave({String? successor}) async {
    departures++;
    roomId = null;
    notifyListeners();
  }

  bool fail = false;
  Completer<String?>? pending;
  final calls = <(String, String, String, String, int)>[];

  @override
  Future<String?> create({
    required String title,
    required String topic,
    required String targetLanguage,
    required String nativeLanguage,
    required int maxStageSeats,
  }) async {
    attempts++;
    calls.add((title, topic, targetLanguage, nativeLanguage, maxStageSeats));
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
    this.initialNativeLanguage,
    this.initialTopic,
    this.initialMaxStageSeats,
    this.allowRoomSwitch = false,
  });

  final _Voice voice;
  final String? initialTitle;
  final String? initialLanguage;
  final String? initialNativeLanguage;
  final String? initialTopic;
  final int? initialMaxStageSeats;
  final bool allowRoomSwitch;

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
      initialNativeLanguage: widget.initialNativeLanguage,
      initialTopic: widget.initialTopic,
      initialMaxStageSeats: widget.initialMaxStageSeats,
      allowRoomSwitch: widget.allowRoomSwitch,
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
  String? initialNativeLanguage,
  String? initialTopic,
  int? initialMaxStageSeats,
  Locale locale = const Locale('en'),
  bool allowRoomSwitch = false,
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
      initialNativeLanguage: initialNativeLanguage,
      initialTopic: initialTopic,
      initialMaxStageSeats: initialMaxStageSeats,
      allowRoomSwitch: allowRoomSwitch,
    ),
  ),
);

void _useCompactViewport(WidgetTester tester, {double width = 400}) {
  tester.view.physicalSize = Size(width, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  testWidgets('banner context pre-fills title and language without autofocus', (
    tester,
  ) async {
    final voice = _Voice();
    addTearDown(voice.dispose);
    final suggestion = DailyConversationPrompt.suggestionsForLanguage(
      'fr',
      interests: _profile.details.interests,
      learningObjectives: _profile.details.learningObjectives,
      count: 1,
    ).single;

    await tester.pumpWidget(
      _app(voice, initialTitle: suggestion.topic, initialLanguage: 'fr'),
    );
    await tester.tap(find.text('Open room form'));
    await tester.pumpAndSettle();

    expect(
      tester
          .widget<TextFormField>(
            find.byKey(const ValueKey('create-room-title')),
          )
          .controller!
          .text,
      suggestion.topic,
    );
    expect(
      tester
          .widget<TextField>(
            find.descendant(
              of: find.byKey(const ValueKey('create-room-title')),
              matching: find.byType(TextField),
            ),
          )
          .autofocus,
      isFalse,
    );
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('practice-language-choice')),
        matching: find.text('French'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('speaker-language-choice')),
        matching: find.text('Arabic'),
      ),
      findsOneWidget,
    );
    expect(find.text('Used as room title'), findsNothing);
    await tester.tap(find.byTooltip('Need a topic?'));
    await tester.pumpAndSettle();
    expect(find.text('Used as room title'), findsOneWidget);
    expect(find.text('Use as room title'), findsNothing);
    expect(
      find.byKey(const ValueKey('create-room-settings-topic')),
      findsNothing,
    );
    expect(voice.attempts, 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets('swapping languages is atomic and keeps the entered title', (
    tester,
  ) async {
    final voice = _Voice();
    addTearDown(voice.dispose);

    await tester.pumpWidget(_app(voice));
    await tester.tap(find.text('Open room form'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('create-room-title')),
      'A conversation we chose',
    );
    await tester.tap(find.byTooltip('Swap languages'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Open room'));
    await tester.tap(find.text('Open room'));
    await tester.pumpAndSettle();

    expect(voice.calls.single, (
      'A conversation we chose',
      'Just chatting',
      'ar',
      'fr',
      8,
    ));
    expect(find.text('result:room-created'), findsOneWidget);
  });

  testWidgets('searchable picker filters by aliases, native names and code', (
    tester,
  ) async {
    _useCompactViewport(tester);
    final voice = _Voice();
    addTearDown(voice.dispose);

    await tester.pumpWidget(
      _app(
        voice,
        initialTitle: 'Draft survives language selection',
        initialLanguage: 'fr',
      ),
    );
    await tester.tap(find.text('Open room form'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('practice-language-choice')));
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('language-picker-bottom-sheet')),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('language-picker-bottom-sheet')),
        matching: find.text('I want to practise'),
      ),
      findsOneWidget,
    );
    tester.view.viewInsets = const FakeViewPadding(bottom: 260);
    await tester.pumpAndSettle();
    final list = find.byKey(const ValueKey('language-picker-list'));
    expect(
      tester.getBottomLeft(list).dy,
      lessThanOrEqualTo(
        tester.view.physicalSize.height / tester.view.devicePixelRatio - 260,
      ),
    );
    expect(tester.takeException(), isNull);
    tester.view.resetViewInsets();
    await tester.pumpAndSettle();
    expect(find.text('Your languages'), findsOneWidget);
    for (final (code, countryCode) in [
      ('fr', 'fr'),
      ('ar', 'sa'),
      ('en', 'gb'),
    ]) {
      final option = find.byKey(ValueKey('language-option-$code'));
      expect(option, findsOneWidget);
      expect(tester.widget<ListTile>(option).leading, isA<SizedBox>());
      final flag = find.descendant(
        of: option,
        matching: find.byType(flag_package.Flag),
      );
      expect(flag, findsOneWidget);
      expect(tester.widget<flag_package.Flag>(flag).country, countryCode);
    }
    await tester.enterText(
      find.byKey(const ValueKey('language-picker-search')),
      'francais',
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('language-option-fr')), findsOneWidget);
    await tester.tap(find.byTooltip('Clear search'));
    await tester.pumpAndSettle();
    final search = find.byKey(const ValueKey('language-picker-search'));
    expect(tester.widget<SearchBar>(search).controller!.text, isEmpty);
    expect(find.text('Your languages'), findsOneWidget);
    expect(find.byKey(const ValueKey('language-option-ar')), findsOneWidget);
    await tester.enterText(
      find.byKey(const ValueKey('language-picker-search')),
      'portugues',
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('language-option-pt')), findsOneWidget);
    await tester.enterText(
      find.byKey(const ValueKey('language-picker-search')),
      'Deutsch',
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('language-option-de')), findsOneWidget);
    await tester.enterText(
      find.byKey(const ValueKey('language-picker-search')),
      'اَلْعَرَبِيَّة',
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('language-option-ar')), findsOneWidget);
    await tester.enterText(
      find.byKey(const ValueKey('language-picker-search')),
      'de',
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('language-option-de')), findsOneWidget);
    final semantics = tester.ensureSemantics();
    expect(
      tester
          .getSemantics(find.byKey(const ValueKey('language-option-de')))
          .getSemanticsData()
          .hasAction(SemanticsAction.tap),
      isTrue,
    );
    semantics.dispose();
    await tester.tap(find.byKey(const ValueKey('language-option-de')));
    await tester.pumpAndSettle();

    expect(find.byType(LanguagePickerContent), findsNothing);
    expect(
      tester
          .widget<TextFormField>(
            find.byKey(const ValueKey('create-room-title')),
          )
          .controller!
          .text,
      'Draft survives language selection',
    );
    await tester.ensureVisible(find.text('Open room'));
    await tester.tap(find.text('Open room'));
    await tester.pumpAndSettle();

    expect(voice.calls.single, (
      'Draft survives language selection',
      'Just chatting',
      'de',
      'ar',
      8,
    ));
    expect(tester.takeException(), isNull);
  });

  testWidgets('wide windows use the shared constrained picker dialog', (
    tester,
  ) async {
    _useCompactViewport(tester, width: 800);
    final voice = _Voice();
    addTearDown(voice.dispose);

    await tester.pumpWidget(_app(voice, initialLanguage: 'fr'));
    await tester.tap(find.text('Open room form'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('practice-language-choice')));
    await tester.pumpAndSettle();

    expect(find.byType(Dialog), findsOneWidget);
    expect(
      find.byKey(const ValueKey('language-picker-search')),
      findsOneWidget,
    );
    await tester.enterText(
      find.byKey(const ValueKey('language-picker-search')),
      'de',
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('language-option-de')));
    await tester.pumpAndSettle();

    expect(
      find.descendant(
        of: find.byKey(const ValueKey('practice-language-choice')),
        matching: find.text('German'),
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('French picker uses localized language display names', (
    tester,
  ) async {
    _useCompactViewport(tester);
    final voice = _Voice();
    addTearDown(voice.dispose);

    await tester.pumpWidget(_app(voice, locale: const Locale('fr')));
    await tester.tap(find.text('Open room form'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('practice-language-choice')));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const ValueKey('language-picker-search')),
      'allemand',
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('language-option-de')), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('language-option-de')),
        matching: find.text('allemand'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('language-option-de')),
        matching: find.text('Deutsch'),
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('Arabic picker uses localized language display names', (
    tester,
  ) async {
    _useCompactViewport(tester);
    final voice = _Voice();
    addTearDown(voice.dispose);

    await tester.pumpWidget(_app(voice, locale: const Locale('ar')));
    await tester.tap(find.text('Open room form'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('practice-language-choice')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('language-picker-search')),
      'الألمانية',
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('language-option-de')), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('language-option-de')),
        matching: find.text('الألمانية'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('language-option-de')),
        matching: find.text('Deutsch'),
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('canceling language selection keeps both current values', (
    tester,
  ) async {
    _useCompactViewport(tester);
    final voice = _Voice();
    addTearDown(voice.dispose);

    await tester.pumpWidget(_app(voice, initialLanguage: 'fr'));
    await tester.tap(find.text('Open room form'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('speaker-language-choice')));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byKey(const ValueKey('language-picker-bottom-sheet')),
        matching: find.byTooltip('Close'),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.descendant(
        of: find.byKey(const ValueKey('practice-language-choice')),
        matching: find.text('French'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('speaker-language-choice')),
        matching: find.text('Arabic'),
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('topic suggestions stay compact and never replace manual text', (
    tester,
  ) async {
    final voice = _Voice();
    addTearDown(voice.dispose);

    await tester.pumpWidget(_app(voice, initialLanguage: 'fr'));
    await tester.tap(find.text('Open room form'));
    await tester.pumpAndSettle();
    expect(find.text('Need a topic?'), findsNothing);
    await tester.tap(find.byTooltip('Need a topic?'));
    await tester.pumpAndSettle();
    expect(find.text('Need a topic?'), findsOneWidget);
    expect(find.byType(ActionChip), findsNothing);

    await tester.enterText(
      find.byKey(const ValueKey('create-room-title')),
      'My own title',
    );
    final originalText = tester
        .widget<TextFormField>(find.byKey(const ValueKey('create-room-title')))
        .controller!
        .text;
    await tester.tap(find.byTooltip('Show another topic'));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<TextFormField>(
            find.byKey(const ValueKey('create-room-title')),
          )
          .controller!
          .text,
      originalText,
    );
    await tester.tap(find.text('Use as room title'));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<TextFormField>(
            find.byKey(const ValueKey('create-room-title')),
          )
          .controller!
          .text,
      isNot(originalText),
    );
  });

  testWidgets('room topic and host-inclusive stage seats reach the API', (
    tester,
  ) async {
    _useCompactViewport(tester);
    final voice = _Voice();
    addTearDown(voice.dispose);

    await tester.pumpWidget(
      _app(voice, initialLanguage: 'fr', initialNativeLanguage: 'en'),
    );
    await tester.tap(find.text('Open room form'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('create-room-title')),
      'Coffee and travel',
    );
    expect(find.text('Just chatting · 8 stage seats'), findsOneWidget);
    await tester.ensureVisible(
      find.byKey(const ValueKey('create-room-settings-toggle')),
    );
    await tester.tap(find.byKey(const ValueKey('create-room-settings-toggle')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(
      find.byKey(const ValueKey('create-room-topic-Travel & culture')),
    );
    await tester.tap(
      find.byKey(const ValueKey('create-room-topic-Travel & culture')),
    );
    await tester.pumpAndSettle();
    final seats = find.byKey(const ValueKey('create-room-seat-12'));
    await tester.ensureVisible(seats);
    await tester.tap(seats);
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<SegmentedButton<int>>(find.byType(SegmentedButton<int>))
          .selected,
      {12},
    );
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('create-room-stage-seats')),
        matching: find.text('12'),
      ),
      findsOneWidget,
    );
    await tester.ensureVisible(find.text('Open room'));
    await tester.tap(find.text('Open room'));
    await tester.pumpAndSettle();

    expect(voice.calls.single, (
      'Coffee and travel',
      'Travel & culture',
      'fr',
      'en',
      12,
    ));
    expect(find.text('result:room-created'), findsOneWidget);
  });

  testWidgets(
    'reference layout keeps language roles and only offers 8, 10, or 12 seats',
    (tester) async {
      _useCompactViewport(tester, width: 320);
      final voice = _Voice();
      addTearDown(voice.dispose);

      await tester.pumpWidget(
        _app(voice, initialLanguage: 'ar', initialNativeLanguage: 'en'),
      );
      await tester.tap(find.text('Open room form'));
      await tester.pumpAndSettle();

      final practice = find.byKey(const ValueKey('practice-language-choice'));
      final speakers = find.byKey(const ValueKey('speaker-language-choice'));
      expect(tester.getTopLeft(practice).dy, tester.getTopLeft(speakers).dy);
      expect(
        find.descendant(of: practice, matching: find.byType(FilledButton)),
        findsOneWidget,
      );
      expect(
        find.descendant(of: speakers, matching: find.byType(FilledButton)),
        findsOneWidget,
      );
      for (final choice in [practice, speakers]) {
        final button = tester.widget<FilledButton>(
          find.descendant(of: choice, matching: find.byType(FilledButton)),
        );
        expect(button.style!.shape!.resolve({}), SadaShapes.large);
        expect(
          button.style!.shape!.resolve({WidgetState.pressed}),
          SadaShapes.medium,
        );
      }
      expect(
        find.descendant(of: practice, matching: find.text('AR')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: speakers, matching: find.text('EN')),
        findsOneWidget,
      );
      expect(
        find.text('Practise Arabic with English speakers'),
        findsOneWidget,
      );
      expect(find.byType(PopupMenuButton<int>), findsNothing);

      await tester.tap(find.byTooltip('Swap languages'));
      await tester.pumpAndSettle();
      expect(
        find.descendant(of: practice, matching: find.text('EN')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: speakers, matching: find.text('AR')),
        findsOneWidget,
      );
      expect(
        find.text('Practise English with Arabic speakers'),
        findsOneWidget,
      );

      final settings = find.byKey(
        const ValueKey('create-room-settings-toggle'),
      );
      await tester.ensureVisible(settings);
      await tester.tap(settings);
      await tester.pumpAndSettle();
      final selector = find.byKey(const ValueKey('create-room-stage-seats'));
      final native = find.descendant(
        of: selector,
        matching: find.byType(SegmentedButton<int>),
      );
      expect(
        tester
            .widget<SegmentedButton<int>>(native)
            .segments
            .map((segment) => segment.value),
        [8, 10, 12],
      );
      for (final count in [8, 10, 12]) {
        final choice = find.byKey(ValueKey('create-room-seat-$count'));
        final button = find.ancestor(
          of: choice,
          matching: find.byType(TextButton),
        );
        await tester.ensureVisible(button);
        expect(tester.getSize(button).height, greaterThanOrEqualTo(48));
        expect(tester.getSize(button).width, greaterThanOrEqualTo(48));
        await tester.tap(choice);
        await tester.pumpAndSettle();
        expect(tester.widget<SegmentedButton<int>>(native).selected, {count});
      }
      expect(find.byType(PopupMenuButton<int>), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  for (final rtlReduceMotion in [false, true]) {
    testWidgets(
      'native seat selection preserves the target (RTL reduced: $rtlReduceMotion)',
      (tester) async {
        _useCompactViewport(tester, width: 320);
        if (rtlReduceMotion) {
          tester.binding.platformDispatcher.accessibilityFeaturesTestValue =
              const FakeAccessibilityFeatures(disableAnimations: true);
          addTearDown(
            tester
                .binding
                .platformDispatcher
                .clearAccessibilityFeaturesTestValue,
          );
        }
        final voice = _Voice();
        addTearDown(voice.dispose);
        await tester.pumpWidget(
          _app(
            voice,
            locale: Locale(rtlReduceMotion ? 'ar' : 'en'),
            textScale: rtlReduceMotion ? 2 : 1,
          ),
        );
        await tester.tap(find.text('Open room form'));
        await tester.pumpAndSettle();

        final settings = find.byKey(
          const ValueKey('create-room-settings-toggle'),
        );
        await tester.ensureVisible(settings);
        await tester.tap(settings);
        await tester.pumpAndSettle();

        final selector = find.byType(SegmentedButton<int>);
        final native = tester.widget<SegmentedButton<int>>(selector);
        expect(native.selected, {8});
        expect(
          native.direction,
          rtlReduceMotion ? Axis.vertical : Axis.horizontal,
        );
        if (rtlReduceMotion) {
          expect(native.style?.animationDuration, Duration.zero);
        }
        final first = find.byKey(const ValueKey('create-room-seat-8'));
        final last = find.byKey(const ValueKey('create-room-seat-12'));
        final firstButton = find.ancestor(
          of: first,
          matching: find.byType(TextButton),
        );
        final lastButton = find.ancestor(
          of: last,
          matching: find.byType(TextButton),
        );
        await tester.ensureVisible(lastButton);
        await tester.pumpAndSettle();
        if (rtlReduceMotion) {
          expect(
            tester.getCenter(lastButton).dy,
            greaterThan(tester.getCenter(firstButton).dy),
          );
        } else {
          expect(
            tester.getCenter(lastButton).dx,
            greaterThan(tester.getCenter(firstButton).dx),
          );
        }
        final targetBeforeTap = tester.getRect(lastButton);
        await tester.tap(last);
        await tester.pumpAndSettle();
        expect(tester.widget<SegmentedButton<int>>(selector).selected, {12});
        expect(tester.getRect(lastButton), targetBeforeTap);
        expect(tester.takeException(), isNull);
      },
    );
  }

  for (final seededCapacity in [6, 9, 10, 11, 13]) {
    testWidgets(
      'only supported capacity is submitted from seed $seededCapacity',
      (tester) async {
        final voice = _Voice();
        addTearDown(voice.dispose);
        await tester.pumpWidget(
          _app(
            voice,
            initialTitle: 'Language practice',
            initialMaxStageSeats: seededCapacity,
          ),
        );
        await tester.tap(find.text('Open room form'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Open room'));
        await tester.pumpAndSettle();
        expect(voice.calls.single.$5, seededCapacity == 10 ? 10 : 8);
      },
    );
  }

  testWidgets('required title validation is contextual and makes no request', (
    tester,
  ) async {
    final voice = _Voice();
    addTearDown(voice.dispose);

    await tester.pumpWidget(_app(voice));
    await tester.tap(find.text('Open room form'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Open room'));
    await tester.tap(find.text('Open room'));
    await tester.pumpAndSettle();

    expect(find.text('Add a room title.'), findsOneWidget);
    expect(voice.attempts, 0);
  });

  testWidgets('failures preserve title, languages, topic and seat choice', (
    tester,
  ) async {
    _useCompactViewport(tester);
    final voice = _Voice()..fail = true;
    addTearDown(voice.dispose);

    await tester.pumpWidget(_app(voice, initialLanguage: 'fr'));
    await tester.tap(find.text('Open room form'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('create-room-title')),
      'A retryable room',
    );
    await tester.ensureVisible(
      find.byKey(const ValueKey('create-room-settings-toggle')),
    );
    await tester.tap(find.byKey(const ValueKey('create-room-settings-toggle')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(
      find.byKey(const ValueKey('create-room-topic-Food & cooking')),
    );
    await tester.tap(
      find.byKey(const ValueKey('create-room-topic-Food & cooking')),
    );
    await tester.pumpAndSettle();
    final seats = find.byKey(const ValueKey('create-room-seat-10'));
    await tester.ensureVisible(seats);
    await tester.tap(seats);
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<SegmentedButton<int>>(find.byType(SegmentedButton<int>))
          .selected,
      {10},
    );
    await tester.ensureVisible(find.text('Open room'));
    await tester.tap(find.text('Open room'));
    await tester.pumpAndSettle();

    expect(find.text("Couldn't start your room. Try again."), findsOneWidget);
    expect(
      tester
          .widget<TextFormField>(
            find.byKey(const ValueKey('create-room-title')),
          )
          .controller!
          .text,
      'A retryable room',
    );
    expect(
      tester
          .getSemantics(
            find.byKey(const ValueKey('create-room-topic-Food & cooking')),
          )
          .flagsCollection
          .isSelected,
      Tristate.isTrue,
    );
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('create-room-stage-seats')),
        matching: find.text('10'),
      ),
      findsOneWidget,
    );
    expect(voice.attempts, 1);

    voice.fail = false;
    await tester.tap(find.text('Open room'));
    await tester.pumpAndSettle();
    expect(voice.calls, [
      ('A retryable room', 'Food & cooking', 'fr', 'ar', 10),
      ('A retryable room', 'Food & cooking', 'fr', 'ar', 10),
    ]);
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

  testWidgets(
    'configuring a new room never leaves until explicitly confirmed',
    (tester) async {
      final voice = _Voice()..roomId = 'active-room';
      addTearDown(voice.dispose);

      await tester.pumpWidget(
        _app(voice, allowRoomSwitch: true, initialTitle: 'New practice'),
      );
      await tester.tap(find.text('Open room form'));
      await tester.pumpAndSettle();
      expect(voice.roomId, 'active-room');
      expect(voice.departures, 0);

      await tester.tap(find.text('Leave and create'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      expect(voice.roomId, 'active-room');
      expect(voice.departures, 0);
      expect(voice.attempts, 0);
      expect(find.text('New practice'), findsOneWidget);

      await tester.tap(find.text('Leave and create'));
      await tester.pumpAndSettle();
      final confirmation = find.text('Leave and create').hitTestable();
      expect(confirmation, findsOneWidget);
      await tester.tap(confirmation);
      await tester.pumpAndSettle();
      expect(voice.departures, 1);
      expect(voice.attempts, 1);
      expect(find.text('result:room-created'), findsOneWidget);
    },
  );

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

    expect(find.text('ابدأ غرفة'), findsOneWidget);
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
    await tester.enterText(
      find.byKey(const ValueKey('create-room-title')),
      'Keyboard conversation',
    );
    tester.view.viewInsets = const FakeViewPadding(bottom: 320);
    await tester.pumpAndSettle();

    final startButton = find.widgetWithText(FilledButton, 'Open room');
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
    await tester.enterText(
      find.byKey(const ValueKey('create-room-title')),
      'One conversation',
    );
    await tester.ensureVisible(find.text('Open room'));
    await tester.tap(find.text('Open room'));
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Opening…'));
    await tester.pump();

    expect(voice.attempts, 1);
    expect(find.text('Opening…'), findsOneWidget);
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton).last).onPressed,
      isNull,
    );
    voice.pending!.complete('room-created');
    await tester.pumpAndSettle();
    expect(find.text('result:room-created'), findsOneWidget);
  });

  test('room create request uses the complete verified DTO', () async {
    http.Request? request;
    final client = MockClient((value) async {
      request = value;
      return http.Response('{}', 201);
    });
    final api = RoomApi(_api(client));

    await api.create(
      title: 'Coffee and travel',
      topic: 'Travel stories',
      targetLanguage: 'fr',
      nativeLanguage: 'en',
      maxStageSeats: 12,
    );

    expect(request!.method, 'POST');
    expect(request!.url.path, '/api/v1/voice-rooms');
    expect(jsonDecode(request!.body), {
      'title': 'Coffee and travel',
      'topic': 'Travel stories',
      'targetLanguage': 'fr',
      'nativeLanguage': 'en',
      'maxStageSeats': 12,
    });
    client.close();
  });
}
