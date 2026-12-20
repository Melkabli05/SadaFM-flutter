import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';

const defaultRoomTopic = 'Just chatting';

const roomTopicOptions = [
  'Just chatting',
  'Daily life',
  'Travel & culture',
  'Food & cooking',
  'Movies & books',
  'Music & hobbies',
  'Pronunciation',
  'Grammar & vocabulary',
  'Work & study',
  'News & ideas',
];

(IconData, SadaAccent) roomTopicStyle(String topic) => switch (topic.trim()) {
  'Just chatting' => (Icons.chat_bubble_outline, SadaAccent.ocean),
  'Daily life' => (Icons.wb_sunny_outlined, SadaAccent.amber),
  'Travel & culture' => (Icons.flight_takeoff_outlined, SadaAccent.dailyBlue),
  'Food & cooking' => (Icons.restaurant_outlined, SadaAccent.coral),
  'Movies & books' => (Icons.menu_book_outlined, SadaAccent.lavender),
  'Music & hobbies' => (Icons.music_note_outlined, SadaAccent.rose),
  'Pronunciation' => (Icons.record_voice_over_outlined, SadaAccent.positive),
  'Grammar & vocabulary' => (Icons.translate_outlined, SadaAccent.periwinkle),
  'Work & study' => (Icons.school_outlined, SadaAccent.ocean),
  'News & ideas' => (Icons.lightbulb_outline, SadaAccent.amber),
  _ => (Icons.forum_outlined, SadaAccent.ocean),
};

bool isPresetRoomTopic(String topic) => roomTopicOptions.contains(topic.trim());
