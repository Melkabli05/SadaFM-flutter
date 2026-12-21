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
    this.requestStatus,
    this.enabled = true,
    this.retry = false,
    this.attachment,
    this.idleAction,
    super.key,
  });

  final TextEditingController controller;
  final String hint;
  final String? sendLabel;
  final DmOutgoingRequestStatus? requestStatus;
  final FocusNode? focusNode;
  final int maxLength;
  final bool enabled, retry;
  final VoidCallback? onSend;
  final ValueChanged<String>? onChanged;
  final Widget? attachment, idleAction;

  @override
  Widget build(BuildContext context) {
    final status = requestStatus;
    final colors = context.colors;
    const insetShape = BorderRadius.all(Radius.circular(SadaRadii.large));
    const insetBorder = OutlineInputBorder(
      borderRadius: insetShape,
      borderSide: BorderSide.none,
    );
    final tray = Row(
      crossAxisAlignment: status == null
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.end,
      spacing: Space.xs,
      children: [
        Expanded(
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
              filled: status == null ? null : true,
              fillColor: status == null ? null : colors.surfaceContainerLowest,
              border: status == null ? null : insetBorder,
              enabledBorder: status == null ? null : insetBorder,
              disabledBorder: status == null ? null : insetBorder,
              focusedBorder: status == null
                  ? null
                  : OutlineInputBorder(
                      borderRadius: insetShape,
                      borderSide: BorderSide(color: colors.primary),
                    ),
            ),
            onChanged: onChanged,
          ),
        ),
        idleAction ??
            IconButton.filled(
              key: const ValueKey('dm-send'),
              tooltip: retry
                  ? context.l.tryAgain
                  : (sendLabel ?? context.l.send),
              icon: Icon(retry ? Icons.refresh : Icons.arrow_upward),
              style: status == null
                  ? null
                  : ButtonStyle(
                      minimumSize: const WidgetStatePropertyAll(
                        Size.square(Space.xxxxl),
                      ),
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
            ),
      ],
    );
    if (status == null) return tray;
    return Material(
      key: const ValueKey('dm-request-dock'),
      color: status.sent ? colors.surfaceContainer : colors.primaryContainer,
      shape: SadaShapes.expressiveSurface,
      child: Padding(
        padding: const EdgeInsets.all(Space.xs),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: Space.xs,
          children: [status, tray],
        ),
      ),
    );
  }
}

/// Keep request state in the writing dock, not in a second floating surface.
class DmOutgoingRequestStatus extends StatelessWidget {
  const DmOutgoingRequestStatus({
    required this.sent,
    this.demo = false,
    super.key,
  });
  final bool sent, demo;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final positive = SadaAccent.positive.colors(colors);
    final ink = sent ? positive.ink : colors.onPrimaryContainer;
    final centered = demo && sent;
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(Space.xs, 0, Space.xs, 0),
      child: Semantics(
        liveRegion: true,
        child: Row(
          mainAxisAlignment: centered
              ? MainAxisAlignment.center
              : MainAxisAlignment.start,
          spacing: Space.xs,
          children: [
            ExcludeSemantics(
              child: Icon(
                sent ? Icons.check_circle_outline : Icons.mail_outline,
                size: 18,
                color: ink,
              ),
            ),
            Flexible(
              fit: centered ? FlexFit.loose : FlexFit.tight,
              child: Text(
                demo
                    ? (sent
                          ? context.l.demoRequestSaved
                          : context.l.demoFirstRequest)
                    : sent
                    ? context.l.dmGreetingRequestSent
                    : context.l.dmGreetingFirstRequest,
                textAlign: centered ? TextAlign.center : TextAlign.start,
                style: context.text.bodySmall?.copyWith(
                  color: sent ? colors.onSurface : ink,
                ),
              ),
            ),
          ],
        ),
      ),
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
