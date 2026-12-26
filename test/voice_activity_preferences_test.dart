import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/core/network/api_client.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/features/auth/presentation/providers/session_provider.dart';
import 'package:sadafm_mobile/features/engagements/models/activity_topics.dart';
import 'package:sadafm_mobile/features/engagements/models/ready_quiz_pack.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/live_voice_provider.dart';
import 'package:sadafm_mobile/features/settings/presentation/providers/account_preferences.dart';
import 'package:sadafm_mobile/features/settings/presentation/widgets/account_preferences_form.dart';
import 'package:sadafm_mobile/l10n/app_localizations.dart';

void main() {
  test(
    'smart recommendations prioritize the room topic, then actual attendance',
    () {
      expect(
        recommendedActivityCode(
          'Grammar & vocabulary',
          speakers: 2,
          listeners: 15,
        ),
        'WORD_CHALLENGE',
      );
      expect(
        recommendedActivityCode('Daily life', speakers: 2, listeners: 15),
        'QUIZ_ROUND',
      );
      expect(
        recommendedActivityCode(
          'Daily life',
          speakers: 2,
          listeners: 15,
          quizAvailable: false,
        ),
        'POLL',
      );
      expect(
        recommendedActivityCode('Daily life', speakers: 4, listeners: 2),
        'FINISH_SENTENCE',
      );
      expect(
        recommendedActivityCode(
          'Daily life',
          speakers: 2,
          listeners: 15,
          hasRoomQuestion: true,
        ),
        'HOT_SEAT',
      );
      expect(roomHasAuthoredQuestion('What are you learning? '), isTrue);
      expect(roomHasAuthoredQuestion('كيف حالك؟'), isTrue);
      expect(roomHasAuthoredQuestion('Practice English'), isFalse);
      expect(storyTwistStarter('fr-FR'), 'Soudain, ');
      expect(storyTwistStarter('ar'), 'فجأة، ');
      expect(storyTwistStarter('de'), isNull);
    },
  );

  test('favorite topics reorder localized packs without dropping options', () {
    final catalog = ReadyQuizPack.forLanguage('ar-MA');
    final ranked = prioritizeActivityTopics(catalog, [
      'science',
      'future_topic',
      'food',
    ], (pack) => pack.preferenceCategory);
    expect(ranked.take(2).map((pack) => pack.id), [
      'everyday-science-ar',
      'food-around-world-ar',
    ]);
    expect(ranked, unorderedEquals(catalog));
    expect(
      prioritizeActivityTopics(catalog, [], (pack) => pack.preferenceCategory),
      catalog,
    );
  });

  test('unsupported preference fields remain unavailable', () {
    final prefs = AccountPreferences.fromJson({
      'theme': 'LIGHT',
      'uiLanguage': 'en',
      'notifications': {'stageHandRaiseVibration': 'yes'},
      'engagement': {'personalizationEnabled': false},
    }, null);
    expect(prefs.stageHandRaiseSound, isNull);
    expect(prefs.stageHandRaiseVibration, isNull);
    expect(prefs.engagement, isNull);
  });

  testWidgets('audio and haptic cues are independent local system calls', (
    tester,
  ) async {
    final methods = <String>[];
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      methods.add(call.method);
      if (call.method == 'HapticFeedback.vibrate') {
        throw PlatformException(code: 'unsupported');
      }
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );
    await playStageHandRaiseFeedback(sound: false, vibration: false);
    expect(methods, isEmpty);
    await playStageHandRaiseFeedback(sound: true, vibration: false);
    expect(methods, ['SystemSound.play']);
    await playStageHandRaiseFeedback(sound: false, vibration: true);
    expect(methods, ['SystemSound.play', 'HapticFeedback.vibrate']);
  });

  testWidgets('compartmentalized voice and activity patches at 320 dp RTL', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 640);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    final writes = <Object?>[];
    final engagement = <String, Object>{
      'personalizationEnabled': false,
      'preferredCategories': ['food'],
    };
    final notification = <String, Object>{
      'stageHandRaiseSound': true,
      'stageHandRaiseVibration': false,
    };
    final client = MockClient((r) async {
      expect(r.url.path, '/api/v1/users/me/preferences');
      if (r.method == 'PATCH') {
        final data = jsonDecode(r.body) as Map<String, dynamic>;
        writes.add(data);
        if (data['notifications'] case final Map<String, dynamic> delta) {
          notification.addAll(delta.cast());
        }
        if (data['engagement'] case final Map<String, dynamic> delta) {
          engagement.addAll(delta.cast());
        }
      } else {
        expect(r.method, 'GET');
      }
      return http.Response(
        jsonEncode({
          'theme': 'DARK',
          'uiLanguage': 'ar',
          'notifications': notification,
          'engagement': engagement,
        }),
        200,
      );
    });
    addTearDown(client.close);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          userClientProvider.overrideWithValue(
            ApiClient(
              origin: Uri.https('users.test'),
              client: client,
              accessToken: () async => 'fixture',
            ),
          ),
        ],
        child: MaterialApp(
          locale: const Locale('ar'),
          theme: SadaTheme.dark,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(1.7)),
            child: child!,
          ),
          home: Scaffold(
            body: SingleChildScrollView(
              child: Consumer(
                builder: (context, ref, _) {
                  final preferences = ref
                      .watch(accountPreferencesProvider)
                      .asData
                      ?.value;
                  if (preferences == null) return const SizedBox.shrink();
                  final topics = ref.watch(preferredActivityTopicsProvider);
                  return Column(
                    children: [
                      AccountPreferencesForm(
                        preferences: preferences,
                        isSaving: false,
                        onUpdate: ref
                            .read(accountPreferencesProvider.notifier)
                            .savePreferences,
                        onOpenBlocked: () {},
                      ),
                      Text('confirmed: ${topics.join(',')}'),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    Future<void> tap(Finder item) async {
      await tester.ensureVisible(item);
      await tester.pumpAndSettle();
      await tester.tap(item);
      await tester.pumpAndSettle();
    }

    final strings = AppLocalizations.of(
      tester.element(find.byType(AccountPreferencesForm)),
    )!;
    final voice = find.text(strings.settingsVoice);
    final activities = find.text(strings.settingsActivities);
    await tap(voice);
    await tap(find.text(strings.settingsHandRaiseSound));
    await tap(voice);
    await tap(activities);
    final toggle = find.text(strings.settingsActivityPersonalization);
    expect(find.byType(FilterChip), findsNothing);
    expect(find.text('confirmed: '), findsOneWidget);
    await tap(toggle);
    final food = find.byKey(const ValueKey('activity-topic-food'));
    final science = find.byKey(const ValueKey('activity-topic-science'));
    expect(tester.widget<FilterChip>(food).selected, true);
    expect(find.text('confirmed: food'), findsOneWidget);
    await tap(science);
    expect(find.text('confirmed: food,science'), findsOneWidget);
    await tap(toggle);
    expect(find.byType(FilterChip), findsNothing);
    expect(find.text('confirmed: '), findsOneWidget);
    expect(engagement['preferredCategories'], ['food', 'science']);
    expect(writes, [
      {
        'notifications': {'stageHandRaiseSound': false},
      },
      {
        'engagement': {'personalizationEnabled': true},
      },
      {
        'engagement': {
          'preferredCategories': ['food', 'science'],
        },
      },
      {
        'engagement': {'personalizationEnabled': false},
      },
    ]);
    expect(tester.takeException(), isNull);
  });
}
