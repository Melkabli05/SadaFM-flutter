import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/connections/presentation/providers/connections_provider.dart';
import 'package:sadafm_mobile/features/connections/presentation/widgets/follow_button.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/join_demo_room.dart';
import 'package:sadafm_mobile/features/people/presentation/widgets/people_identity_row.dart';
import 'package:sadafm_mobile/features/people/presentation/widgets/people_browse_header.dart';
import 'package:sadafm_mobile/features/people/presentation/widgets/member_directory_filter_sheet.dart';
import 'package:sadafm_mobile/features/people/data/demo_people.dart';
import 'package:sadafm_mobile/features/people/models/person.dart';
import 'package:sadafm_mobile/features/rooms/data/demo_avatars.dart';
import 'package:sadafm_mobile/features/rooms/data/demo_rooms.dart';
import 'package:sadafm_mobile/features/rooms/models/room.dart';
import 'package:sadafm_mobile/l10n/language_labels.dart';

typedef _PersonMeta = ({
  String learning,
  String bio,
  bool online,
  String? liveRoomId,
  String? liveRoomRole,
});

const _demoMeta = <String, _PersonMeta>{
  'chadia': (
    learning: 'en',
    bio: 'Everyday conversation & travel idioms',
    online: true,
    liveRoomId: 'english',
    liveRoomRole: 'Host',
  ),
  'negan': (
    learning: 'fr',
    bio: 'Books · happy to swap Arabic & French tips',
    online: true,
    liveRoomId: null,
    liveRoomRole: null,
  ),
  'imane': (
    learning: 'en',
    bio: 'Pronunciation & slow shadowing partner',
    online: true,
    liveRoomId: null,
    liveRoomRole: null,
  ),
  'adam': (
    learning: 'fr',
    bio: 'Coffee, cinema, and casual evening chats',
    online: false,
    liveRoomId: null,
    liveRoomRole: null,
  ),
  'nora': (
    learning: 'ar',
    bio: 'Teaching French · learning Moroccan Darija',
    online: true,
    liveRoomId: null,
    liveRoomRole: null,
  ),
  'omar': (
    learning: 'es',
    bio: 'Travel stories & food swaps every week',
    online: true,
    liveRoomId: 'full-stage',
    liveRoomRole: 'Host',
  ),
  'sarah': (
    learning: 'ar',
    bio: 'Short stories, music, and friendly corrections',
    online: false,
    liveRoomId: null,
    liveRoomRole: null,
  ),
  'lina': (
    learning: 'en',
    bio: 'Charlas relajadas sobre comida y cultura',
    online: false,
    liveRoomId: null,
    liveRoomRole: null,
  ),
};

