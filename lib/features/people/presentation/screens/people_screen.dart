import 'package:flag/flag.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/connections/presentation/providers/connections_provider.dart';
import 'package:sadafm_mobile/features/connections/presentation/widgets/follow_button.dart';
import 'package:sadafm_mobile/features/people/data/demo_people.dart';
import 'package:sadafm_mobile/features/people/models/person.dart';
import 'package:sadafm_mobile/features/rooms/data/demo_avatars.dart';
import 'package:sadafm_mobile/l10n/language_labels.dart';

typedef _PersonMeta = ({String learning, String bio, bool online, String? liveRoom});

const _demoMeta = <String, _PersonMeta>{
  'chadia': (
    learning: 'en',
    bio: 'Practicing everyday conversation & travel idioms',
    online: true,
    liveRoom: 'English practice',
  ),
  'negan': (
    learning: 'fr',
    bio: 'Book lover · happy to swap Arabic & French tips',
    online: true,
    liveRoom: null,
  ),
  'imane': (
    learning: 'en',
    bio: 'Pronunciation fan and slow shadowing partner',
    online: true,
    liveRoom: null,
  ),
  'adam': (
    learning: 'fr',
    bio: 'Coffee, cinema, and casual evening chats',
    online: false,
    liveRoom: null,
  ),
  'nora': (
    learning: 'ar',
    bio: 'Teaching French · learning Moroccan Darija & MSA',
    online: true,
    liveRoom: null,
  ),
  'omar': (
    learning: 'es',
    bio: 'Hosting travel stories & food swaps every week',
    online: true,
    liveRoom: 'Travel stories',
  ),
  'sarah': (
    learning: 'ar',
    bio: 'Short stories, music, and friendly corrections',
    online: false,
    liveRoom: null,
  ),
  'lina': (
    learning: 'en',
    bio: 'Charlas relajadas sobre comida y cultura',
    online: false,
    liveRoom: null,
  ),
};

class PeopleScreen extends ConsumerStatefulWidget {
  const PeopleScreen({super.key});
  @override
  ConsumerState<PeopleScreen> createState() => _PeopleScreenState();
}

