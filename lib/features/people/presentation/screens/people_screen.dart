import 'package:sadafm_mobile/features/chats/models/dm_models.dart';
import 'package:sadafm_mobile/features/chats/presentation/providers/chat_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/connections/presentation/providers/connections_provider.dart';
import 'package:sadafm_mobile/features/people/presentation/widgets/people_identity_row.dart';
import 'package:sadafm_mobile/features/people/presentation/widgets/people_browse_header.dart';
import 'package:sadafm_mobile/features/people/presentation/widgets/member_directory_filter_sheet.dart';
import 'package:sadafm_mobile/features/people/data/demo_people.dart';
import 'package:sadafm_mobile/features/people/models/person.dart';
import 'package:sadafm_mobile/features/rooms/data/demo_avatars.dart';
import 'package:sadafm_mobile/features/rooms/models/room.dart';
import 'package:sadafm_mobile/l10n/language_labels.dart';

class PeopleScreen extends ConsumerStatefulWidget {
  const PeopleScreen({super.key});
  @override
  ConsumerState<PeopleScreen> createState() => _PeopleScreenState();
}

class _PeopleScreenState extends ConsumerState<PeopleScreen> {
  final _searchController = TextEditingController();
  String _view = 'for-you';
  String _exploreDraft = '';
  String? _spokenFilter, _learningFilter;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _search(String value) {
    final bounded = value.characters.take(50).toString();
    if (bounded != value) {
      _searchController.value = TextEditingValue(
        text: bounded,
        selection: TextSelection.collapsed(offset: bounded.length),
      );
    }
    setState(() {
      if (bounded.trim().isNotEmpty) _view = 'explore';
      if (_view == 'explore') _exploreDraft = bounded;
    });
  }

  void _selectView(String view) {
    if (_view == view) return;
    if (_view == 'explore') _exploreDraft = _searchController.text;
    setState(() {
      _view = view;
      final text = view == 'explore' ? _exploreDraft : '';
      _searchController.value = TextEditingValue(
        text: text,
        selection: TextSelection.collapsed(offset: text.length),
      );
    });
  }

  Future<void> _openFilters(
    List<LanguageOption> spokenOptions,
    List<LanguageOption> learningOptions,
  ) async {
    final selection = await showPeopleFilters(
      context,
      spokenOptions: spokenOptions,
      learningOptions: learningOptions,
      spokenLanguage: _spokenFilter,
      learningLanguage: _learningFilter,
    );
    if (!mounted || selection == null) return;
    setState(() {
      _spokenFilter = selection.spokenLanguage;
      _learningFilter = selection.learningLanguage;
    });
  }

