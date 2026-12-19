import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/connections/presentation/providers/connections_provider.dart';

class FollowButton extends ConsumerWidget {
  const FollowButton({super.key, required this.userId});
  final String userId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final following = ref.watch(followsProvider).contains(userId);
    final blocked = ref.watch(blocksProvider).contains(userId);
    final action = blocked
        ? null
        : () => ref.read(followsProvider.notifier).toggle(userId);
    final label = Text(following ? context.l.following : context.l.follow);
    return following
        ? FilledButton.tonal(
            style: context.tonalActionStyle,
            onPressed: action,
            child: label,
          )
        : OutlinedButton(onPressed: action, child: label);
  }
}
