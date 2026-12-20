import 'package:flag/flag.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/connections/presentation/providers/connections_provider.dart';
import 'package:sadafm_mobile/features/connections/presentation/widgets/follow_button.dart';
import 'package:sadafm_mobile/features/discovery/presentation/screens/rooms_screen.dart';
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
  String? languageFilter;
  final Set<String> _sentHi = {};

  void _sendQuickHi(Person p) {
    final alreadySent = _sentHi.contains(p.id);
    if (!alreadySent) {
      setState(() => _sentHi.add(p.id));
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            alreadySent
                ? 'You already said hi to ${p.name} 👋'
                : 'Sent a quick hi to ${p.name} 👋',
          ),
          action: SnackBarAction(
            label: context.l.message,
            onPressed: () => context.push('/chat/${p.id}'),
          ),
        ),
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
                style: Theme.of(
                  c,
                ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: Space.sm),
              _LanguageExchangePair(
                spoken: p.language,
                learning: meta?.learning,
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
    final languages = {for (final p in demoPeople) p.language}.toList();
    final visible = demoPeople.where((p) {
      if (blocks.contains(p.id)) return false;
      if (languageFilter != null && p.language != languageFilter) return false;
      return true;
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
                dotColor: SadaAccent.positive.colors(colors).ink,
              ),
              const SizedBox(height: Space.sm),
              for (final p in onlineNow)
                Padding(
                  padding: const EdgeInsets.only(bottom: Space.sm + 2),
                  child: _PartnerCard(
                    person: p,
                    meta: _demoMeta[p.id],
                    liveRoom: _findLiveRoom(_demoMeta[p.id]?.liveRoomId),
                    hiSent: _sentHi.contains(p.id),
                    onQuickHi: () => _sendQuickHi(p),
                    onOpenProfile: () => _openProfile(p),
                    onJoinRoom: (room) => joinDemoRoom(context, ref, room),
                  ),
                ),
            ],
            if (others.isNotEmpty) ...[
              if (onlineNow.isNotEmpty) const SizedBox(height: Space.sm),
              _SectionHeader(
                title: 'More partners',
                count: others.length,
                dotColor: null,
              ),
              const SizedBox(height: Space.sm),
              for (final p in others)
                Padding(
                  padding: const EdgeInsets.only(bottom: Space.sm + 2),
                  child: _PartnerCard(
                    person: p,
                    meta: _demoMeta[p.id],
                    liveRoom: _findLiveRoom(_demoMeta[p.id]?.liveRoomId),
                    hiSent: _sentHi.contains(p.id),
                    onQuickHi: () => _sendQuickHi(p),
                    onOpenProfile: () => _openProfile(p),
                    onJoinRoom: (room) => joinDemoRoom(context, ref, room),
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
    required this.dotColor,
  });

  final String title;
  final int count;
  final Color? dotColor;

  @override
  Widget build(BuildContext context) => Row(
    spacing: Space.xs + 2,
    children: [
      if (dotColor case final color?)
        DecoratedBox(
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          child: const SizedBox.square(dimension: 8),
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

/// HelloTalk-style mutual language pairing: `🇫🇷 French  ⇄  🇬🇧 English`.
class _LanguageExchangePair extends StatelessWidget {
  const _LanguageExchangePair({required this.spoken, required this.learning});

  final String spoken;
  final String? learning;

  @override
  Widget build(BuildContext context) {
    final learningCode = learning;
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: Space.xs,
      runSpacing: Space.xs,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          spacing: Space.xs,
          children: [
            _LanguageFlagPill(language: spoken),
            if (learningCode != null)
              Icon(
                Icons.swap_horiz_rounded,
                size: 16,
                color: context.colors.onSurfaceVariant,
              ),
          ],
        ),
        if (learningCode != null)
          _LanguageFlagPill(language: learningCode, secondary: true),
      ],
    );
  }
}

/// Clubhouse-style tappable peek into the friend's current live room.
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
    final ocean = SadaAccent.ocean.colors(context.colors);
    final label = role == null ? roomTitle : '$role · $roomTitle';
    return Material(
      color: ocean.container,
      shape: SadaShapes.pill,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        customBorder: SadaShapes.pill,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: Space.sm + 2,
            vertical: Space.xs + 2,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: Space.xs + 2,
            children: [
              Icon(Icons.graphic_eq, size: 15, color: ocean.ink),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.text.labelMedium?.copyWith(
                    color: ocean.onContainer,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Text(
                context.l.join,
                style: context.text.labelMedium?.copyWith(
                  color: ocean.ink,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PartnerCard extends StatelessWidget {
  const _PartnerCard({
    required this.person,
    required this.meta,
    required this.liveRoom,
    required this.hiSent,
    required this.onQuickHi,
    required this.onOpenProfile,
    required this.onJoinRoom,
  });

  final Person person;
  final _PersonMeta? meta;
  final DemoRoom? liveRoom;
  final bool hiSent;
  final VoidCallback onQuickHi;
  final VoidCallback onOpenProfile;
  final ValueChanged<DemoRoom> onJoinRoom;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final ocean = SadaAccent.ocean.colors(colors);
    final inRoom = liveRoom != null;
    final cardShape = RoundedRectangleBorder(
      borderRadius: const BorderRadius.all(Radius.circular(24)),
      side: BorderSide(
        color: inRoom
            ? ocean.ink.withValues(alpha: 0.45)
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
                        Text(
                          person.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.text.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: Space.xs),
                        _LanguageExchangePair(
                          spoken: person.language,
                          learning: meta?.learning,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: Space.xs),
                  _QuickHiButton(
                    name: person.name,
                    sent: hiSent,
                    onTap: onQuickHi,
                  ),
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
              if (liveRoom case final room?) ...[
                const SizedBox(height: Space.sm),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: _LiveRoomPeekButton(
                    roomTitle: room.title,
                    role: meta?.liveRoomRole,
                    onTap: () => onJoinRoom(room),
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

class _QuickHiButton extends StatefulWidget {
  const _QuickHiButton({
    required this.name,
    required this.sent,
    required this.onTap,
  });

  final String name;
  final bool sent;
  final VoidCallback onTap;

  @override
  State<_QuickHiButton> createState() => _QuickHiButtonState();
}

class _QuickHiButtonState extends State<_QuickHiButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _wave = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
  );
  late final Animation<double> _angle = TweenSequence<double>([
    TweenSequenceItem(
      tween: Tween<double>(
        begin: 0,
        end: -0.26,
      ).chain(CurveTween(curve: Curves.easeOut)),
      weight: 22,
    ),
    TweenSequenceItem(
      tween: Tween<double>(
        begin: -0.26,
        end: 0.30,
      ).chain(CurveTween(curve: Curves.easeInOut)),
      weight: 28,
    ),
    TweenSequenceItem(
      tween: Tween<double>(
        begin: 0.30,
        end: -0.16,
      ).chain(CurveTween(curve: Curves.easeInOut)),
      weight: 26,
    ),
    TweenSequenceItem(
      tween: Tween<double>(
        begin: -0.16,
        end: 0,
      ).chain(CurveTween(curve: Curves.easeOut)),
      weight: 24,
    ),
  ]).animate(_wave);

  @override
  void dispose() {
    _wave.dispose();
    super.dispose();
  }

  void _handleTap() {
    HapticFeedback.lightImpact();
    if (!SadaMotion.shouldReduceMotion(context)) {
      _wave.forward(from: 0);
    }
    widget.onTap();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final amber = SadaAccent.amber.colors(colors);
    final positive = SadaAccent.positive.colors(colors);
    final reduceMotion = SadaMotion.shouldReduceMotion(context);
    final sent = widget.sent;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(sent ? 999 : 14),
      side: BorderSide(
        color: (sent ? positive.ink : amber.ink).withValues(alpha: 0.35),
        width: 1,
      ),
    );
    final duration = reduceMotion ? Duration.zero : SadaMotion.standard;

    return Semantics(
      button: true,
      label: sent
          ? 'Said hi to ${widget.name}'
          : 'Say hi to ${widget.name}',
      child: ExcludeSemantics(
        child: Tooltip(
          message: sent ? 'Hi sent' : 'Quick hi',
          child: AnimatedContainer(
            duration: duration,
            curve: SadaMotion.spatialCurve,
            decoration: ShapeDecoration(
              color: sent ? positive.container : amber.container,
              shape: shape,
            ),
            child: Material(
              color: Colors.transparent,
              shape: shape,
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                customBorder: shape,
                onTap: _handleTap,
                child: SizedBox.square(
                  dimension: Space.xxxxl,
                  child: Center(
                    child: AnimatedSwitcher(
                      duration: duration,
                      switchInCurve: SadaMotion.spatialCurve,
                      transitionBuilder: (child, anim) => reduceMotion
                          ? child
                          : ScaleTransition(scale: anim, child: child),
                      child: sent
                          ? Icon(
                              Icons.check_rounded,
                              key: const ValueKey('hi-sent'),
                              size: 20,
                              color: positive.ink,
                            )
                          : AnimatedBuilder(
                              key: const ValueKey('hi-wave'),
                              animation: _angle,
                              builder: (context, child) => Transform.rotate(
                                angle: _angle.value,
                                alignment: Alignment.bottomCenter,
                                child: child,
                              ),
                              child: Icon(
                                Icons.waving_hand_outlined,
                                size: 20,
                                color: amber.ink,
                              ),
                            ),
                    ),
                  ),
                ),
              ),
            ),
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
