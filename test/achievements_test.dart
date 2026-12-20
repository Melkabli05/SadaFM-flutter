import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/core/network/api_client.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/features/achievements/presentation/screens/earned_badges_screen.dart';
import 'package:sadafm_mobile/features/auth/presentation/providers/session_provider.dart';
import 'package:sadafm_mobile/l10n/app_localizations.dart';

void main() {
  testWidgets('achievement summary and category filters use server progress', (
    tester,
  ) async {
    final api = ApiClient(
      origin: Uri.https('rooms.test'),
      client: MockClient((request) async {
        expect(request.method, 'GET');
        expect(request.url.path, '/api/v1/engagement-gamification/me');
        return http.Response(jsonEncode(_progress), 200);
      }),
      accessToken: () async => 'token',
    );
    addTearDown(api.client.close);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [roomClientProvider.overrideWith((ref) => api)],
        child: MaterialApp(
          theme: SadaTheme.light,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const EarnedBadgesScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Your progress'), findsOneWidget);
    expect(find.text('1 of 2 earned'), findsOneWidget);
    expect(find.text('Practice so far'), findsOneWidget);
    expect(
      tester
          .widget<CircularProgressIndicator>(
            find.byType(CircularProgressIndicator),
          )
          .value,
      .5,
    );
    expect(find.text('140'), findsOneWidget);
    expect(find.text('Word Wonder'), findsOneWidget);
    expect(find.text('Quiz streak'), findsOneWidget);

    await tester.tap(
      find.descendant(
        of: find.byType(SegmentedButton<String>),
        matching: find.text('Words'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Word Wonder'), findsOneWidget);
    expect(find.text('Quiz streak'), findsNothing);

    await tester.tap(
      find.descendant(
        of: find.byType(SegmentedButton<String>),
        matching: find.text('Room'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Word Wonder'), findsNothing);
    expect(find.text('Quiz streak'), findsOneWidget);
    final quiz = find.text('Quiz streak');
    await tester.ensureVisible(quiz);
    await tester.tap(quiz);
    await tester.pumpAndSettle();
    final detail = find.byType(BottomSheet);
    expect(
      find.descendant(
        of: detail,
        matching: find.text('Answer 3 quiz rounds right in a row.'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(of: detail, matching: find.text('2 of 3')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });
}

const _progress = {
  'totalPoints': 140,
  'wordSolvesCount': 3,
  'wordFirstSolvesCount': 1,
  'wordCurrentStreak': 2,
  'wordBestStreak': 3,
  'wordPointsTotal': 50,
  'quizCorrectCount': 4,
  'quizCurrentStreak': 1,
  'quizBestStreak': 2,
  'truthsSpottedCount': 0,
  'truthsBluffWinsCount': 0,
  'hotSeatTurnsCount': 1,
  'activitiesParticipatedCount': 2,
  'pollsVotedCount': 1,
  'storyLinesCount': 0,
  'activeDaysCount': 2,
  'currentDayStreak': 1,
  'longestDayStreak': 2,
  'updatedAt': 0,
  'summary': {
    'unlockedCount': 1,
    'totalCount': 2,
    'wordSolvesCount': 3,
    'wordBestStreak': 3,
    'wordCurrentStreak': 2,
    'wordPointsTotal': 50,
    'quizCorrectCount': 4,
    'quizBestStreak': 2,
    'truthsSpottedCount': 0,
    'hotSeatTurnsCount': 1,
    'activeDaysCount': 2,
    'currentDayStreak': 1,
    'totalActionsCount': 4,
  },
  'badges': [
    {
      'id': 'first_word_solve',
      'title': 'Word Wonder',
      'description': 'Solve 1 word clue.',
      'category': 'word_clues',
      'categoryLabel': 'Words',
      'icon': 'spellcheck',
      'unlocked': true,
      'current': 1,
      'target': 1,
      'progressPercent': 100,
      'progressLabel': 'Earned',
    },
    {
      'id': 'quiz_streak_3',
      'title': 'Quiz streak',
      'description': 'Answer 3 quiz rounds right in a row.',
      'category': 'consistency',
      'categoryLabel': 'Room',
      'icon': 'quiz',
      'unlocked': false,
      'current': 2,
      'target': 3,
      'progressPercent': 67,
      'progressLabel': '2/3',
    },
  ],
};
