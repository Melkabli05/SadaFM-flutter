import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoButton;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/request_feedback.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/chats/presentation/providers/dm_providers.dart';
import 'package:sadafm_mobile/features/chats/models/dm_models.dart';

/// Canonical server conversation resolution from a public member profile.
class DmOpenButton extends ConsumerStatefulWidget {
  const DmOpenButton({
    required this.peerId,
    this.peerName,
    this.offerGreeting = false,
    this.hasKnownChat = false,
    this.emphasized = false,
    this.emphasizedStyle,
    this.peerSpokenLanguages = const [],
    super.key,
  }) : assert(!offerGreeting || peerName != null);
  final String peerId;
  final String? peerName;
  final bool offerGreeting, hasKnownChat, emphasized;
  final ButtonStyle? emphasizedStyle;
  final List<String> peerSpokenLanguages;
  @override
  ConsumerState<DmOpenButton> createState() => _DmOpenState();
}

class _DmOpenState extends ConsumerState<DmOpenButton> {
  bool _busy = false, _opened = false;

  Future<void> _open() async {
    if (_busy) return;
    final greeting = widget.offerGreeting && !widget.hasKnownChat && !_opened
        ? DmGreetingEntry(widget.peerId, widget.peerSpokenLanguages)
        : null;
    setState(() => _busy = true);
    try {
      final chat = await ref.read(dmApiProvider).open(widget.peerId);
      if (!mounted) return;
      _opened = true;
      ref.invalidate(dmInboxProvider);
      context.push(
        '/chat/${Uri.encodeComponent(chat.id)}',
        extra: greeting?.peerId == chat.peerId ? greeting : null,
      );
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
  Widget build(BuildContext context) {
    if (widget.offerGreeting) {
      final greeting = !widget.hasKnownChat && !_opened;
      final action = _busy ? null : _open;
      if (!widget.emphasized) {
        return DmContactButton(
          name: widget.peerName!,
          greeting: greeting,
          onPressed: action,
        );
      }
      return Tooltip(
        message: greeting
            ? context.l.peopleQuickHiTo(widget.peerName!)
            : context.l.peopleMessagePerson(widget.peerName!),
        child: FilledButton.icon(
          style: widget.emphasizedStyle,
          onPressed: action,
          icon: Icon(
            greeting ? Icons.waving_hand_outlined : Icons.chat_bubble_outline,
          ),
          label: Text(greeting ? context.l.peopleQuickHi : context.l.message),
        ),
      );
    }
    return FilledButton.tonalIcon(
      style: context.tonalActionStyle,
      onPressed: _busy ? null : _open,
      icon: const Icon(Icons.chat_bubble_outline),
      label: Text(context.l.message),
    );
  }
}

/// Compact shared discovery action. The square tonal greeting signals a new
/// connection, the rounded Message variant an existing conversation; no
/// automatic message send. Cupertino keeps the same semantic roles and uses
/// native press feedback without an unbundled icon font.
class DmContactButton extends StatelessWidget {
  const DmContactButton({
    required this.name,
    required this.greeting,
    required this.onPressed,
    super.key,
  });
  final String name;
  final bool greeting;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final label = greeting ? context.l.peopleQuickHi : context.l.message;
    final tooltip = greeting
        ? context.l.peopleQuickHiTo(name)
        : context.l.peopleMessagePerson(name);
    final reduce = SadaMotion.shouldReduceMotion(context);
    return Tooltip(
      message: tooltip,
      child: !kIsWeb && Theme.of(context).platform == TargetPlatform.iOS
          ? CupertinoButton(
              minimumSize: const Size.square(48),
              color: colors.primaryContainer,
              disabledColor: colors.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(
                greeting ? SadaRadii.large : SadaRadii.surface,
              ),
              padding: const EdgeInsets.symmetric(
                horizontal: Space.md,
                vertical: Space.xs,
              ),
              onPressed: onPressed,
              child: Text(
                label,
                textAlign: TextAlign.center,
                style: context.text.labelLarge?.copyWith(
                  color: onPressed == null
                      ? colors.onSurfaceVariant
                      : colors.onPrimaryContainer,
                ),
              ),
            )
          : FilledButton.tonal(
              style: FilledButton.styleFrom(
                backgroundColor: colors.primaryContainer,
                foregroundColor: colors.onPrimaryContainer,
                minimumSize: const Size(48, 48),
                sizeVariant: ButtonSizeVariant.small,
                shapeVariant: greeting
                    ? ButtonShapeVariant.square
                    : ButtonShapeVariant.round,
                animationDuration: reduce ? Duration.zero : null,
                shape: reduce
                    ? (greeting ? SadaShapes.large : SadaShapes.pill)
                    : null,
              ),
              onPressed: onPressed,
              child: Text(label),
            ),
    );
  }
}