  @override
  Widget build(BuildContext context) {
    final blocks = ref.watch(blocksProvider);
    final chats = ref.watch(chatProvider.select((state) => state.messages));
    final spokenOptions = [
      for (final code in {for (final p in demoPeople) p.language})
        (code: code, label: languageLabel(context, code)),
    ];
    final learningOptions = [
      for (final code in {
        for (final meta in demoPersonMeta.values) meta.learning,
      })
        (code: code, label: languageLabel(context, code)),
    ];
    final query = _searchController.text.trim().toLowerCase();
    final visible = demoPeople.where((p) {
      if (blocks.contains(p.id)) return false;
      if (query.isNotEmpty) {
        if (query.characters.length < 2) return false;
        if (!p.name.toLowerCase().contains(query) &&
            !'@${p.id}'.toLowerCase().contains(query)) {
          return false;
        }
      }
      return (_spokenFilter == null || p.language == _spokenFilter) &&
          (_learningFilter == null ||
              demoPersonMeta[p.id]?.learning == _learningFilter);
    }).toList();

    return Scaffold(
      body: Semantics(
        label: context.l.people,
        namesRoute: true,
        explicitChildNodes: true,
        child: SafeArea(
          bottom: false,
          child: LayoutBuilder(
            builder: (context, bounds) {
              final contentWidth =
                  bounds.maxWidth - 2 * SadaLayout.pageInset(bounds.maxWidth);
              final columns = PeopleDirectoryLayout.columns(
                context,
                contentWidth,
                forYou: _view == 'for-you',
              );
              Widget personCard(int index) {
                final person = visible[index];
                return _personCard(
                  person,
                  index: index,
                  count: visible.length,
                  columns: columns,
                  hasChat: chats[person.id]?.isNotEmpty == true,
                );
              }

              return PageBody(
                topPadding: Space.sm,
                children: [
                  PeopleBrowseHeader(
                    view: _view,
                    searchController: _searchController,
                    spokenOptions: spokenOptions,
                    learningOptions: learningOptions,
                    spokenLanguage: _spokenFilter,
                    learningLanguage: _learningFilter,
                    onSearch: _search,
                    onClearSearch: () {
                      _searchController.clear();
                      _search('');
                    },
                    onSelectView: _selectView,
                    onSearchAll: _clearFilters,
                    onOpenFilters: () =>
                        _openFilters(spokenOptions, learningOptions),
                    onSelectSpokenLanguage: (value) =>
                        setState(() => _spokenFilter = value),
                    onRemoveSpokenFilter: () =>
                        setState(() => _spokenFilter = null),
                    onRemoveLearningFilter: () =>
                        setState(() => _learningFilter = null),
                  ),
                  const SizedBox(height: Space.sm),
                  const DemoNote(),
                  const SizedBox(height: Space.md),
                  if (visible.isEmpty)
                    EmptyContent(
                      icon: Icons.search_off,
                      text: query.isNotEmpty
                          ? query.characters.length < 2
                                ? context.l.enterTwoCharactersToSearch
                                : _hasFilters
                                ? context.l.noPartnersMatchFilters
                                : context.l.noPeopleFoundTryShorter
                          : _spokenFilter != null || _learningFilter != null
                          ? context.l.noPartnersMatchFilters
                          : context.l.noPeople,
                      action: query.isEmpty && _hasFilters
                          ? TextButton(
                              onPressed: _clearFilters,
                              child: Text(context.l.clearFilters),
                            )
                          : null,
                    )
                  else
                    for (
                      var index = 0;
                      index < visible.length;
                      index += columns
                    )
                      if (columns == 1)
                        personCard(index)
                      else
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          spacing: Space.sm,
                          children: [
                            Expanded(child: personCard(index)),
                            Expanded(
                              child: index + 1 < visible.length
                                  ? personCard(index + 1)
                                  : const SizedBox.shrink(),
                            ),
                          ],
                        ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  bool get _hasFilters => _spokenFilter != null || _learningFilter != null;

  void _clearFilters() => setState(() {
    _spokenFilter = null;
    _learningFilter = null;
  });

  Widget _personCard(
    Person person, {
    required int index,
    required int count,
    required int columns,
    required bool hasChat,
  }) => Padding(
    key: ValueKey(person.id),
    padding: const EdgeInsets.only(bottom: Space.xxs),
    child: _PartnerCard(
      person: person,
      meta: demoPersonMeta[person.id],
      liveRoom: demoPersonLiveRoom(demoPersonMeta[person.id]?.liveRoomId),
      shape: PeopleDirectoryLayout.shape(index, count, columns: columns),
      hasChat: hasChat,
      onQuickHi: () => context.push(
        '/chat/${Uri.encodeComponent(person.id)}',
        extra: hasChat ? null : DmGreetingEntry(person.id, [person.language]),
      ),
      onOpenProfile: () =>
          context.push('/people/${Uri.encodeComponent(person.id)}'),
    ),
  );
}

class _PartnerCard extends StatelessWidget {
  const _PartnerCard({
    required this.person,
    required this.meta,
    required this.liveRoom,
    required this.shape,
    required this.hasChat,
    required this.onQuickHi,
    required this.onOpenProfile,
  });

  final Person person;
  final DemoPersonMeta? meta;
  final DemoRoom? liveRoom;
  final ShapeBorder shape;
  final bool hasChat;
  final VoidCallback onQuickHi;
  final VoidCallback onOpenProfile;

  @override
  Widget build(BuildContext context) => Card.filled(
    color: context.colors.surfaceContainerLow,
    shape: shape,
    clipBehavior: Clip.antiAlias,
    child: Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: Space.md,
        vertical: Space.xs,
      ),
      child: PeopleIdentityRow(
        name: person.name,
        avatarUrl: demoAvatarFor(person.name),
        onOpenProfile: onOpenProfile,
        supporting: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          spacing: Space.xxs,
          children: [
            PeopleLanguages(
              spoken: [person.language],
              learning: [?meta?.learning],
            ),
            if (liveRoom != null)
              SadaStatusCue(icon: Icons.graphic_eq, label: context.l.live),
          ],
        ),
        actions: Tooltip(
          message: hasChat
              ? context.l.peopleMessagePerson(person.name)
              : context.l.peopleQuickHiTo(person.name),
          child: FilledButton.tonal(
            style: context.tonalActionStyle,
            onPressed: onQuickHi,
            child: Text(hasChat ? context.l.message : context.l.peopleQuickHi),
          ),
        ),
      ),
    ),
  );
}
