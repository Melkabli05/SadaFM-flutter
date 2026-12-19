import 'package:material_ui/material_ui.dart';

IconData achievementIcon(String name) => switch (name) {
  'spellcheck' => Icons.spellcheck,
  'bolt' => Icons.bolt,
  'trending_up' => Icons.trending_up,
  'menu_book' => Icons.menu_book,
  'quiz' => Icons.quiz,
  'psychology' => Icons.psychology,
  'forum' => Icons.forum,
  'how_to_vote' => Icons.how_to_vote,
  'edit_note' => Icons.edit_note,
  'calendar_month' => Icons.calendar_month,
  _ => Icons.workspace_premium,
};
