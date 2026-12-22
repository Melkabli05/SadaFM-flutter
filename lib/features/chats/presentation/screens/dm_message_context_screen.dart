import 'dart:convert';

import 'package:sadafm_mobile/design_system/loading_indicator.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/request_feedback.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/chats/models/dm_models.dart';
import 'package:sadafm_mobile/features/chats/presentation/providers/dm_providers.dart';
import 'package:sadafm_mobile/features/chats/presentation/widgets/dm_message_bubble.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/room_availability_provider.dart';
import 'package:sadafm_mobile/features/notifications/presentation/providers/live_inbox.dart';
import 'package:sadafm_mobile/features/profile/presentation/providers/member_profile_provider.dart';

final _windowProvider = FutureProvider.autoDispose
    .family<DmMessageContext, ({String conversationId, String messageId})>((
      ref,
      query,
    ) {
      // Never advance a read cursor from a historical context.
      ref.listen(inboxEventsProvider, (_, next) {
        final signal = next.asData?.value;
        if (signal?.refresh == true) {
          ref.invalidateSelf();
        } else if (signal?.dmEvent case final event?) {
          final data = jsonDecode(event.data) as Map<String, dynamic>;
          if (data['conversationId'] == query.conversationId &&
              !['DM_TYPING', 'DM_READ'].contains(event.name)) {
            ref.invalidateSelf();
          }
        }
      });
      return ref
          .watch(dmApiProvider)
          .messageContext(query.conversationId, query.messageId);
    }, retry: (_, _) => null);

/// A separate, bounded, server-authorized history window. It never mixes
/// distant messages into the live thread or marks unseen messages as read.
class DmMessageContextScreen extends ConsumerStatefulWidget {
  const DmMessageContextScreen({
    required this.conversationId,
    required this.messageId,
    super.key,
  });

  final String conversationId, messageId;

  @override
  ConsumerState<DmMessageContextScreen> createState() => _ContextState();
}

class _ContextState extends ConsumerState<DmMessageContextScreen> {
  final _anchor = GlobalKey();
  bool _positioned = false;
  String? _priorityInvitation;

  @override
  Widget build(BuildContext context) {
    final query = (
      conversationId: widget.conversationId,
      messageId: widget.messageId,
    );
    final window = ref.watch(_windowProvider(query));
    final me = ref.watch(memberProfileProvider).asData?.value?.id;
    return Scaffold(
      appBar: AppBar(title: Text(context.l.dmMessageContext)),
      body: SafeArea(
        child: window.when(
          skipLoadingOnRefresh: false,
          skipLoadingOnReload: false,
          data: (value) {
            final inviteScope = ModalRoute.of(context)?.isCurrent == false
                ? null
                : roomAvailabilityScope(
                    value.items.reversed
                        .where((message) => !message.deleted)
                        .map((message) => message.invitation?.roomId)
                        .whereType<String>(),
                    priority: _priorityInvitation,
                  );
            if (!_positioned) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (!mounted || _anchor.currentContext == null) return;
                _positioned = true;
                Scrollable.ensureVisible(
                  _anchor.currentContext!,
                  alignment: .35,
                );
              });
            }
            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(Space.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (value.hasOlder)
                        _HistoryBoundary(label: context.l.dmEarlierMessages),
                      for (final message in value.items) ...[
                        if (message.id == value.anchorId)
                          Padding(
                            key: _anchor,
                            padding: const EdgeInsets.symmetric(
                              vertical: Space.sm,
                            ),
                            child: Semantics(
                              header: true,
                              child: Card.filled(
                                margin: EdgeInsets.zero,
                                color: context.colors.tertiaryContainer,
                                shape: SadaShapes.medium,
                                child: Padding(
                                  padding: const EdgeInsets.all(Space.sm),
                                  child: Text(
                                    context.l.dmSelectedMessage,
                                    style: context.text.labelLarge?.copyWith(
                                      color: context.colors.onTertiaryContainer,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        DmMessageBubble(
                          key: ValueKey(message.id),
                          message: message,
                          invitationScope: inviteScope,
                          onPrioritizeInvitation: (id) =>
                              setState(() => _priorityInvitation = id),
                          own: message.senderId == me,
                          active: false,
                          highlighted: message.id == value.anchorId,
                        ),
                      ],
                      if (value.hasNewer)
                        _HistoryBoundary(label: context.l.dmLaterMessages),
                    ],
                  ),
                ),
              ),
            );
          },
          error: (error, _) => Center(
            child: RequestFeedback(error, () {
              _positioned = false;
              ref.invalidate(_windowProvider(query));
            }),
          ),
          loading: () =>
              const Center(child: SadaLoadingIndicator(showLabel: true)),
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(Space.md),
          child: FilledButton.tonal(
            onPressed: () => context.go(
              '/chat/${Uri.encodeComponent(widget.conversationId)}',
            ),
            child: Text(context.l.dmOpenConversation),
          ),
        ),
      ),
    );
  }
}

/// A noninteractive boundary between the authorized window and other history.
class _HistoryBoundary extends StatelessWidget {
  const _HistoryBoundary({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: Space.sm),
    child: Row(
      spacing: Space.sm,
      children: [
        const Expanded(child: Divider()),
        Flexible(
          flex: 3,
          child: Text(
            label,
            style: context.text.labelSmall?.copyWith(
              color: context.colors.onSurfaceVariant,
            ),
            textAlign: TextAlign.center,
          ),
        ),
        const Expanded(child: Divider()),
      ],
    ),
  );
}
