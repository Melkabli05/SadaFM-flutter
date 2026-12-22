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
    this.accent = SadaAccent.ocean,
    this.sendIcon = Icons.arrow_upward,
    this.maxLines = 4,
    super.key,
  });

  final TextEditingController controller;
  final String hint;
  final String? sendLabel;
  final DmOutgoingRequestStatus? requestStatus;
  final FocusNode? focusNode;
  final int maxLength, maxLines;
  final bool enabled, retry;
  final VoidCallback? onSend;
  final ValueChanged<String>? onChanged;
  final Widget? attachment, idleAction;
  final SadaAccent accent;
  final IconData sendIcon;

  @override
  Widget build(BuildContext context) {
    final status = requestStatus;
    final colors = context.colors;
    final tone = accent.colors(colors);
    const insetShape = BorderRadius.all(Radius.circular(SadaRadii.large));
    const insetBorder = OutlineInputBorder(
      borderRadius: insetShape,
      borderSide: BorderSide.none,
    );
    final tray = Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      spacing: Space.xs,
      children: [
        Expanded(
          child: TextField(
            key: const ValueKey('dm-composer'),
            controller: controller,
            focusNode: focusNode,
            enabled: enabled,
            minLines: 1,
            maxLines: maxLines,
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
              filled: true,
              fillColor: status == null
                  ? colors.surfaceContainerHigh
                  : colors.surfaceContainerLowest,
              border: insetBorder,
              enabledBorder: insetBorder,
              disabledBorder: insetBorder,
              focusedBorder: OutlineInputBorder(
                borderRadius: insetShape,
                borderSide: BorderSide(color: tone.ink, width: 2),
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
              icon: Icon(retry ? Icons.refresh : sendIcon),
              style: IconButton.styleFrom(
                minimumSize: const Size.square(Space.xxxxl),
                animationDuration: SadaMotion.duration(
                  context,
                  SadaMotion.fast,
                ),
                backgroundColor: tone.ink,
                foregroundColor: accent == SadaAccent.lavender
                    ? colors.onTertiary
                    : colors.onPrimary,
              ).copyWith(shape: SadaShapes.press(context)),
              onPressed: onSend,
            ),
      ],
    );
    if (status == null) return tray;
    return Material(
      key: const ValueKey('dm-request-dock'),
      color: status.sent ? colors.surfaceContainer : colors.primaryContainer,
      shape: SadaShapes.large,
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
    child: Card.filled(
      color: correction
          ? context.colors.tertiaryContainer
          : context.colors.primaryContainer,
      shape: SadaShapes.medium,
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

/// Message requests require an explicit decision before ordinary messaging
/// becomes available. Both inbox implementations use the same contained dock.
class ChatRequestDecision extends StatelessWidget {
  const ChatRequestDecision({
    required this.onAccept,
    required this.onDecline,
    super.key,
  });

  final VoidCallback? onAccept, onDecline;

  @override
  Widget build(BuildContext context) => Card.filled(
    key: const ValueKey('dm-incoming-request-dock'),
    margin: const EdgeInsets.all(Space.sm),
    color: context.colors.surfaceContainer,
    shape: SadaShapes.large,
    child: Padding(
      padding: const EdgeInsets.all(Space.md),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: Space.sm,
        children: [
          Text(context.l.requestText, style: context.text.bodyMedium),
          LayoutBuilder(
            builder: (context, constraints) {
              final stack =
                  constraints.maxWidth < 260 ||
                  SadaLayout.stacksForLargeText(context, at: 14);
              final decline = OutlinedButton(
                onPressed: onDecline,
                child: Text(context.l.decline),
              );
              final accept = FilledButton(
                onPressed: onAccept,
                child: Text(context.l.accept),
              );
              return stack
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: Space.xs,
                      children: [accept, decline],
                    )
                  : Row(
                      spacing: Space.sm,
                      children: [
                        Expanded(child: decline),
                        Expanded(child: accept),
                      ],
                    );
            },
          ),
        ],
      ),
    ),
  );
}

/// Inline recovery is persistent, unlike a transient snackbar. It does not
/// replace history or steal focus from the composer.
class ChatRecoveryNotice extends StatelessWidget {
  const ChatRecoveryNotice({
    required this.message,
    required this.actionLabel,
    required this.onAction,
    super.key,
  });

  final String message, actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Card.filled(
      margin: const EdgeInsets.symmetric(
        horizontal: Space.sm,
        vertical: Space.xs,
      ),
      shape: SadaShapes.medium,
      color: context.colors.errorContainer,
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(
          Space.sm,
          Space.xs,
          Space.xs,
          Space.xs,
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final text = Text(
              message,
              style: context.text.bodySmall?.copyWith(
                color: context.colors.onErrorContainer,
              ),
            );
            final action = TextButton(
              onPressed: onAction,
              style: TextButton.styleFrom(
                foregroundColor: context.colors.onErrorContainer,
              ),
              child: Text(actionLabel),
            );
            return constraints.maxWidth < 240 ||
                    SadaLayout.stacksForLargeText(context, at: 14)
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [text, action],
                  )
                : Row(
                    children: [
                      Expanded(child: text),
                      action,
                    ],
                  );
          },
        ),
      ),
    ),
  );
}

/// Native scrollable edit/correction/report form. The controller belongs to
/// the dialog route, so it remains valid throughout its dismissal transition.
class ChatTextDialog extends StatefulWidget {
  const ChatTextDialog({
    required this.title,
    required this.fieldLabel,
    required this.actionLabel,
    required this.initial,
    required this.maxLength,
    super.key,
  });
  final String title, fieldLabel, actionLabel, initial;
  final int maxLength;

  @override
  State<ChatTextDialog> createState() => _ChatTextDialogState();
}

class _ChatTextDialogState extends State<ChatTextDialog> {
  late final _controller = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    scrollable: true,
    title: Text(widget.title),
    content: TextField(
      controller: _controller,
      maxLength: widget.maxLength,
      minLines: 2,
      maxLines: 4,
      autofocus: true,
      decoration: InputDecoration(labelText: widget.fieldLabel),
      textCapitalization: TextCapitalization.sentences,
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: Text(context.l.cancel),
      ),
      ValueListenableBuilder<TextEditingValue>(
        valueListenable: _controller,
        builder: (context, value, _) => FilledButton(
          onPressed: value.text.trim().isEmpty
              ? null
              : () => Navigator.pop(context, value.text.trim()),
          child: Text(widget.actionLabel),
        ),
      ),
    ],
  );
}
