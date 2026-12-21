import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/core/network/api_client.dart';
import 'package:sadafm_mobile/design_system/context_menu.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/connections/presentation/providers/member_relationships.dart';
import 'package:sadafm_mobile/features/notifications/presentation/providers/alert_presentation.dart';
import 'package:sadafm_mobile/features/notifications/presentation/providers/live_inbox.dart';

class LiveAlertRow extends ConsumerStatefulWidget {
  const LiveAlertRow({
    required this.item,
    required this.title,
    required this.imageOrigin,
    required this.busy,
    required this.relationshipBusy,
    required this.action,
    required this.roomStatus,
    required this.onOpen,
    required this.onOpenProfile,
    required this.onMarkRead,
    required this.onRemove,
    required this.onFollowBack,
    required this.onUnfollow,
    required this.onToggleLiveAlerts,
    this.onMessage,
    this.messageBusy = false,
    this.compact = false,
    this.resolveRelationships = true,
    this.first = true,
    this.last = true,
    super.key,
  });

  final InboxItem item;
  final String title;
  final Uri imageOrigin;
  final bool busy, relationshipBusy, compact, first, last, messageBusy;
  final bool resolveRelationships;
  final AlertAction action;
  final AlertRoomStatus roomStatus;
  final VoidCallback onOpen, onOpenProfile, onMarkRead, onRemove;
  final VoidCallback? onMessage;
  final VoidCallback onFollowBack, onUnfollow;
  final ValueChanged<bool> onToggleLiveAlerts;

  @override
  ConsumerState<LiveAlertRow> createState() => _LiveAlertRowState();
}

class _LiveAlertRowState extends ConsumerState<LiveAlertRow> {
  bool _menuOpen = false;

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final actorId = item.actorId;
    final relationship =
        !widget.resolveRelationships ||
            actorId == null ||
            item.type != 'NEW_FOLLOWER'
        ? null
        : ref.watch(memberRelationshipProvider(actorId));
    final known = relationship?.asData?.value;
    final error = relationship?.error;
    final canOpenProfile =
        actorId?.isNotEmpty == true &&
        !(error is ApiFailure && (error.status == 404 || error.status == 403));
    final muted =
        widget.resolveRelationships &&
            _menuOpen &&
            actorId != null &&
            item.type == 'HOST_WENT_LIVE'
        ? ref.watch(alertLiveMuteProvider(actorId)).asData?.value
        : null;
    final radius = BorderRadius.vertical(
      top: Radius.circular(
        widget.first ? SadaRadii.surface : SadaRadii.extraSmall,
      ),
      bottom: Radius.circular(
        widget.last ? SadaRadii.surface : SadaRadii.extraSmall,
      ),
    );
    final createdAt = DateTime.tryParse(item.createdAt)?.toLocal();
    final time = createdAt == null
        ? ''
        : alertDay(item, DateTime.now()) != AlertDay.today
        ? DateFormat.yMMMd(Localizations.localeOf(context).toLanguageTag())
              .format(createdAt)
        : MaterialLocalizations.of(context).formatTimeOfDay(
            TimeOfDay.fromDateTime(createdAt),
            alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
          );
    final status = switch (widget.roomStatus) {
      AlertRoomStatus.ended => context.l.roomEnded,
      AlertRoomStatus.unavailable => context.l.roomUnavailable,
      AlertRoomStatus.live when widget.action == AlertAction.join =>
        context.l.alertLiveNow,
      _ => '',
    };
    final action = widget.action == AlertAction.profile && !canOpenProfile
        ? AlertAction.none
        : widget.action;
    final actionLabel = alertActionLabel(context, action);
    final featuredRoom =
        action == AlertAction.join ||
        action == AlertAction.returnToRoom ||
        action == AlertAction.joining;
    final contentInset =
        widget.compact || SadaLayout.stacksForLargeText(context, at: 14)
        ? Space.sm
        : Space.xxxxl + Space.xs;
    final icon = switch (item.type) {
      'NEW_FOLLOWER' => Icons.person_add_alt_outlined,
      'HOST_WENT_LIVE' => Icons.graphic_eq,
      'ROOM_DIRECT_INVITE' => Icons.headphones_outlined,
      'COMMENT_MENTION' => Icons.alternate_email,
      'COMMENT_REPLY' => Icons.reply_outlined,
      _ => Icons.notifications_none,
    };
    final tones = context.colors;
    final accent = switch (item.type) {
      'NEW_FOLLOWER' ||
      'ROOM_DIRECT_INVITE' ||
      'HOST_WENT_LIVE' => SadaAccent.coral,
      'COMMENT_MENTION' || 'COMMENT_REPLY' => SadaAccent.lavender,
      _ => SadaAccent.ocean,
    };
    final eventShape = item.type == 'HOST_WENT_LIVE'
        ? SadaShapes.voiceGlyph
        : SadaShapes.large;
    final eventMark = SadaAccentIcon(
      icon: icon,
      accent: accent,
      shape: eventShape,
    );
    final avatar = item.actor?.trim().isNotEmpty == true
        ? SizedBox.square(
            dimension: 40,
            child: Stack(
              alignment: AlignmentDirectional.bottomEnd,
              children: [
                PersonAvatar(
                  item.actor!,
                  radius: 20,
                  imageUrl: item.actorAvatarUrl,
                  imageOrigin: widget.imageOrigin,
                ),
                SadaAccentIcon(
                  icon: icon,
                  accent: accent,
                  extent: 20,
                  shape: eventShape,
                ),
              ],
            ),
          )
        : eventMark;

