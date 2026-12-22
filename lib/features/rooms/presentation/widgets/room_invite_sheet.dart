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
          loading: () =>
              const Center(child: SadaLoadingIndicator(showLabel: true)),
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
            return ListView(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                for (final person in people)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: PersonAvatar(
                      person.name,
                      imageUrl: person.avatarUrl,
                      imageOrigin: imageOrigin,
                    ),
                    title: Text(person.name),
                    titleTextStyle: context.text.bodyMedium,
                    subtitleTextStyle: context.text.bodySmall,
                    subtitle: Text(
                      '@${person.username} · ${languageLabel(context, person.language)}',
                    ),
                    trailing: _sentIds.contains(person.id)
                        ? Icon(
                            Icons.check_circle_outline,
                            semanticLabel: context.l.roomInviteSent,
                          )
                        : _sendingId == person.id
                        ? const SizedBox.square(
                            dimension: 24,
                            child: SadaLoadingIndicator(strokeWidth: 2),
                          )
                        : TextButton(
                            onPressed: _sendingId == null
                                ? () => _invite(person)
                                : null,
                            child: Text(context.l.sendRoomInvite),
                          ),
                  ),
              ],
            );
          },
        );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, bounds) => ConstrainedBox(
        constraints: BoxConstraints(maxHeight: bounds.maxHeight * .9),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 8),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  context.l.inviteRoomTitle,
                  style: context.text.roomSheetTitle,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: Text(context.l.roomInviteHint),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: TextField(
                controller: _search,
                maxLength: 50,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  labelText: context.l.search,
                  prefixIcon: const Icon(Icons.search),
                ),
                onChanged: _searchFor,
              ),
            ),
            if (_query.isEmpty && _search.text.trim().isNotEmpty)
              const LinearProgressIndicator(),
            if (_inviteError != null && _failedPerson != null)
              RequestFeedback(_inviteError!, () => _invite(_failedPerson!)),
            Expanded(child: _searchResults(context)),
          ],
        ),
      ),
    );
  }
}
