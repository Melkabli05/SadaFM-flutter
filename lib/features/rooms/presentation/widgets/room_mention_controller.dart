import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/features/rooms/models/joined_room.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_comment_input.dart';

const roomMentionLimit = 10;
typedef RoomMentionQuery = ({int start, int end, String query});

final _mentionPrefix = RegExp(
  r'(^|[\s(\[{])@([\p{L}\p{M}\p{N}_.-]*)$',
  unicode: true,
);
final _mentionSuffix = RegExp(
  r'^(?:[\p{L}\p{M}\p{N}_]|[.-](?=[\p{L}\p{M}\p{N}_]))*',
  unicode: true,
);
final _separator = RegExp(r'^[\s\p{P}]', unicode: true);
final _whitespace = RegExp(r'^\s');
final _spaceAtEnd = RegExp(r'\s$');

/// The service uses UTF-16 offsets. Only picking a roster member creates a
/// mention; plain typed @text remains ordinary text.
class RoomMentionController extends TextEditingController {
  RoomMentionController({
    super.text,
    List<RoomCommentMention> mentions = const [],
  }) : _mentions = List.unmodifiable(mentions);

  List<RoomCommentMention> _mentions;
  List<RoomCommentMention> get mentions => _mentions;

  RoomMentionQuery? get activeMention {
    final current = value;
    if (!current.selection.isValid ||
        !current.selection.isCollapsed ||
        (current.isComposingRangeValid && !current.composing.isCollapsed)) {
      return null;
    }
    final cursor = current.selection.extentOffset;
    if (cursor > text.length) return null;
    final match = _mentionPrefix.firstMatch(text.substring(0, cursor));
    if (match == null) return null;
    final start = match.start + match.group(1)!.length;
    if (_mentions.any((m) => m.offset == start)) return null;
    final after = _mentionSuffix.firstMatch(text.substring(cursor))!;
    return (start: start, end: cursor + after.end, query: match.group(2)!);
  }

  @override
  set value(TextEditingValue next) {
    final before = super.value.text;
    if (next.text != before && _mentions.isNotEmpty) {
      var start = 0;
      while (start < before.length &&
          start < next.text.length &&
          before.codeUnitAt(start) == next.text.codeUnitAt(start)) {
        start++;
      }
      var oldEnd = before.length;
      var newEnd = next.text.length;
      while (oldEnd > start &&
          newEnd > start &&
          before.codeUnitAt(oldEnd - 1) == next.text.codeUnitAt(newEnd - 1)) {
        oldEnd--;
        newEnd--;
      }
      _mentions = List.unmodifiable(_rebase(start, oldEnd, newEnd - oldEnd));
    }
    super.value = next;
  }

  Iterable<RoomCommentMention> _rebase(int start, int end, int delta) sync* {
    for (final mention in _mentions) {
      if (mention.offset + mention.length <= start) {
        yield mention;
      } else if (mention.offset >= end) {
        yield _shift(mention, delta);
      }
    }
  }

  void startMention() {
    if (activeMention != null ||
        (value.isComposingRangeValid && !value.composing.isCollapsed)) {
      return;
    }
    var start = selection.isValid ? selection.start : text.length;
    var end = selection.isValid ? selection.end : text.length;
    if (start == end) {
      for (final mention in _mentions) {
        if (start >= mention.offset &&
            start < mention.offset + mention.length) {
          start = end = mention.offset + mention.length;
          break;
        }
      }
    }
    final prefix = start == 0 || _spaceAtEnd.hasMatch(text.substring(0, start))
        ? ''
        : ' ';
    final next = text.replaceRange(start, end, '$prefix@');
    if (next.characters.length > roomCommentLimit) return;
    value = TextEditingValue(
      text: next,
      selection: TextSelection.collapsed(offset: start + prefix.length + 1),
    );
  }

  bool selectMention(RoomSpeaker person) {
    final active = activeMention;
    final name = roomMentionName(person);
    if (active == null ||
        name.isEmpty ||
        _mentions.length >= roomMentionLimit) {
      return false;
    }
    final tag = '@$name';
    final rest = text.substring(active.end);
    final separator = _separator.hasMatch(rest) ? '' : ' ';
    final replacement = '$tag$separator';
    final next = text.replaceRange(active.start, active.end, replacement);
    if (next.characters.length > roomCommentLimit) return false;
    _mentions = List.unmodifiable(
      [
        ..._rebase(
          active.start,
          active.end,
          replacement.length - (active.end - active.start),
        ),
        RoomCommentMention(
          userId: person.id,
          offset: active.start,
          length: tag.length,
          username: person.username,
          displayName: person.name,
        ),
      ]..sort((a, b) => a.offset.compareTo(b.offset)),
    );
    super.value = TextEditingValue(
      text: next,
      selection: TextSelection.collapsed(
        offset:
            active.start +
            replacement.length +
            (_whitespace.hasMatch(rest) ? 1 : 0),
      ),
    );
    return true;
  }

  List<RoomCommentMention> get mentionsForTrimmedText {
    final leading = text.length - text.trimLeft().length;
    final end = text.trimRight().length;
    return [
      for (final m in _mentions)
        if (m.offset >= leading && m.offset + m.length <= end)
          _shift(m, -leading),
    ];
  }
}

RoomCommentMention _shift(RoomCommentMention m, int delta) =>
    RoomCommentMention(
      userId: m.userId,
      offset: m.offset + delta,
      length: m.length,
      username: m.username,
      displayName: m.displayName,
    );

String roomMentionName(RoomSpeaker person) {
  final handle = person.username?.trim();
  return handle != null && handle.isNotEmpty
      ? handle
      : person.name?.trim() ?? '';
}