class _PeopleScreenState extends ConsumerState<PeopleScreen> {
  final _search = TextEditingController();
  String query = '';
  String? languageFilter;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _openProfile(Person p) {
    final meta = _demoMeta[p.id];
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
                inRoom: meta?.liveRoom != null,
              ),
              const SizedBox(height: Space.md),
              Text(
                p.name,
                style: Theme.of(
                  c,
                ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
              ),
              if (meta?.liveRoom case final roomTitle?) ...[
                const SizedBox(height: Space.xs),
                SadaStatusCue(
                  icon: Icons.graphic_eq,
                  label: roomTitle,
                  color: SadaAccent.ocean.colors(c.colors).ink,
                ),
              ],
              const SizedBox(height: Space.sm),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: Space.xs,
                runSpacing: Space.xs,
                children: [
                  _LanguageFlagPill(language: p.language),
                  if (meta != null)
                    _LanguageFlagPill(
                      language: meta.learning,
                      secondary: true,
                    ),
                ],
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
              const SizedBox(height: Space.lg),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                spacing: Space.sm,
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
    final q = query.trim().toLowerCase();
    final languages = {for (final p in demoPeople) p.language}.toList();
    final visible = demoPeople.where((p) {
      if (blocks.contains(p.id)) return false;
      if (languageFilter != null && p.language != languageFilter) return false;
      if (q.isEmpty) return true;
      final meta = _demoMeta[p.id];
      final learningLabel = meta == null
          ? ''
          : languageLabel(context, meta.learning);
      return '${p.name} ${languageLabel(context, p.language)} $learningLabel ${meta?.bio ?? ''}'
          .toLowerCase()
          .contains(q);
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
          const DemoNote(),
          TextField(
            controller: _search,
            onChanged: (v) => setState(() => query = v),
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search),
              suffixIcon: query.isEmpty
                  ? null
                  : IconButton(
                      tooltip: MaterialLocalizations.of(
                        context,
                      ).deleteButtonTooltip,
                      icon: const Icon(Icons.close),
                      onPressed: () {
                        _search.clear();
                        setState(() => query = '');
                      },
                    ),
              isDense: true,
              hintText: context.l.search,
            ),
          ),
          const SizedBox(height: Space.sm),
          SadaFilterRow(
            children: [
              _ExpressiveFilterChip(
                label: context.l.all,
                selected: languageFilter == null,
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() => languageFilter = null);
                },
              ),
              for (final code in languages)
                _ExpressiveFilterChip(
                  label: languageLabel(context, code),
                  flagCountryCode: languageFlagCountryCodeFor(code),
                  selected: languageFilter == code,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(
                      () =>
                          languageFilter = languageFilter == code ? null : code,
                    );
                  },
                ),
            ],
          ),
          const SizedBox(height: Space.md),
          if (visible.isEmpty)
            EmptyContent(icon: Icons.search_off, text: context.l.noPeople)
          else ...[
            if (onlineNow.isNotEmpty) ...[
              _SectionHeader(
                title: 'Active now',
                count: onlineNow.length,
                accentColor: SadaAccent.positive.colors(colors).ink,
              ),
              const SizedBox(height: Space.sm),
              for (final p in onlineNow)
                Padding(
                  padding: const EdgeInsets.only(bottom: Space.sm + 2),
                  child: _ExpressivePersonCard(
                    person: p,
                    meta: _demoMeta[p.id],
                    onOpenProfile: () => _openProfile(p),
                    onMessage: () => context.push('/chat/${p.id}'),
                    trailing: FollowButton(userId: p.id),
                  ),
                ),
            ],
            if (others.isNotEmpty) ...[
              if (onlineNow.isNotEmpty) const SizedBox(height: Space.sm),
              _SectionHeader(
                title: 'More partners',
                count: others.length,
                accentColor: colors.onSurfaceVariant,
              ),
              const SizedBox(height: Space.sm),
              for (final p in others)
                Padding(
                  padding: const EdgeInsets.only(bottom: Space.sm + 2),
                  child: _ExpressivePersonCard(
                    person: p,
                    meta: _demoMeta[p.id],
                    onOpenProfile: () => _openProfile(p),
                    onMessage: () => context.push('/chat/${p.id}'),
                    trailing: FollowButton(userId: p.id),
                  ),
                ),
            ],
          ],
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.title,
    required this.count,
    required this.accentColor,
  });

  final String title;
  final int count;
  final Color accentColor;

  @override
  Widget build(BuildContext context) => Row(
    spacing: Space.sm,
    children: [
      Text(
        title,
        style: context.text.titleSmall?.copyWith(
          fontWeight: FontWeight.w700,
          color: context.colors.onSurface,
        ),
      ),
      DecoratedBox(
        decoration: ShapeDecoration(
          color: context.colors.surfaceContainerHighest,
          shape: SadaShapes.pill,
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: Space.sm,
            vertical: 2,
          ),
          child: Text(
            '$count',
            style: context.text.labelSmall?.copyWith(
              color: accentColor,
              fontWeight: FontWeight.w700,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ),
    ],
  );
}

class _ExpressiveFilterChip extends StatelessWidget {
  const _ExpressiveFilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.flagCountryCode,
  });

  final String label;
  final String? flagCountryCode;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final reduceMotion = SadaMotion.shouldReduceMotion(context);
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(selected ? 999 : 14),
      side: BorderSide(
        color: selected
            ? colors.primary
            : colors.outlineVariant.withValues(alpha: 0.6),
        width: selected ? 1.5 : 1,
      ),
    );
    final flagCode = flagCountryCode;
    return AnimatedContainer(
      duration: reduceMotion ? Duration.zero : SadaMotion.standard,
      curve: SadaMotion.spatialCurve,
      decoration: ShapeDecoration(
        color: selected
            ? colors.primaryContainer
            : colors.surfaceContainerLowest,
        shape: shape,
      ),
      child: Material(
        color: Colors.transparent,
        shape: shape,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          customBorder: shape,
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 40),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: Space.md,
                vertical: Space.xs + 2,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: Space.xs,
                children: [
                  if (selected && flagCode == null)
                    Icon(
                      Icons.check_rounded,
                      size: 16,
                      color: colors.onPrimaryContainer,
                    )
                  else if (flagCode != null)
                    Flag.fromString(
                      flagCode.toLowerCase(),
                      width: 15,
                      height: 11,
                      fit: BoxFit.fill,
                      borderRadius: 2,
                    ),
                  Text(
                    label,
                    style: context.text.labelLarge?.copyWith(
                      color: selected
                          ? colors.onPrimaryContainer
                          : colors.onSurfaceVariant,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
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

class _ExpressivePersonCard extends StatelessWidget {
  const _ExpressivePersonCard({
    required this.person,
    required this.meta,
    required this.onOpenProfile,
    required this.onMessage,
    required this.trailing,
  });

  final Person person;
  final _PersonMeta? meta;
  final VoidCallback onOpenProfile;
  final VoidCallback onMessage;
  final Widget trailing;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final ocean = SadaAccent.ocean.colors(colors);
    final inRoom = meta?.liveRoom != null;
    final cardShape = RoundedRectangleBorder(
      borderRadius: const BorderRadius.all(Radius.circular(24)),
      side: BorderSide(
        color: inRoom
            ? ocean.ink.withValues(alpha: 0.4)
            : colors.outlineVariant.withValues(alpha: 0.35),
        width: inRoom ? 1.25 : 1,
      ),
    );
    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      color: inRoom ? colors.surfaceContainerLowest : colors.surfaceContainer,
      shape: cardShape,
      child: InkWell(
        customBorder: cardShape,
        onTap: onOpenProfile,
        child: Padding(
          padding: const EdgeInsets.all(Space.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  _PresenceAvatar(
                    name: person.name,
                    radius: 24,
                    online: meta?.online ?? false,
                    inRoom: inRoom,
                  ),
                  const SizedBox(width: Space.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          spacing: Space.xs,
                          children: [
                            Flexible(
                              child: Text(
                                person.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: context.text.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            if (meta?.liveRoom case final roomTitle?)
                              Flexible(
                                child: Text(
                                  '· $roomTitle',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: context.text.labelSmall?.copyWith(
                                    color: ocean.ink,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: Space.xs),
                        Wrap(
                          spacing: Space.xs,
                          runSpacing: Space.xs,
                          children: [
                            _LanguageFlagPill(language: person.language),
                            if (meta != null)
                              _LanguageFlagPill(
                                language: meta!.learning,
                                secondary: true,
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: Space.xs),
                  IconButton.filledTonal(
                    tooltip: context.l.message,
                    onPressed: onMessage,
                    style: IconButton.styleFrom(
                      minimumSize: const Size(44, 44),
                      shape: const CircleBorder(),
                      backgroundColor: colors.surfaceContainerHighest,
                      foregroundColor: colors.onSurfaceVariant,
                    ),
                    icon: const Icon(Icons.chat_bubble_outline, size: 18),
                  ),
                  const SizedBox(width: Space.xs),
                  trailing,
                ],
              ),
              if (meta?.bio case final bio?) ...[
                const SizedBox(height: Space.xs + 2),
                Text(
                  bio,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.text.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _LanguageFlagPill extends StatelessWidget {
  const _LanguageFlagPill({required this.language, this.secondary = false});
  final String language;
  final bool secondary;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final ocean = SadaAccent.ocean.colors(colors);
    final lavender = SadaAccent.lavender.colors(colors);
    final bg = secondary ? lavender.container : ocean.container;
    final fg = secondary ? lavender.onContainer : ocean.onContainer;
    final ink = secondary ? lavender.ink : ocean.ink;
    final flagCode = languageFlagCountryCodeFor(language);
    return DecoratedBox(
      decoration: ShapeDecoration(
        color: bg,
        shape: RoundedRectangleBorder(
          borderRadius: const BorderRadius.all(Radius.circular(999)),
          side: BorderSide(color: ink.withValues(alpha: 0.2), width: 1),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: Space.sm,
          vertical: Space.xxs,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: Space.xs,
          children: [
            if (flagCode == null)
              Icon(
                secondary ? Icons.school_outlined : Icons.language_rounded,
                size: 13,
                color: ink,
              )
            else
              Flag.fromString(
                flagCode.toLowerCase(),
                width: 15,
                height: 11,
                fit: BoxFit.fill,
                borderRadius: 2,
                replacement: Icon(
                  secondary ? Icons.school_outlined : Icons.language_rounded,
                  size: 13,
                  color: ink,
                ),
              ),
            Text(
              languageLabel(context, language),
              style: context.text.labelMedium?.copyWith(
                color: fg,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
