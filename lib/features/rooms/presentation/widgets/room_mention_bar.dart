import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/rooms/models/joined_room.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_mention_controller.dart';

class RoomMentionButton extends StatelessWidget {
  const RoomMentionButton({
    required this.controller,
    required this.focusNode,
    super.key,
  });

  final RoomMentionController controller;
  final FocusNode focusNode;

  @override
  Widget build(BuildContext context) => IconButton(
    key: const ValueKey('room-mention-button'),
    tooltip: context.l.roomMentionParticipant,
    onPressed: () {
      controller.startMention();
      focusNode.requestFocus();
    },
    constraints: const BoxConstraints.tightFor(
      width: Space.xxxxl,
      height: Space.xxxxl,
    ),
    icon: const Icon(Icons.alternate_email_rounded, size: 20),
  );
}

typedef RoomMentionSearch = Future<RoomAudiencePage> Function(
  String query,
  String? cursor,
);

/// Search text is primary; context breaks ties in the known room roster.
List<RoomSpeaker> rankRoomMentions({
  required Iterable<RoomSpeaker> roster,
  required String myId,
  required String query,
  String? replyAuthorId,
  Iterable<String> recentAuthors = const [],
}) {
  final term = query.toLowerCase();
  final recency = <String, int>{};
  for (final author in recentAuthors) {
    recency.putIfAbsent(author, () => recency.length);
  }
  final seen = {myId};
  final scored = <({RoomSpeaker person, int match, int context, int order})>[];
  for (final person in roster) {
    if (roomMentionName(person).isEmpty || !seen.add(person.id)) continue;
    final name = person.name?.trim().toLowerCase() ?? '';
    final handle = person.username?.trim().toLowerCase() ?? '';
    final int match;
    if (term.isEmpty || name == term || handle == term) {
      match = 0;
    } else if (name.startsWith(term) || handle.startsWith(term)) {
      match = 1;
    } else if (name
        .split(RegExp(r'\s+'))
        .any((word) => word.startsWith(term))) {
      match = 2;
    } else if (name.contains(term) || handle.contains(term)) {
      match = 3;
    } else {
      continue;
    }
    scored.add((
      person: person,
      match: match,
      context: person.id == replyAuthorId
          ? -1
          : recency[person.id] ?? recency.length,
      order: scored.length,
    ));
  }
  scored.sort((a, b) {
    final text = a.match.compareTo(b.match);
    if (text != 0) return text;
    final context = a.context.compareTo(b.context);
    return context == 0 ? a.order.compareTo(b.order) : context;
  });
  return scored.map((entry) => entry.person).toList();
}

/// Only room-scoped suggestions, with an optional server search for large rooms.
class RoomMentionBar extends StatefulWidget {
  const RoomMentionBar({
    required this.controller,
    required this.focusNode,
    required this.participants,
    required this.myId,
    this.imageOrigin,
    this.replyAuthorId,
    this.recentAuthors = const [],
    this.onSearch,
    this.onBrowseListeners,
    super.key,
  });

  final RoomMentionController controller;
  final FocusNode focusNode;
  final List<RoomSpeaker> participants;
  final String myId;
  final Uri? imageOrigin;
  final String? replyAuthorId;
  final Iterable<String> recentAuthors;
  final RoomMentionSearch? onSearch;
  final VoidCallback? onBrowseListeners;

  @override
  State<RoomMentionBar> createState() => _RoomMentionBarState();
}

class _RoomMentionBarState extends State<RoomMentionBar> {
  final _choicesFocus = FocusNode(
    debugLabel: 'Room mention choices',
    skipTraversal: true,
    canRequestFocus: false,
  );

