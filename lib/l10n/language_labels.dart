import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';

String languageLabel(BuildContext c, String code) => switch (code) {
  'ar' => c.l.arabic,
  'fr' => c.l.french,
  'en' => c.l.english,
  _ => code,
};
String levelLabel(BuildContext c, String level) => switch (level) {
  'beginner' => c.l.beginner,
  'advanced' => c.l.advanced,
  _ => c.l.intermediate,
};
