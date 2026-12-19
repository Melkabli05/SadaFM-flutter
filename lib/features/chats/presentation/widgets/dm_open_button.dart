import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/request_feedback.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/chats/presentation/providers/dm_providers.dart';

/// Canonical server conversation resolution from a public member profile.
class DmOpenButton extends ConsumerStatefulWidget {
  const DmOpenButton({required this.peerId, super.key});
  final String peerId;
  @override
  ConsumerState<DmOpenButton> createState() => _DmOpenState();
}

class _DmOpenState extends ConsumerState<DmOpenButton> {
  bool _busy = false;

  Future<void> _open() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final chat = await ref.read(dmApiProvider).open(widget.peerId);
      if (!mounted) return;
      ref.invalidate(dmInboxProvider);
      context.push('/chat/${Uri.encodeComponent(chat.id)}');
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(requestMessage(context, e))));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => FilledButton.tonalIcon(
    style: context.tonalActionStyle,
    onPressed: _busy ? null : _open,
    icon: const Icon(Icons.chat_bubble_outline),
    label: Text(context.l.message),
  );
}