  Timer? _debounce;
  String? _query;
  String? _nextCursor;
  bool _searching = false;
  bool _searchUnsupported = false;
  final _found = <RoomSpeaker>[];
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    _attach();
    _choicesFocus.addListener(_onInput);
    _updateQuery();
  }

  void _attach() {
    widget.controller.addListener(_onInput);
    widget.focusNode.addListener(_onInput);
  }

  void _detach(RoomMentionBar bar) {
    bar.controller.removeListener(_onInput);
    bar.focusNode.removeListener(_onInput);
  }

  @override
  void didUpdateWidget(RoomMentionBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller ||
        oldWidget.focusNode != widget.focusNode) {
      _detach(oldWidget);
      _attach();
    }
    if ((oldWidget.onSearch == null) != (widget.onSearch == null)) {
      _updateQuery();
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _detach(widget);
    _choicesFocus.dispose();
    super.dispose();
  }

  RoomMentionQuery? get _active =>
      (widget.focusNode.hasFocus || _choicesFocus.hasFocus)
      ? widget.controller.activeMention
      : null;

  void _onInput() => setState(_updateQuery);

  void _updateQuery() {
    final term = _active?.query.toLowerCase();
    final query =
        term != null &&
            term.length >= 2 &&
            term.length <= 64 &&
            widget.controller.mentions.length < roomMentionLimit &&
            !_searchUnsupported &&
            widget.onSearch != null
        ? term
        : null;
    if (_query == query) return;
    _query = query;
    _debounce?.cancel();
    _generation++;
    _nextCursor = null;
    _found.clear();
    _searching = query != null;
    if (query != null) {
      _debounce = Timer(const Duration(milliseconds: 260), _loadMatches);
    }
  }

  Future<void> _loadMatches([String? cursor]) async {
    final query = _query;
    final search = widget.onSearch;
    if (query == null || search == null) return;
    final generation = _generation;
    if (cursor != null) setState(() => _searching = true);
    try {
      final page = await search(query, cursor);
      if (!mounted || generation != _generation) return;
      setState(() {
        // Older services ignore the query. Never treat their browse cursor
        // or unfiltered rows as search results.
        if (!page.searchApplied) {
          _searchUnsupported = true;
          _nextCursor = null;
          return;
        }
        _found.addAll(page.audiencePreview);
        _nextCursor = page.hasMoreAudience && page.nextCursor != cursor
            ? page.nextCursor
            : null;
      });
    } catch (_) {
      // Keep local suggestions and the explicit audience browse path usable.
      if (mounted && generation == _generation && cursor == null) {
        setState(() => _nextCursor = null);
      }
    } finally {
      if (mounted && generation == _generation) {
        setState(() => _searching = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final active = _active;
    if (active == null) return const SizedBox.shrink();
    if (widget.controller.mentions.length >= roomMentionLimit) {
      return Semantics(
        liveRegion: true,
        child: Text(context.l.roomMentionLimit, style: context.text.bodySmall),
      );
    }
    // Server search may have fresher labels/handles than the preview.
    final people = {
      for (final person in widget.participants) person.id: person,
      for (final person in _found) person.id: person,
    };
    final matches = rankRoomMentions(
      roster: people.values,
      myId: widget.myId,
      query: active.query,
      replyAuthorId: widget.replyAuthorId,
      recentAuthors: widget.recentAuthors,
    );
    final labels = <String, int>{};
    for (final person in people.values) {
      if (person.id == widget.myId) continue;
      final label = _label(person).toLowerCase();
      labels.update(label, (count) => count + 1, ifAbsent: () => 1);
    }
    final canBrowse = widget.onBrowseListeners != null;
    if (matches.isEmpty && !canBrowse && !_searching) {
      return Text(
        context.l.roomMentionNoMatches,
        style: context.text.bodySmall,
      );
    }
    return Focus(
      focusNode: _choicesFocus,
      child: TextFieldTapRegion(
        child: Padding(
          padding: const EdgeInsets.only(bottom: Space.xs),
          child: Semantics(
            container: true,
            label: context.l.roomMentionParticipant,
            child: SingleChildScrollView(
              key: ValueKey(('room-mention-suggestions', active.query)),
              scrollDirection: Axis.horizontal,
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.manual,
              child: Row(
                spacing: Space.xs,
                children: [
                  for (final person in matches)
                    TextButton(
                      key: ValueKey('room-mention-choice-${person.id}'),
                      style: TextButton.styleFrom(
                        minimumSize: const Size.square(Space.xxxxl),
                        backgroundColor: context.colors.primaryContainer,
                        foregroundColor: context.colors.onPrimaryContainer,
                      ).copyWith(shape: SadaShapes.press(context)),
                      onPressed: () {
                        if (widget.controller.selectMention(person)) {
                          widget.focusNode.requestFocus();
                        }
                      },
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        spacing: Space.xs,
                        children: [
                          ExcludeSemantics(
                            child: PersonAvatar(
                              _label(person),
                              radius: 11,
                              imageUrl: person.avatarUrl,
                              imageOrigin: widget.imageOrigin,
                            ),
                          ),
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 152),
                            child: _choiceLabel(context, person, labels),
                          ),
                        ],
                      ),
                    ),
                  if (_searching)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: Space.sm),
                      child: SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          semanticsLabel: context.l.roomMentionSearching,
                        ),
                      ),
                    )
                  else if (_nextCursor case final cursor?)
                    TextButton(
                      onPressed: () => _loadMatches(cursor),
                      child: Text(context.l.roomMentionMoreMatches),
                    ),
                  if (canBrowse)
                    TextButton(
                      style: TextButton.styleFrom(
                        minimumSize: const Size.square(Space.xxxxl),
                      ),
                      onPressed: widget.onBrowseListeners,
                      child: Text(context.l.roomMentionMoreListeners),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _label(RoomSpeaker person) => person.name?.trim().isNotEmpty == true
      ? person.name!.trim()
      : roomMentionName(person);

  Widget _choiceLabel(
    BuildContext context,
    RoomSpeaker person,
    Map<String, int> labels,
  ) {
    final label = _label(person);
    final handle = person.username?.trim();
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
        if ((labels[label.toLowerCase()] ?? 0) > 1 &&
            handle != null &&
            handle.isNotEmpty)
          Text(
            '@$handle',
            style: context.text.labelSmall,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
      ],
    );
  }
}
