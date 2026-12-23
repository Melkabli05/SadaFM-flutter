import 'package:flutter_test/flutter_test.dart';
import 'package:sadafm_mobile/features/engagements/models/activity_story.dart';

void main() {
  final fixture = <String, dynamic>{
    'type': 'FINISH_SENTENCE',
    'status': 'COMPLETED',
    'authorId': 'starter',
    'prompt': 'A secret opening',
    'storyConsents': {
      'named': 'INCLUDE_NAME',
      'anon': 'ANONYMOUS',
      'private': 'EXCLUDE',
      'bad': 'UNKNOWN',
    },
    'storyLines': [
      {'userId': 'named', 'author': 'Nora', 'text': 'The sun came out.'},
      {'userId': 'anon', 'author': 'Secret person', 'text': 'A bird landed.'},
      {
        'userId': 'private',
        'author': 'Private person',
        'text': 'Private sentence',
      },
      {
        'userId': 'pending',
        'author': 'Pending person',
        'text': 'Unanswered sentence',
      },
      {'userId': 'bad', 'author': 'Bad value', 'text': 'Unknown permission'},
      {'author': 'Nora', 'text': 'No stable identity'},
    ],
  };

  test('shared completed text excludes every unconfirmed or private line', () {
    final model = ActivityStory(fixture);
    expect(model.sharedText(), 'Nora: The sun came out.\nA bird landed.');
    expect(model.isContributor('starter'), isTrue);
    expect(model.isContributor('anon'), isTrue);
    expect(model.isContributor('viewer'), isFalse);
    expect(model.consentOf('pending'), isNull);
  });

  test(
    'starter requires consent, anonymous names omitted and active copy blocked',
    () {
      final consent = {
        ...fixture['storyConsents'] as Map,
        'starter': 'ANONYMOUS',
      };
      expect(
        ActivityStory({...fixture, 'storyConsents': consent}).sharedText(),
        startsWith('A secret opening\n'),
      );
      expect(
        ActivityStory({...fixture, 'status': 'ACTIVE'}).sharedText(),
        isEmpty,
      );
      expect(
        ActivityStory({...fixture, 'storyConsents': {}}).sharedText(),
        isEmpty,
      );
    },
  );
}