    return Semantics(
      container: true,
      label: item.read ? null : context.l.unread,
      child: Material(
        key: ValueKey('alert-surface-${item.id}'),
        color: Color.lerp(
          tones.surfaceContainerLow,
          tones.primaryContainer,
          featuredRoom ? (item.read ? .55 : .85) : (item.read ? 0 : .45),
        ),
        animationDuration: SadaMotion.duration(context, SadaMotion.standard),
        shape: featuredRoom
            ? SadaShapes.expressiveSurface
            : RoundedRectangleBorder(borderRadius: radius),
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(
            Space.sm,
            Space.xs,
            Space.xs,
            Space.xs,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (!widget.compact)
                    if (canOpenProfile)
                      IconButton(
                        tooltip: item.actor?.trim().isNotEmpty == true
                            ? context.l.roomBannerHostProfile(item.actor!)
                            : context.l.profile,
                        onPressed: widget.busy ? null : widget.onOpenProfile,
                        icon: avatar,
                      )
                    else
                      Padding(
                        padding: const EdgeInsets.all(Space.xs),
                        child: avatar,
                      )
                  else
                    Padding(
                      padding: const EdgeInsets.all(Space.sm),
                      child: eventMark,
                    ),
                  const SizedBox(width: Space.xs),
                  Expanded(
                    child: InkWell(
                      key: ValueKey('alert-content-${item.id}'),
                      borderRadius: BorderRadius.circular(SadaRadii.medium),
                      onTap: widget.busy || action != AlertAction.profile
                          ? null
                          : widget.onOpen,
                      child: Container(
                        constraints: const BoxConstraints(
                          minHeight: Space.xxxxl,
                        ),
                        padding: EdgeInsets.only(
                          top: Space.sm,
                          bottom:
                              actionLabel != null &&
                                  action != AlertAction.profile
                              ? Space.xxs
                              : Space.sm,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.title,
                              style: context.text.bodyMedium?.copyWith(
                                fontWeight: item.read
                                    ? FontWeight.w500
                                    : FontWeight.w700,
                              ),
                            ),
                            if (!widget.compact &&
                                item.body?.trim().isNotEmpty == true &&
                                item.body!.trim() != widget.title.trim())
                              Text(
                                item.body!,
                                style: context.text.bodyMedium?.copyWith(
                                  color: tones.onSurfaceVariant,
                                ),
                              ),
                            if (time.isNotEmpty || isRoomAlert(item))
                              Wrap(
                                spacing: Space.sm,
                                runSpacing: Space.xxs,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  if (time.isNotEmpty)
                                    Text(
                                      time,
                                      style: context.text.bodySmall?.copyWith(
                                        color: tones.onSurfaceVariant,
                                      ),
                                    ),
                                  if (isRoomAlert(item))
                                    SadaStateArrival(
                                      identity: item.id,
                                      ready:
                                          widget.roomStatus ==
                                          AlertRoomStatus.live,
                                      eventAt:
                                          item.type == 'HOST_WENT_LIVE' &&
                                              action == AlertAction.join
                                          ? createdAt
                                          : null,
                                      accent: SadaEnergy.guava,
                                      child: status.isEmpty
                                          ? const SizedBox.shrink()
                                          : SadaStatusCue(
                                              icon:
                                                  widget.roomStatus ==
                                                      AlertRoomStatus.live
                                                  ? Icons.sensors
                                                  : Icons.info_outline,
                                              label: status,
                                              color:
                                                  widget.roomStatus ==
                                                      AlertRoomStatus.live
                                                  ? tones.secondary
                                                  : tones.onSurfaceVariant,
                                            ),
                                    ),
                                ],
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  if (!item.read)
                    Padding(
                      padding: const EdgeInsets.only(top: Space.md),
                      child: ExcludeSemantics(
                        child: SizedBox.square(
                          dimension: 8,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: tones.primary,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                      ),
                    ),
                  SadaContextMenu(
                    enabled: !widget.busy,
                    onOpen: () => setState(() => _menuOpen = true),
                    onClose: () => setState(() => _menuOpen = false),
                    items: [
                      if (!item.read)
                        SadaMenuAction(
                          icon: Icons.done,
                          label: context.l.markOneRead,
                          onPressed: widget.onMarkRead,
                        ),
                      if (canOpenProfile && widget.onMessage != null)
                        SadaMenuAction(
                          icon: Icons.chat_bubble_outline,
                          label: context.l.message,
                          onPressed: widget.messageBusy
                              ? null
                              : widget.onMessage,
                        ),
                      if (canOpenProfile)
                        SadaMenuAction(
                          icon: Icons.person_outline,
                          label: context.l.profile,
                          onPressed: widget.onOpenProfile,
                        ),
                      if (known?.following == true)
                        SadaMenuAction(
                          icon: Icons.person_remove_outlined,
                          label: context.l.unfollow,
                          onPressed: widget.relationshipBusy
                              ? null
                              : widget.onUnfollow,
                        ),
                      if (muted != null)
                        SadaMenuAction(
                          icon: muted
                              ? Icons.notifications_active_outlined
                              : Icons.notifications_off_outlined,
                          label: muted
                              ? context.l.alertUnmute
                              : context.l.alertMute,
                          onPressed: widget.relationshipBusy
                              ? null
                              : () => widget.onToggleLiveAlerts(muted),
                        ),
                      SadaMenuAction(
                        icon: Icons.delete_outline,
                        label: context.l.remove,
                        onPressed: widget.onRemove,
                        destructive: true,
                      ),
                    ],
                  ),
                ],
              ),
              if (known?.following == true ||
                  (known?.followsMe == true && known?.following == false) ||
                  (actionLabel != null && action != AlertAction.profile))
                Padding(
                  padding: EdgeInsetsDirectional.only(
                    start: contentInset,
                    end: Space.sm,
                    bottom: Space.xs,
                  ),
                  child: Wrap(
                    spacing: Space.sm,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      if (known?.following == true)
                        Chip(
                          avatar: const Icon(Icons.check, size: 16),
                          label: Text(context.l.following),
                        )
                      else if (known?.followsMe == true &&
                          known?.following == false)
                        FilledButton.tonal(
                          style: context.tonalActionStyle,
                          onPressed: widget.relationshipBusy
                              ? null
                              : widget.onFollowBack,
                          child: Text(context.l.alertFollowBack),
                        ),
                      if (action == AlertAction.checkRoom ||
                          action == AlertAction.checkingRoom)
                        TextButton.icon(
                          onPressed:
                              widget.busy || action == AlertAction.checkingRoom
                              ? null
                              : widget.onOpen,
                          icon: action == AlertAction.checkingRoom
                              ? const SizedBox.square(
                                  dimension: 14,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.refresh),
                          label: Text(actionLabel!),
                        )
                      else if (action == AlertAction.discussion)
                        TextButton.icon(
                          style: TextButton.styleFrom(
                            padding: const EdgeInsetsDirectional.only(
                              end: Space.md,
                            ),
                          ),
                          onPressed: widget.busy ? null : widget.onOpen,
                          icon: const Icon(Icons.arrow_forward_rounded),
                          label: Text(actionLabel!),
                        )
                      else if (actionLabel != null &&
                          action != AlertAction.profile)
                        FilledButton.icon(
                          style: ButtonStyle(shape: SadaShapes.press(context)),
                          onPressed:
                              widget.busy || action == AlertAction.joining
                              ? null
                              : widget.onOpen,
                          icon: Icon(switch (action) {
                            AlertAction.returnToRoom =>
                              Icons.arrow_forward_rounded,
                            _ => Icons.headphones_outlined,
                          }),
                          label: Text(actionLabel),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

String? alertActionLabel(BuildContext context, AlertAction action) =>
    switch (action) {
      AlertAction.none => null,
      AlertAction.checkRoom => context.l.alertCheckRoom,
      AlertAction.checkingRoom => context.l.alertCheckingRoom,
      AlertAction.join => context.l.join,
      AlertAction.joining => context.l.joining,
      AlertAction.returnToRoom => context.l.returnRoom,
      AlertAction.discussion => context.l.alertOpenRoom,
      AlertAction.profile => context.l.profile,
    };
