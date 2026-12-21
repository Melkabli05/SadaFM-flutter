import 'package:intl/intl.dart' show Bidi;
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/rooms/models/joined_room.dart';

class RoomMentionText extends StatelessWidget {
  const RoomMentionText({
    required this.text,
    required this.mentions,
    this.viewerId,
    super.key,
  });

  final String text;
  final List<RoomCommentMention> mentions;
  final String? viewerId;

  @override
  Widget build(BuildContext context) {
    final direction = Bidi.detectRtlDirectionality(text)
        ? TextDirection.rtl
        : TextDirection.ltr;
    if (mentions.isEmpty) {
      return Text(
        text,
        textDirection: direction,
        style: context.text.bodyMedium,
      );
    }
    final sorted = [...mentions]..sort((a, b) => a.offset.compareTo(b.offset));
    final spans = <TextSpan>[];
    var cursor = 0;
    for (final mention in sorted) {
      final start = mention.offset;
      final end = start + mention.length;
      if (start < cursor ||
          end > text.length ||
          start >= end ||
          start >= text.length ||
          text[start] != '@') {
        continue;
      }
      final isMe = mention.userId == viewerId;
      spans.add(TextSpan(text: text.substring(cursor, start)));
      spans.add(
        TextSpan(
          text: text.substring(start, end),
          style: TextStyle(
            color: isMe
                ? context.colors.onPrimaryContainer
                : context.colors.primary,
            backgroundColor: isMe ? context.colors.primaryContainer : null,
            fontWeight: FontWeight.w600,
          ),
        ),
      );
      cursor = end;
    }
    spans.add(TextSpan(text: text.substring(cursor)));
    return Text.rich(
      TextSpan(children: spans),
      style: context.text.bodyMedium,
      textDirection: direction,
    );
  }
}
