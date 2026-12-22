import 'package:sadafm_mobile/design_system/context_menu.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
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
    return SadaContextMenu(
      tooltip: context.l.following,
      items: [
        SadaMenuAction(
          icon: Icons.person_remove_outlined,
          label: context.l.unfollow,
          onPressed: toggle,
        ),
      ],
      triggerBuilder: (context, focus, open) => OutlinedButton.icon(
        key: ValueKey('demo-following-$userId'),
        focusNode: focus,
        onPressed: open,
        icon: const Icon(Icons.expand_more),
        iconAlignment: IconAlignment.end,
        label: Text(context.l.following),
      ),
    );
  }
}
