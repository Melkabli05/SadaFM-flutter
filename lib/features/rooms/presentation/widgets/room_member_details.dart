import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/rooms/models/joined_room.dart';
import 'package:sadafm_mobile/l10n/language_labels.dart';

Text? roomMemberNativeLanguageSubtitle(
  BuildContext context,
  RoomSpeaker member,
) {
  final language = member.nativeLanguage;
  if (language == null) return null;
  return Text(context.l.memberNativeLanguage(languageLabel(context, language)));
}
