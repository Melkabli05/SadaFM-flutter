import 'package:flag/flag.dart';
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

  Future<void> _openProfile(Person p) => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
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
            PersonAvatar(
              p.name,
              radius: 42,
              imageUrl: demoAvatarFor(p.name),
            ),
            const SizedBox(height: Space.md),
            Text(p.name, style: Theme.of(c).textTheme.headlineSmall),
            const SizedBox(height: Space.xs),
            _LanguageFlagPill(language: p.language),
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

  @override
  Widget build(BuildContext context) {
    final blocks = ref.watch(blocksProvider);
    final q = query.trim().toLowerCase();
    final languages = {for (final p in demoPeople) p.language}.toList();
    final visible = demoPeople.where((p) {
      if (blocks.contains(p.id)) return false;
      if (languageFilter != null && p.language != languageFilter) return false;
      if (q.isEmpty) return true;
      return '${p.name} ${languageLabel(context, p.language)}'
          .toLowerCase()
          .contains(q);
    }).toList();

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
                      tooltip: MaterialLocalizations.of(context).deleteButtonTooltip,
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
              FilterChip(
                label: Text(context.l.all),
                selected: languageFilter == null,
                shape: SadaShapes.pill,
                selectedColor: context.colors.primaryContainer,
                onSelected: (_) => setState(() => languageFilter = null),
              ),
              for (final code in languages)
                FilterChip(
                  label: Text(languageLabel(context, code)),
                  selected: languageFilter == code,
                  shape: SadaShapes.pill,
                  selectedColor: context.colors.primaryContainer,
                  onSelected: (_) => setState(
                    () => languageFilter = languageFilter == code ? null : code,
                  ),
                ),
            ],
          ),
          const SizedBox(height: Space.md),
          if (visible.isEmpty)
            EmptyContent(icon: Icons.search_off, text: context.l.noPeople),
          for (final p in visible)
            Padding(
              padding: const EdgeInsets.only(bottom: Space.sm + 2),
              child: _ExpressivePersonCard(
                person: p,
                onOpenProfile: () => _openProfile(p),
                trailing: FollowButton(userId: p.id),
              ),
            ),
        ],
      ),
    );
  }
}

class _ExpressivePersonCard extends StatelessWidget {
  const _ExpressivePersonCard({
    required this.person,
    required this.onOpenProfile,
    required this.trailing,
  });

  final Person person;
  final VoidCallback onOpenProfile;
  final Widget trailing;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final cardShape = RoundedRectangleBorder(
      borderRadius: const BorderRadius.all(Radius.circular(20)),
      side: BorderSide(
        color: colors.outlineVariant.withValues(alpha: 0.35),
        width: 1,
      ),
    );
    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      color: colors.surfaceContainer,
      shape: cardShape,
      child: InkWell(
        customBorder: cardShape,
        onTap: onOpenProfile,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: Space.md,
            vertical: Space.sm + 2,
          ),
          child: Row(
            children: [
              PersonAvatar(
                person.name,
                radius: 24,
                imageUrl: demoAvatarFor(person.name),
              ),
              const SizedBox(width: Space.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      person.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.text.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: Space.xxs + 1),
                    _LanguageFlagPill(language: person.language),
                  ],
                ),
              ),
              const SizedBox(width: Space.sm),
              trailing,
            ],
          ),
        ),
      ),
    );
  }
}

class _LanguageFlagPill extends StatelessWidget {
  const _LanguageFlagPill({required this.language});
  final String language;

  @override
  Widget build(BuildContext context) {
    final ocean = SadaAccent.ocean.colors(context.colors);
    final flagCode = languageFlagCountryCodeFor(language);
    return DecoratedBox(
      decoration: ShapeDecoration(
        color: ocean.container,
        shape: RoundedRectangleBorder(
          borderRadius: const BorderRadius.all(Radius.circular(999)),
          side: BorderSide(
            color: ocean.ink.withValues(alpha: 0.2),
            width: 1,
          ),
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
              Icon(Icons.language_rounded, size: 13, color: ocean.ink)
            else
              Flag.fromString(
                flagCode.toLowerCase(),
                width: 15,
                height: 11,
                fit: BoxFit.fill,
                borderRadius: 2,
                replacement: Icon(
                  Icons.language_rounded,
                  size: 13,
                  color: ocean.ink,
                ),
              ),
            Text(
              languageLabel(context, language),
              style: context.text.labelMedium?.copyWith(
                color: ocean.onContainer,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
