import 'package:flutter/material.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';

String languageLabel(BuildContext c, String code) => switch (code) {
  'ar' => c.l.arabic,
  'fr' => c.l.french,
  _ => c.l.english,
};
String levelLabel(BuildContext c, String level) => switch (level) {
  'beginner' => c.l.beginner,
  'advanced' => c.l.advanced,
  _ => c.l.intermediate,
};
