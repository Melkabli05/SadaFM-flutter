import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';

/// Layout, controls, and keyboard behavior are shared; callers own delivery.
class ChatComposerInput extends StatelessWidget {
  const ChatComposerInput({
    required this.controller,
    required this.hint,
    required this.maxLength,
    required this.onSend,
    this.onChanged,
    this.focusNode,
    this.sendLabel,
    this.enabled = true,
    this.retry = false,
    this.attachment,
    this.idleAction,
    super.key,
  });

  final TextEditingController controller;
  final String hint;
  final String? sendLabel;
  final FocusNode? focusNode;
  final int maxLength;
  final bool enabled, retry;
  final VoidCallback? onSend;
  final ValueChanged<String>? onChanged;
  final Widget? attachment, idleAction;

  @override
  Widget build(BuildContext context) {
    final sendIcon = Icon(retry ? Icons.refresh : Icons.arrow_upward);
    final action =
        idleAction ??
        (sendLabel != null
            ? FilledButton.icon(
                key: const ValueKey('dm-send'),
                icon: sendIcon,
                label: Text(retry ? context.l.tryAgain : sendLabel!),
                style: ButtonStyle(
                  animationDuration: SadaMotion.duration(
                    context,
                    SadaMotion.fast,
                  ),
                  shape: WidgetStateProperty.resolveWith(
                    (states) => states.contains(WidgetState.pressed)
                        ? SadaShapes.medium
                        : SadaShapes.pill,
                  ),
                ),
                onPressed: onSend,
              )
            : IconButton.filled(
                key: const ValueKey('dm-send'),
                tooltip: retry ? context.l.tryAgain : context.l.send,
                icon: sendIcon,
                onPressed: onSend,
              ));
    return LayoutBuilder(
      builder: (context, bounds) {
        final stack =
            sendLabel != null &&
            (bounds.maxWidth < SadaBreakpoints.extraCompact - 2 * Space.sm ||
                SadaLayout.stacksForLargeText(context, at: 14));
        return Flex(
          direction: stack ? Axis.vertical : Axis.horizontal,
          mainAxisSize: stack ? MainAxisSize.min : MainAxisSize.max,
          crossAxisAlignment: stack
              ? CrossAxisAlignment.stretch
              : CrossAxisAlignment.center,
          children: [
            Flexible(
              flex: stack ? 0 : 1,
              child: TextField(
                key: const ValueKey('dm-composer'),
                controller: controller,
                focusNode: focusNode,
                enabled: enabled,
                minLines: 1,
                maxLines: 4,
                maxLength: maxLength,
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.newline,
                decoration: InputDecoration(
                  hintText: hint,
                  counterText: '',
                  isDense: true,
                  suffixIcon: attachment,
                  constraints: const BoxConstraints(minHeight: 48),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: Space.md,
                    vertical: Space.sm,
                  ),
                ),
                onChanged: onChanged,
              ),
            ),
            const SizedBox(width: Space.xs, height: Space.xs),
            action,
          ],
        );
      },
    );
  }
}

class ChatReplyBanner extends StatelessWidget {
  const ChatReplyBanner({
    required this.title,
    required this.preview,
    required this.onCancel,
    this.correction = false,
    super.key,
  });
  final String title, preview;
  final VoidCallback? onCancel;
  final bool correction;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: Space.xs),
    child: DecoratedBox(
      decoration: ShapeDecoration(
        color: correction
            ? context.colors.tertiaryContainer
            : context.colors.primaryContainer,
        shape: SadaShapes.medium,
      ),
      child: Row(
        children: [
          const SizedBox(width: Space.sm),
          Icon(
            correction ? Icons.edit_note : Icons.reply,
            color: correction
                ? context.colors.onTertiaryContainer
                : context.colors.onPrimaryContainer,
            size: 20,
          ),
          const SizedBox(width: Space.sm),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: Space.xs),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(title, style: context.text.labelLarge),
                  Text(
                    preview,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: context.text.bodySmall,
                  ),
                ],
              ),
            ),
          ),
          IconButton(
            tooltip: context.l.cancel,
            onPressed: onCancel,
            icon: const Icon(Icons.close),
          ),
        ],
      ),
    ),
  );
}