DemoRoom? _findLiveRoom(String? roomId) {
  if (roomId == null) return null;
  for (final r in demoRooms) {
    if (r.id == roomId) return r;
  }
  return null;
}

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

  String _quickHiGreeting(Person p) => switch (baseLanguageCode(p.language)) {
    'ar' => 'Salam ${p.name}! 👋',
    'fr' => 'Salut ${p.name} ! 👋',
    'es' => '¡Hola ${p.name}! 👋',
    _ => 'Hi ${p.name}! 👋',
  };

  void _sendQuickHi(Person p) {
    context.push(
      Uri(
        path: '/chat/${p.id}',
        queryParameters: {'draft': _quickHiGreeting(p)},
      ).toString(),
    );
  }

  Future<void> _openProfile(Person p) {
    final meta = _demoMeta[p.id];
    final liveRoom = _findLiveRoom(meta?.liveRoomId);
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: context.colors.surface,
      shape: SadaShapes.sheet,
      builder: (c) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            Space.xl,
            Space.xs,
            Space.xl,
            Space.xl,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _PresenceAvatar(
                name: p.name,
                radius: 42,
                online: meta?.online ?? false,
                inRoom: liveRoom != null,
              ),
              const SizedBox(height: Space.md),
              Text(
                p.name,
                style: Theme.of(c).textTheme.headlineSmall
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: Space.sm),
              PeopleLanguages(
                spoken: [p.language],
                learning: [?meta?.learning],
              ),
              if (meta?.bio case final bio?) ...[
                const SizedBox(height: Space.md),
                Text(
                  bio,
                  textAlign: TextAlign.center,
                  style: c.text.bodyMedium?.copyWith(
                    color: c.colors.onSurfaceVariant,
                  ),
                ),
              ],
              if (liveRoom != null) ...[
                const SizedBox(height: Space.md),
                _LiveRoomPeekButton(
                  roomTitle: liveRoom.title,
                  role: meta?.liveRoomRole,
                  onTap: () {
                    Navigator.pop(c);
                    joinDemoRoom(context, ref, liveRoom);
                  },
                ),
              ],
              const SizedBox(height: Space.lg),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: Space.sm,
                runSpacing: Space.sm,
                children: [
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(48, 48),
                      shape: SadaShapes.pill,
                    ),
                    onPressed: () {
                      Navigator.pop(c);
                      context.push('/chat/${p.id}');
                    },
                    icon: const Icon(Icons.chat_bubble_outline),
                    label: Text(c.l.message),
                  ),
                  FollowButton(userId: p.id),
                ],
              ),
              const SizedBox(height: Space.sm),
              TextButton.icon(
                onPressed: () async {
                  if (await confirmAction(
                        c,
                        c.l.blockConfirm,
                        action: c.l.block,
                        isDestructive: true,
                      ) &&
                      c.mounted) {
                    ref.read(blocksProvider.notifier).block(p.id);
                    Navigator.pop(c);
                  }
                },
                icon: const Icon(Icons.block),
                label: Text(c.l.block),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final blocks = ref.watch(blocksProvider);
    final spokenOptions = [
      for (final code in {for (final p in demoPeople) p.language})
        (code: code, label: languageLabel(context, code)),
    ];
    final learningOptions = [
      for (final code in {for (final meta in _demoMeta.values) meta.learning})
        (code: code, label: languageLabel(context, code)),
    ];
    final query = _searchController.text.trim().toLowerCase();
    final visible = demoPeople.where((p) {
      if (blocks.contains(p.id)) return false;
      if (query.isNotEmpty) {
        if (query.characters.length < 2) return false;
        return p.name.toLowerCase().contains(query) ||
            '@${p.id}'.toLowerCase().contains(query);
      }
      return (_spokenFilter == null || p.language == _spokenFilter) &&
          (_learningFilter == null ||
              _demoMeta[p.id]?.learning == _learningFilter);
    }).toList();

    final onlineNow = visible
        .where((p) => _demoMeta[p.id]?.online ?? false)
        .toList();
    final others = visible
        .where((p) => !(_demoMeta[p.id]?.online ?? false))
        .toList();

    return Scaffold(
      appBar: AppBar(title: Text(context.l.people)),
      body: PageBody(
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
            onOpenFilters: () => _openFilters(spokenOptions, learningOptions),
            onSelectSpokenLanguage: (value) =>
                setState(() => _spokenFilter = value),
            onRemoveSpokenFilter: () => setState(() => _spokenFilter = null),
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
                        : context.l.noPeopleFoundTryShorter
                  : _spokenFilter != null || _learningFilter != null
                  ? context.l.noPartnersMatchFilters
                  : context.l.noPeople,
              action:
                  query.isEmpty &&
                      (_spokenFilter != null || _learningFilter != null)
                  ? TextButton(
                      onPressed: () => setState(() {
                        _spokenFilter = null;
                        _learningFilter = null;
                      }),
                      child: Text(context.l.clearFilters),
                    )
                  : null,
            )
          else if (_view == 'explore') ...[
            for (final p in visible) _personCard(p),
          ] else ...[
            if (onlineNow.isNotEmpty) ...[
              _SectionHeader(
                title: context.l.peopleActiveNow,
                count: onlineNow.length,
                dotColor: SadaAccent.positive.colors(colors).ink,
              ),
              const SizedBox(height: Space.sm),
              for (final p in onlineNow) _personCard(p),
            ],
            if (others.isNotEmpty) ...[
              if (onlineNow.isNotEmpty) const SizedBox(height: Space.sm),
              _SectionHeader(
                title: context.l.morePartners,
                count: others.length,
                dotColor: null,
              ),
              const SizedBox(height: Space.sm),
              for (final p in others) _personCard(p),
            ],
          ],
        ],
      ),
    );
  }

  Widget _personCard(Person person) => Padding(
    padding: const EdgeInsets.only(bottom: Space.sm),
    child: _PartnerCard(
      person: person,
      meta: _demoMeta[person.id],
      liveRoom: _findLiveRoom(_demoMeta[person.id]?.liveRoomId),
      onQuickHi: () => _sendQuickHi(person),
      onOpenProfile: () => _openProfile(person),
      onJoinRoom: (room) => joinDemoRoom(context, ref, room),
    ),
  );
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.title,
    required this.count,
    required this.dotColor,
  });

  final String title;
  final int count;
  final Color? dotColor;

  @override
  Widget build(BuildContext context) => Wrap(
    crossAxisAlignment: WrapCrossAlignment.center,
    spacing: Space.compact,
    runSpacing: Space.xs,
    children: [
      if (dotColor case final color?)
        DecoratedBox(
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          child: const SizedBox.square(dimension: Space.sm),
        ),
      Text(
        title,
        style: context.text.titleSmall?.copyWith(
          fontWeight: FontWeight.w700,
          color: context.colors.onSurface,
        ),
      ),
      Text(
        '$count',
        style: context.text.labelMedium?.copyWith(
          color: context.colors.onSurfaceVariant,
          fontWeight: FontWeight.w600,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    ],
  );
}

class _PresenceAvatar extends StatelessWidget {
  const _PresenceAvatar({
    required this.name,
    required this.radius,
    required this.online,
    required this.inRoom,
  });

  final String name;
  final double radius;
  final bool online;
  final bool inRoom;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final ocean = SadaAccent.ocean.colors(colors);
    final positive = SadaAccent.positive.colors(colors);
    return Stack(
      clipBehavior: Clip.none,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: inRoom ? Border.all(color: ocean.ink, width: 2) : null,
          ),
          child: Padding(
            padding: EdgeInsets.all(inRoom ? 2 : 0),
            child: PersonAvatar(
              name,
              radius: inRoom ? radius - 2 : radius,
              imageUrl: demoAvatarFor(name),
            ),
          ),
        ),
        if (online)
          PositionedDirectional(
            end: 0,
            bottom: 0,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: inRoom ? ocean.ink : positive.ink,
                shape: BoxShape.circle,
                border: Border.all(color: colors.surfaceContainer, width: 2),
              ),
              child: SizedBox.square(
                dimension: radius >= 36 ? 16 : 13,
                child: inRoom
                    ? Icon(
                        Icons.graphic_eq,
                        size: radius >= 36 ? 10 : 8,
                        color: colors.onPrimary,
                      )
                    : null,
              ),
            ),
          ),
      ],
    );
  }
}

