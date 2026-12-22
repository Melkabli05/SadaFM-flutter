import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_session_sheet.dart';

import 'dart:async';

import 'package:sadafm_mobile/design_system/loading_indicator.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/request_feedback.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/auth/presentation/providers/session_provider.dart';
import 'package:sadafm_mobile/features/people/models/member_page.dart';
import 'package:sadafm_mobile/features/people/presentation/providers/member_directory.dart';
import 'package:sadafm_mobile/l10n/language_labels.dart';

class RoomInviteSheet extends ConsumerStatefulWidget {
  const RoomInviteSheet({
    required this.myId,
    required this.onInvite,
    super.key,
  });

  final String myId;
  final Future<void> Function(String memberId) onInvite;

  @override
  ConsumerState<RoomInviteSheet> createState() => _RoomInviteSheetState();
}

class _RoomInviteSheetState extends ConsumerState<RoomInviteSheet> {
  final _search = TextEditingController();
  Timer? _debounce;
  String _query = '';
  String? _sendingId;
  Object? _inviteError;
  MemberSummary? _failedPerson;
  final _sentIds = <String>{};

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  void _searchFor(String value) {
    _debounce?.cancel();
    final next = value.trim();
    setState(() {
      _query = '';
      _inviteError = null;
      _failedPerson = null;
    });
    if (next.isEmpty) return;
    _debounce = Timer(const Duration(milliseconds: 300), () {
      if (mounted) setState(() => _query = next);
    });
  }

  Future<void> _invite(MemberSummary person) async {
    if (_sendingId != null || _sentIds.contains(person.id)) return;
    setState(() {
      _sendingId = person.id;
      _inviteError = null;
      _failedPerson = person;
    });
    try {
      await widget.onInvite(person.id);
      if (!mounted) return;
      setState(() {
        _sentIds.add(person.id);
        _inviteError = null;
        _failedPerson = null;
      });
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(context.l.roomInviteSent)));
    } catch (error) {
      if (mounted) setState(() => _inviteError = error);
    } finally {
      if (mounted) setState(() => _sendingId = null);
    }
  }

  MemberQuery get _memberQuery => (
    term: _query,
    list: 'search',
    spokenLanguage: null,
    learningLanguage: null,
    afterTime: null,
    afterId: null,
    page: 0,
  );

  Widget _searchResults(BuildContext context) {
    if (_query.isEmpty) {
      return EmptyContent(
        icon: Icons.person_search_outlined,
        text: context.l.roomInviteSearchPrompt,
      );
    }
    final query = _memberQuery;
    return ref
        .watch(memberPageProvider(query))
        .when(
          loading: () => const Center(
            child: SadaLoadingIndicator(showLabel: true, expressive: true),
          ),
          error: (error, _) => RequestFeedback(
            error,
            () => ref.invalidate(memberPageProvider(query)),
          ),
          data: (page) {
            final people = page.members
                .where((person) => person.id != widget.myId)
                .toList();
            if (people.isEmpty) {
              return EmptyContent(
                icon: Icons.person_search_outlined,
                text: context.l.noPeople,
              );
            }
            final imageOrigin = Uri.parse(
              ref.watch(configurationProvider).userOrigin,
            );
            return Column(
              spacing: Space.xxs,
              children: [
                for (final person in people)
                  _personTile(context, person, imageOrigin),
              ],
            );
          },
        );
  }

  Widget _personTile(
    BuildContext context,
    MemberSummary person,
    Uri imageOrigin,
  ) {
    final sent = _sentIds.contains(person.id);
    final busy = _sendingId == person.id;
    final Widget action = sent
        ? Semantics(
            label: context.l.roomInviteSent,
            excludeSemantics: true,
            child: SadaStatusCue(
              icon: Icons.check_circle_outline,
              label: context.l.roomInviteSubmittedShort,
              color: SadaAccent.positive.colors(context.colors).ink,
            ),
          )
        : FilledButton.tonal(
            onPressed: _sendingId == null ? () => _invite(person) : null,
            child: busy
                ? const SizedBox.square(
                    dimension: 24,
                    child: SadaLoadingIndicator(strokeWidth: 2),
                  )
                : Text(context.l.sendRoomInvite),
          );
    return Card.filled(
      color: context.colors.surfaceContainerLow,
      child: LayoutBuilder(
        builder: (context, bounds) {
          final stack =
              bounds.maxWidth < 280 ||
              SadaLayout.stacksForLargeText(context, at: 14);
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ListTile(
                titleAlignment: ListTileTitleAlignment.center,
                leading: PersonAvatar(
                  person.name,
                  imageUrl: person.avatarUrl,
                  imageOrigin: imageOrigin,
                ),
                title: Text(person.name, style: context.text.titleSmall),
                subtitle: Wrap(
                  spacing: Space.xs,
                  runSpacing: Space.xxs,
                  children: [
                    if (person.username.isNotEmpty)
                      Text(
                        '@${person.username}',
                        textDirection: TextDirection.ltr,
                      ),
                    Text(languageLabel(context, person.language)),
                  ],
                ),
                trailing: stack
                    ? null
                    : ConstrainedBox(
                        constraints: BoxConstraints(
                          maxWidth: bounds.maxWidth * .42,
                        ),
                        child: action,
                      ),
              ),
              if (stack)
                Padding(
                  padding: const EdgeInsetsDirectional.only(
                    end: Space.md,
                    bottom: Space.xs,
                  ),
                  child: Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: action,
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) => ConstrainedBox(
      constraints: BoxConstraints(maxHeight: bounds.maxHeight * .9),
      child: SafeArea(
        top: false,
        child: ListView(
          controller: roomSheetScrollController(context),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: EdgeInsets.fromLTRB(
            Space.md,
            Space.sm,
            Space.md,
            Space.md + MediaQuery.viewInsetsOf(context).bottom,
          ),
          shrinkWrap: true,
          children: [
            Row(
              children: [
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      context.l.inviteRoomTitle,
                      style: context.text.roomSheetTitle,
                    ),
                  ),
                ),
                if (roomSheetScrollController(context) == null)
                  IconButton(
                    tooltip: context.l.close,
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
              ],
            ),
            const SizedBox(height: Space.sm),
            // The installed SearchBar has no maxLength/inputFormatters.
            // Keep the native bounded TextField for this server query.
            TextField(
              controller: _search,
              maxLength: 50,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                labelText: context.l.search,
                prefixIcon: const Icon(Icons.search),
                counterText: _search.text.characters.length < 40 ? '' : null,
                suffixIcon: _search.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: context.l.clearSearch,
                        onPressed: () {
                          _search.clear();
                          _searchFor('');
                        },
                        icon: const Icon(Icons.clear),
                      ),
              ),
              onChanged: _searchFor,
            ),
            const SizedBox(height: Space.sm),
            if (_query.isEmpty && _search.text.trim().isNotEmpty)
              const LinearProgressIndicator()
            else ...[
              if (_inviteError != null && _failedPerson != null)
                RequestFeedback(_inviteError!, () => _invite(_failedPerson!)),
              _searchResults(context),
            ],
          ],
        ),
      ),
    ),
  );
}
