import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/connections/presentation/providers/connections_provider.dart';

/// This action changes only the local preview relationship.
class FollowButton extends ConsumerWidget {
  const FollowButton({
    required this.userId,
    required this.name,
    required this.followsMe,
    super.key,
  });

  final String userId, name;
  final bool followsMe;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final following = ref.watch(followsProvider).contains(userId);
    void toggle() => ref.read(followsProvider.notifier).toggle(userId);
    if (!following) {
      return Tooltip(
        message: followsMe
            ? context.l.peopleFollowBackPerson(name)
            : context.l.peopleFollowPerson(name),
        child: FilledButton.tonal(
          style: context.tonalActionStyle,
          onPressed: toggle,
          child: Text(followsMe ? context.l.alertFollowBack : context.l.follow),
        ),
      );
    }
    return PopupMenuButton<bool>(
      key: ValueKey('demo-following-$userId'),
      tooltip: context.l.moreActions,
      onSelected: (_) => toggle(),
      itemBuilder: (context) => [
        PopupMenuItem(value: true, child: Text(context.l.unfollow)),
      ],
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: Space.xxxxl),
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(
            Space.xs,
            Space.sm,
            Space.xxs,
            Space.sm,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: Space.xxs,
            children: [
              Flexible(child: Text(context.l.following)),
              const Icon(Icons.expand_more, size: 18),
            ],
          ),
        ),
      ),
    );
  }
}