/// HelloTalk-style mutual language pairing: `🇫🇷 French  ⇄  🇬🇧 English`.
class _LiveRoomPeekButton extends StatelessWidget {
  const _LiveRoomPeekButton({
    required this.roomTitle,
    required this.role,
    required this.onTap,
  });

  final String roomTitle;
  final String? role;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final label = role == null ? roomTitle : '${context.l.host} · $roomTitle';
    return FilledButton.tonalIcon(
      onPressed: onTap,
      icon: const Icon(Icons.headphones_outlined),
      label: Text('${context.l.join} · $label'),
    );
  }
}

class _PartnerCard extends StatelessWidget {
  const _PartnerCard({
    required this.person,
    required this.meta,
    required this.liveRoom,
    required this.onQuickHi,
    required this.onOpenProfile,
    required this.onJoinRoom,
  });

  final Person person;
  final _PersonMeta? meta;
  final DemoRoom? liveRoom;
  final VoidCallback onQuickHi;
  final VoidCallback onOpenProfile;
  final ValueChanged<DemoRoom> onJoinRoom;

  @override
  Widget build(BuildContext context) => Material(
    color: context.colors.surfaceContainerLow,
    shape: SadaShapes.large,
    clipBehavior: Clip.antiAlias,
    child: Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: Space.md,
        vertical: Space.xs,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PeopleIdentityRow(
            name: person.name,
            avatarUrl: demoAvatarFor(person.name),
            onOpenProfile: onOpenProfile,
            supporting: PeopleLanguages(
              spoken: [person.language],
              learning: [?meta?.learning],
            ),
            actions: Tooltip(
              message: context.l.peopleQuickHiTo(person.name),
              child: FilledButton.tonalIcon(
                style: FilledButton.styleFrom(
                  backgroundColor: context.colors.secondaryContainer,
                  foregroundColor: context.colors.onSecondaryContainer,
                ),
                onPressed: onQuickHi,
                icon: const Icon(Icons.waving_hand_outlined),
                label: Text(context.l.peopleQuickHi),
              ),
            ),
          ),
          if (liveRoom case final room?)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: _LiveRoomPeekButton(
                roomTitle: room.title,
                role: meta?.liveRoomRole,
                onTap: () => onJoinRoom(room),
              ),
            ),
        ],
      ),
    ),
  );
}
