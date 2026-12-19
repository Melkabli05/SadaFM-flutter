import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';

/// Visual identity only; eligibility, answers and scores remain server-owned.
SadaAccent activityAccent(String? code) => switch (code) {
  'HOT_SEAT' => SadaAccent.coral,
  'QUIZ_ROUND' => SadaAccent.lavender,
  'WORD_CHALLENGE' => SadaAccent.ocean,
  'TWO_TRUTHS' => SadaAccent.rose,
  'FINISH_SENTENCE' => SadaAccent.periwinkle,
  'POLL' => SadaAccent.amber,
  _ => SadaAccent.lavender,
};

IconData activityIcon(String? code) => switch (code) {
  'HOT_SEAT' => Icons.local_fire_department_outlined,
  'QUIZ_ROUND' => Icons.bolt_outlined,
  'WORD_CHALLENGE' => Icons.translate,
  'TWO_TRUTHS' => Icons.theater_comedy_outlined,
  'FINISH_SENTENCE' => Icons.auto_stories_outlined,
  'POLL' => Icons.poll_outlined,
  _ => Icons.interests_outlined,
};
